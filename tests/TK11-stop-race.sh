#!/usr/bin/env bash
set -eu

repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d /tmp/opencode/tk11.XXXXXX)
trap 'rm -rf "$test_root"' EXIT
export HOME="$test_root/home"
export XDG_RUNTIME_DIR="$test_root/run"
export MOCK_EVENTS="$test_root/events"
export MOCK_READY="$test_root/ready"
export MOCK_GATE="$test_root/gate"
export MOCK_NOTIFICATIONS="$test_root/notifications"
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$test_root/bin"
for utility in awk date mkdir rmdir rm touch sleep mktemp cat flock; do
    ln -s "$(command -v "$utility")" "$test_root/bin/$utility"
done
export PATH="$test_root/bin:/usr/bin:/bin"
source "$repository/dictate"
load_config
prepare_runtime
NOTIFY=false
MODEL="$test_root/model"
VAD_MODEL="$test_root/model"
touch "$MODEL"

valid_config() { return 0; }
wav_has_data() { return 0; }
write_text() { printf 'write\n' >> "$MOCK_EVENTS"; }
process_identity() { printf 'test-identity\n'; }
kill() {
    if [[ ${2:-} == 99999 ]]; then
        printf '1\n' > "$runtime/finished"
    else
        builtin kill "$@"
    fi
}

whisper_cli=$(whisper_cli_path)
mkdir -p "${whisper_cli%/*}"
cat > "$whisper_cli" <<'MOCK'
#!/usr/bin/env bash
printf 'whisper\n' >> "$MOCK_EVENTS"
if [[ ${MOCK_BLOCK:-false} == true ]]; then
    printf 'ready\n' > "$MOCK_READY"
    IFS= read -r -t 5 _ < "$MOCK_GATE" || exit 70
fi
while (($#)); do
    if [[ $1 == -of ]]; then output=$2; shift; fi
    shift
done
printf 'text' > "$output.txt"
MOCK
cat > "$test_root/bin/wtype" <<'MOCK'
#!/usr/bin/env bash
exit 0
MOCK
chmod +x "$whisper_cli" "$test_root/bin/wtype"

# A stop arriving while start is blocked in its notification must own the
# published take and finish it without requiring another stop.
runtime="$XDG_RUNTIME_DIR/rapid"
log_file="$test_root/rapid.log"
mkdir -p "$runtime"
mkfifo "$test_root/notify-gate" "$test_root/recorder-gate"
exec 6<> "$test_root/notify-gate" 8<> "$test_root/recorder-gate"
pw-record() {
    trap 'printf "TERM\n" >> "$MOCK_EVENTS"; exit 143' TERM
    printf 'audio\n' > "${@: -1}"
    printf 'launch\n' >> "$MOCK_EVENTS"
    while :; do read -r -t 0.05 _ <&8 || :; done
}
notify-send() {
    printf '%s\n' "$*" >> "$MOCK_NOTIFICATIONS"
    if [[ $1 == Grabando ]]; then
        touch "$test_root/notify-ready"
        IFS= read -r -t 5 _ <&6 || return 1
    fi
}
NOTIFY=true
MIN_DURATION_MS=0
(start_recording) > "$test_root/start.out" 2>&1 &
starter_pid=$!
for _ in {1..300}; do
    [[ -e $test_root/notify-ready && -s $runtime/pid ]] && break
    sleep 0.01
done
if [[ ! -e $test_root/notify-ready || ! -s $runtime/pid ]]; then
    printf 'FAIL TK11: start did not reach notification after PID publication\n' >&2
    builtin kill -KILL "$starter_pid" 2>/dev/null || :
    exit 1
fi
start_recording
[[ $(grep -c '^Grabando$' "$MOCK_NOTIFICATIONS") -eq 1 &&
    $(grep -c '^Todavía transcribiendo$' "$MOCK_NOTIFICATIONS" || :) -eq 0 ]] || {
    printf 'FAIL TK11: repeated start while recording notified unexpectedly\n' >&2
    printf 'release\n' >&6
    wait "$starter_pid" || :
    exit 1
}
stop_recording
[[ ! -d $runtime/recording &&
    $(grep -c '^TERM$' "$MOCK_EVENTS") -eq 1 ]] || {
    printf 'FAIL TK11: the sole stop during start did not terminate its take\n' >&2
    printf 'release\n' >&6
    wait "$starter_pid" || :
    if [[ -d $runtime/recording ]]; then stop_recording || :; fi
    exit 1
}
printf 'release\n' >&6
wait "$starter_pid"
NOTIFY=false

# A second stop during A's transcription must not remove A's reservation.
 : > "$MOCK_NOTIFICATIONS"
runtime="$XDG_RUNTIME_DIR/voice-dictation"
mkdir "$runtime/recording"
: > "$runtime/recording/stop.lock"
printf '1000\n' > "$runtime/started"
printf '99999\n' > "$runtime/pid"
printf 'test-identity\n' > "$runtime/identity"
printf '0\n' > "$runtime/finished"
printf 'audio\n' > "$runtime/take.wav"
mkfifo "$MOCK_GATE"
exec 9<> "$MOCK_GATE"

(MOCK_BLOCK=true stop_recording) > "$test_root/stop-a.out" 2>&1 &
stop_a_pid=$!
for _ in {1..200}; do
    [[ -e $MOCK_READY ]] && break
    sleep 0.01
done
if [[ ! -e $MOCK_READY ]]; then
    printf 'FAIL TK11: stop A did not reach blocked whisper\n' >&2
    cat "$test_root/stop-a.out" >&2
    builtin kill -KILL "$stop_a_pid" 2>/dev/null || :
    exit 1
fi
: > "$MOCK_NOTIFICATIONS"

take_before=$(
    stat -c '%i:%s:%Y' "$runtime/take.wav" "$runtime/started" \
        "$runtime/pid" "$runtime/identity" "$runtime/finished"
)
start_recording
[[ $(grep -c '^Todavía transcribiendo$' "$MOCK_NOTIFICATIONS" || :) -eq 0 ]] || {
    printf 'FAIL TK11: disabled notifications emitted a transcription notice\n' >&2
    printf 'release\n' >&9
    wait "$stop_a_pid" || :
    exit 1
}
NOTIFY=true
start_recording
[[ $(grep -c '^Todavía transcribiendo$' "$MOCK_NOTIFICATIONS" || :) -eq 1 ]] || {
    printf 'FAIL TK11: start during A transcription did not notify exactly once\n' >&2
    printf 'release\n' >&9
    wait "$stop_a_pid" || :
    exit 1
}
set +e
stop_recording > "$test_root/stop-b.out" 2>&1
stop_b_status=$?
set -e
take_after=$(
    stat -c '%i:%s:%Y' "$runtime/take.wav" "$runtime/started" \
        "$runtime/pid" "$runtime/identity" "$runtime/finished"
)

if [[ ! -d $runtime/recording || $take_after != "$take_before" ||
    $stop_b_status != 0 || $(grep -c '^whisper$' "$MOCK_EVENTS") -ne 2 ||
    $(grep -c '^launch$' "$MOCK_EVENTS") -ne 1 ]]; then
    printf 'FAIL TK11: redundant commands changed A state or retried transcription\n' >&2
    printf 'release\n' >&9
    wait "$stop_a_pid" || :
    exit 1
fi

printf 'release\n' >&9
wait "$stop_a_pid"
[[ ! -d $runtime/recording ]] || {
    printf 'FAIL TK11: stop A left its reservation\n' >&2
    exit 1
}
NOTIFY=false

start_recording
for _ in {1..300}; do [[ -s $runtime/pid ]] && break; sleep 0.01; done
[[ -s $runtime/pid ]] || {
    printf 'FAIL TK11: real start did not publish the next recorder PID\n' >&2
    exit 1
}
stop_recording
[[ ! -d $runtime/recording &&
    $(grep -c '^launch$' "$MOCK_EVENTS") -eq 2 &&
    $(grep -c '^TERM$' "$MOCK_EVENTS") -eq 2 &&
    $(grep -c '^whisper$' "$MOCK_EVENTS") -eq 3 &&
    $(grep -c '^write$' "$MOCK_EVENTS") -eq 3 ]] || {
    printf 'FAIL TK11: later real start/stop cycle did not complete exactly once\n' >&2
    exit 1
}
printf 'PASS TK11\n'
