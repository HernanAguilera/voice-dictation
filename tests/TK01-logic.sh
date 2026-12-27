#!/usr/bin/env bash
set -eu

repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
test_root=$(mktemp -d /tmp/opencode/tk01.XXXXXX)
export HOME="$test_root/home"
export XDG_RUNTIME_DIR="$test_root/run"
export MOCK_EVENTS="$test_root/events"
export MOCK_INPUT="$test_root/input"
export MOCK_TEXT='áéíóú ñ — texto'
export MOCK_FAIL=false
mkdir -p "$HOME" "$XDG_RUNTIME_DIR" "$test_root/bin"
for utility in awk date mkdir rmdir rm touch sleep wc mktemp cat cmp grep mkfifo stat od flock; do
    ln -s "$(command -v "$utility")" "$test_root/bin/$utility"
done
export PATH="$test_root/bin"
source "$repository/dictate"

fail() {
    printf 'FAIL %s: %s (evidence: %s)\n' "$1" "$2" "$test_root" >&2
    exit 1
}

equal() {
    [[ $1 == "$2" ]] || fail "$criterion" "$3: expected <$2>, got <$1>"
}

empty_events() {
    [[ ! -s $MOCK_EVENTS ]] || fail "$criterion" 'Unexpected command invocation'
}

install_mocks() {
    local whisper_cli
    whisper_cli=$(whisper_cli_path)
    mkdir -p "${whisper_cli%/*}"
    cat > "$whisper_cli" <<'MOCK'
#!/bin/bash
printf 'whisper\n' >> "$MOCK_EVENTS"
while (( $# )); do
    if [[ $1 == -of ]]; then output=$2; shift; fi
    shift
done
printf '%s' "$MOCK_TEXT" > "$output.txt"
MOCK
    cat > "$test_root/bin/wtype" <<'MOCK'
#!/bin/bash
printf 'wtype %s\n' "$*" >> "$MOCK_EVENTS"
if [[ $1 == -d ]]; then cat > "$MOCK_INPUT"; fi
[[ $MOCK_FAIL != true ]]
MOCK
    cat > "$test_root/bin/wl-copy" <<'MOCK'
#!/bin/bash
printf 'clipboard\n' >> "$MOCK_EVENTS"
cat > "$MOCK_INPUT.clipboard"
MOCK
    cat > "$test_root/bin/notify-send" <<'MOCK'
#!/bin/bash
printf 'notify %s\n' "$*" >> "$MOCK_EVENTS"
MOCK
    cat > "$test_root/bin/pw-record" <<'MOCK'
#!/bin/bash
printf 'Unexpected recorder invocation\n' >&2
exit 99
MOCK
    /usr/bin/chmod +x "$whisper_cli" "$test_root/bin/wtype" \
        "$test_root/bin/wl-copy" "$test_root/bin/notify-send" "$test_root/bin/pw-record"
}

reset_events() {
    : > "$MOCK_EVENTS"
    rm -f "$MOCK_INPUT" "$MOCK_INPUT.clipboard"
}

completed_take() {
    mkdir "$runtime/recording"
    : > "$runtime/recording/stop.lock"
    printf '1000\n' > "$runtime/started"
    printf '%s\n' "${1:-0}" > "$runtime/finished"
    printf 'audio fixture\n' > "$runtime/take.wav"
}

pcm_fixture() {
    {
        if [[ ${1:-data} == empty ]]; then
            printf 'RIFF\044\000\000\000'
        else
            printf 'RIFF\046\000\000\000'
        fi
        printf 'WAVEfmt \020\000\000\000\001\000\001\000\200\076\000\000\000\175\000\000\002\000\020\000data'
        if [[ ${1:-data} == empty ]]; then
            printf '\000\000\000\000'
        else
            printf '\002\000\000\000'
            [[ ${1:-data} == truncated ]] || printf '\001\000'
        fi
    } > "$runtime/take.wav"
}

active_take() {
    completed_take
    rm "$runtime/finished"
    printf '99999\n' > "$runtime/pid"
    printf 'test-identity\n' > "$runtime/identity"
    pcm_fixture "${1:-data}"
}

expect_error() {
    if "$@"; then fail "$criterion" 'Expected failure'; fi
}

criterion=${1:-}
load_config
prepare_runtime
install_mocks
NOTIFY=false
MODEL="$test_root/model"
VAD_MODEL="$test_root/model"
touch "$MODEL"
reset_events

case $criterion in
    R1)
        load_config
        equal "$LANGUAGE" es language
        equal "$MODEL" "$HOME/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin" model
        equal "$THREADS" "$(physical_cores)" threads
        equal "$SUBMIT" false submit
        equal "$TYPE_DELAY_MS" 10 delay
        equal "$MIN_DURATION_MS" 300 duration
        equal "$NOTIFY" true notify
        mkdir -p "$HOME/.config/voice-dictation"
        printf 'LANGUAGE=auto\nSUBMIT=true\n' > "$HOME/.config/voice-dictation/config"
        load_config
        equal "$LANGUAGE" auto 'partial language'
        equal "$SUBMIT" true 'partial submit'
        equal "$MODEL" "$HOME/.cache/voice-dictation/models/ggml-large-v3-turbo-q5_0.bin" 'unchanged model'
        equal "$THREADS" "$(physical_cores)" 'unchanged threads'
        equal "$TYPE_DELAY_MS" 10 'unchanged delay'
        equal "$MIN_DURATION_MS" 300 'unchanged duration'
        equal "$NOTIFY" true 'unchanged notify'
        cat > "$test_root/cpuinfo" <<'CPU'
processor : 0
physical id : 0
core id : 0

processor : 1
physical id : 0
core id : 0

processor : 2
physical id : 1
core id : 0

processor : 3
physical id : 1
core id : 0
CPU
        equal "$(physical_cores "$test_root/cpuinfo")" 2 'physical cores'
        ;;
    R4)
        TYPE_DELAY_MS=17
        write_text "$MOCK_TEXT"
        equal "$(< "$MOCK_INPUT")" "$MOCK_TEXT" 'text bytes'
        equal "$(< "$MOCK_EVENTS")" 'wtype -d 17 -' 'no submit or clipboard'
        reset_events
        SUBMIT=true
        write_text "$MOCK_TEXT"
        equal "$(< "$MOCK_INPUT")" "$MOCK_TEXT" 'submitted bytes'
        equal "$(< "$MOCK_EVENTS")" $'wtype -d 17 -\nwtype -k Return' 'submit order'
        ;;
    R5)
        SUBMIT=true
        stop_recording
        empty_events
        now_ms() { printf '1299\n'; }
        completed_take
        stop_recording
        empty_events
        now_ms() { printf '1300\n'; }
        MOCK_TEXT=$' \t\n'
        completed_take
        stop_recording
        equal "$(< "$MOCK_EVENTS")" whisper 'empty text at minimum duration'
        reset_events
        MOCK_TEXT='minimum'
        completed_take
        stop_recording
        equal "$(< "$MOCK_EVENTS")" $'whisper\nwtype -d 10 -\nwtype -k Return' 'minimum is accepted'
        ;;
    R7)
        now_ms() { printf '2000\n'; }
        rm "$(whisper_cli_path)"
        completed_take
        expect_error stop_recording
        grep -q "Vulkan transcriber missing or not executable: $(whisper_cli_path)" "$log_file" ||
            fail R7 'Missing Vulkan transcriber not logged'
        empty_events
        install_mocks
        rm "$MODEL"
        completed_take
        expect_error stop_recording
        grep -q 'Model is not readable' "$log_file" || fail R7 'Missing model not logged'
        empty_events
        touch "$MODEL"
        completed_take 1
        pcm_fixture
        expect_error stop_recording
        grep -q 'Microphone capture failed' "$log_file" || fail R7 'Capture failure not logged'
        empty_events
        process_identity() { printf 'test-identity\n'; }
        kill() {
            [[ $* == '-TERM 99999' ]] || fail R7 'Unexpected signal'
            printf 'TERM\n' >> "$MOCK_EVENTS"
            printf '1\n' > "$runtime/finished"
        }
        active_take
        stop_recording
        equal "$(< "$MOCK_EVENTS")" $'TERM\nwhisper\nwtype -d 10 -' 'own TERM with usable WAV'
        for invalid_capture in empty truncated; do
            reset_events
            active_take "$invalid_capture"
            expect_error stop_recording
            equal "$(< "$MOCK_EVENTS")" TERM "reject $invalid_capture WAV after own TERM"
            [[ ! -d $runtime/recording ]] || fail R7 'Failed capture reservation retained'
        done
        reset_events
        MOCK_FAIL=true
        SUBMIT=true
        expect_error write_text "$MOCK_TEXT"
        equal "$(< "$MOCK_EVENTS")" $'wtype -d 10 -\nclipboard' 'fallback without Return'
        equal "$(< "$MOCK_INPUT.clipboard")" "$MOCK_TEXT" 'fallback bytes'
        grep -q 'wtype failed' "$log_file" || fail R7 'Writing failure not logged'
        reset_events
        : > "$log_file"
        rm "$test_root/bin/wl-copy"
        expect_error write_text "$MOCK_TEXT"
        equal "$(< "$MOCK_EVENTS")" 'wtype -d 10 -' 'no optional fallback'
        [[ ! -e $MOCK_INPUT.clipboard ]] || fail R7 'Unexpected clipboard'
        grep -q 'wtype failed' "$log_file" || fail R7 'Failure without fallback not logged'
        ;;
    R8)
        NOTIFY=true
        notify 'Grabando'
        notify 'Transcribiendo'
        equal "$(< "$MOCK_EVENTS")" $'notify Grabando\nnotify Transcribiendo' 'notification messages'
        reset_events
        NOTIFY=false
        notify 'Grabando'
        notify 'Transcribiendo'
        empty_events
        NOTIFY=true
        rm "$test_root/bin/notify-send"
        hash -r
        notify 'Grabando'
        notify 'Transcribiendo'
        empty_events
        ;;
    R9)
        start_recording() {
            printf 'start\n' >> "$MOCK_EVENTS"
            mkdir "$runtime/recording"
        }
        stop_recording() {
            printf 'stop\n' >> "$MOCK_EVENTS"
            rmdir "$runtime/recording"
        }
        dispatch_command toggle
        equal "$(< "$MOCK_EVENTS")" start 'first toggle'
        dispatch_command toggle
        equal "$(< "$MOCK_EVENTS")" $'start\nstop' 'second toggle'
        [[ ! -d $runtime/recording ]] || fail R9 'Recording still active'
        dispatch_command toggle
        equal "$(< "$MOCK_EVENTS")" $'start\nstop\nstart' 'third toggle'
        ;;
    R10)
        mkfifo "$test_root/ready" "$test_root/gate"
        exec 3<> "$test_root/ready" 4<> "$test_root/gate"
        launch_recorder() {
            printf 'launch\n' >> "$MOCK_EVENTS"
            printf 'fixture audio\n' > "$runtime/take.wav"
            printf 'reserved\n' >&3
            IFS= read -r _ <&4
            printf 'simulated-identity\n' > "$runtime/identity"
            printf '99999\n' > "$runtime/pid"
            printf 'published\n' >&3
        }
        start_recording
        IFS= read -r phase <&3
        equal "$phase" reserved 'startup synchronization'
        original_audio=$(< "$runtime/take.wav")
        original_started=$(< "$runtime/started")
        start_recording
        equal "$(< "$runtime/take.wav")" "$original_audio" 'startup audio unchanged'
        equal "$(< "$runtime/started")" "$original_started" 'startup time unchanged'
        [[ ! -e $runtime/pid ]] || fail R10 'PID published before release'
        equal "$(< "$MOCK_EVENTS")" launch 'single startup launch'
        printf 'release\n' >&4
        IFS= read -r phase <&3
        equal "$phase" published 'PID synchronization'
        recording_active || fail R10 'Simulated recording not active'
        original_pid=$(< "$runtime/pid")
        start_recording
        equal "$(< "$runtime/pid")" "$original_pid" 'active PID unchanged'
        equal "$(< "$runtime/take.wav")" "$original_audio" 'active audio unchanged'
        equal "$(< "$runtime/started")" "$original_started" 'active time unchanged'
        equal "$(< "$MOCK_EVENTS")" launch 'single total launch'
        exec 3>&- 4>&-
        ;;
    *) fail usage 'Use R1, R4, R5, R7, R8, R9 or R10' ;;
esac
printf 'PASS %s (evidence: %s)\n' "$criterion" "$test_root"
