#!/bin/bash
set -eu

repository=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
criterion=${1:-}
test_root=$(mktemp -d /tmp/opencode/tk02.XXXXXX)
evidence_root=/tmp/opencode/tk02-evidence
mkdir -p "$evidence_root" "$test_root/home" "$test_root/run" "$test_root/bin"
export HOME="$test_root/home" XDG_RUNTIME_DIR="$test_root/run"
export EVENTS="$test_root/events" INPUT="$test_root/input"
real_path=$PATH
for utility in cp chmod awk date mkdir rmdir rm touch sleep wc mktemp cat cmp grep mkfifo stat od flock cut sha256sum curl ffmpeg ffprobe tr sed tail; do
    path=$(command -v "$utility")
    [[ -n $path ]] && ln -s "$path" "$test_root/bin/$utility"
done
export PATH="$test_root/bin"
source "$repository/dictate"
load_config
prepare_runtime
NOTIFY=false
REAL_FFMPEG=/usr/sbin/ffmpeg
REAL_FFPROBE=/usr/sbin/ffprobe
export test_root log_file REAL_FFMPEG REAL_FFPROBE

fail() { printf 'FAIL %s: %s (evidence: %s)\n' "$criterion" "$1" "$test_root" >&2; exit 1; }
case $criterion in
    R1|R2)
        [[ $# == 4 ]] || fail 'Usage: R1|R2 <absolute motor> <absolute model> <absolute VAD model>'
        [[ $2 == /* && -x $2 ]] || fail 'motor path must be absolute and executable'
        [[ $3 == /* && -r $3 ]] || fail 'model path must be absolute and readable'
        [[ $4 == /* && -r $4 ]] || fail 'VAD model path must be absolute and readable'
        REAL_WHISPER=$2
        MODEL=$3
        VAD_MODEL=$4
        ;;
    R3)
        REAL_WHISPER=
        MODEL="$test_root/model"
        VAD_MODEL="$test_root/vad-model"
        : > "$MODEL"
        : > "$VAD_MODEL"
        ;;
    *) fail 'Use R1, R2 or R3' ;;
esac
export MODEL VAD_MODEL REAL_WHISPER
write_mocks() {
    cat > "$test_root/bin/wtype" <<'MOCK'
#!/bin/bash
printf 'wtype %s\n' "$*" >> "$EVENTS"
if [[ $1 == -d ]]; then cat > "$INPUT"; fi
MOCK
    cat > "$test_root/bin/wl-copy" <<'MOCK'
#!/bin/bash
printf 'wl-copy\n' >> "$EVENTS"
cat > "$INPUT.clipboard"
MOCK
    cat > "$test_root/bin/notify-send" <<'MOCK'
#!/bin/bash
:
MOCK
    cat > "$test_root/bin/pw-record" <<'MOCK'
#!/bin/bash
exit 99
MOCK
    chmod +x "$test_root/bin/"{wtype,wl-copy,notify-send,pw-record}
}
write_mocks
reset_take() {
    : > "$EVENTS"; rm -f "$INPUT" "$INPUT.clipboard" "$runtime/transcript.txt"
    printf '\0' > "$runtime/take.wav"
    : > "$log_file"
    rm -f "$test_root/args."*
}
install_real_wrapper() {
    local whisper_cli
    whisper_cli=$(whisper_cli_path)
    mkdir -p "${whisper_cli%/*}"
    cat > "$whisper_cli" <<'MOCK'
#!/bin/bash
count=0
for existing in "$test_root"/args.*; do [[ -e $existing ]] && ((count += 1)); done
args="$test_root/args.$((count + 1))"
for arg in "$@"; do printf '%s\n' "$arg" >> "$args"; done
"$REAL_WHISPER" "$@" >> "$log_file" 2>&1
MOCK
    chmod +x "$whisper_cli"
}
# Explicit per-invocation logging wrapper; invocation evidence is stored under test_root.
run_transcription() {
    duration=$1
    transcribe_recording "$duration" 0 false
}

case $criterion in
    R1)
        SUBMIT=true
        install_real_wrapper
        "$REAL_FFMPEG" -nostdin -loglevel error -y -f lavfi -i anullsrc=r=16000:cl=mono:d=2 -c:a pcm_s16le "$test_root/silence.wav"
        "$REAL_FFMPEG" -nostdin -loglevel error -y -f lavfi -i anoisesrc=r=16000:c=pink:a=0.02:s=1234:d=2 -ac 1 -c:a pcm_s16le "$test_root/pink.wav"
        for kind in silence pink; do
            reset_take; cp "$test_root/$kind.wav" "$runtime/take.wav"
            if run_transcription 2000; then result=0; else result=$?; fi
            evidence="$evidence_root/R1-$kind"
            mkdir -p "$evidence"
            cp "$log_file" "$evidence/log"
            cp "$EVENTS" "$evidence/events"
            if [[ -e $runtime/transcript.txt ]]; then
                cp "$runtime/transcript.txt" "$evidence/transcript.txt"
            else
                printf '%s\n' 'transcript.txt absent' > "$evidence/transcript.absent"
            fi
            count_args=0
            for argfile in "$test_root"/args.*; do
                if [[ -f $argfile ]]; then
                    ((count_args += 1))
                    cp "$argfile" "$evidence/arguments.$count_args"
                fi
            done
            [[ $result == 0 ]] || fail "$kind transcribe failed"
            [[ $count_args == 1 ]] || fail "$kind expected exactly one arguments file/invocation, found $count_args"
            printf '%s\n' -m "$MODEL" -f "$runtime/take.wav" -l "$LANGUAGE" \
                -t "$THREADS" --vad -vm "$VAD_MODEL" -otxt -of "$runtime/transcript" \
                > "$test_root/expected.args"
            cmp "$test_root/args.1" "$test_root/expected.args" ||
                fail "$kind arguments/order mismatch"
            grep -q 'VAD is enabled, processing speech segments only' "$log_file" || fail "$kind missing VAD runtime marker"
            grep -Fq "saving output to '$runtime/transcript.txt'" "$log_file" || fail "$kind missing output marker"
            ! grep -q 'unknown argument' "$log_file" || fail "$kind unknown argument"
            [[ ! -s $runtime/transcript.txt ]] || fail "$kind produced transcript"
            [[ ! -s $EVENTS && ! -e $INPUT && ! -e $INPUT.clipboard ]] ||
                fail "$kind invoked keyboard, Return or clipboard"
        done
        reset_take; cp "$test_root/silence.wav" "$runtime/take.wav"; VAD_MODEL="$test_root/missing"
        if run_transcription 2000; then result=0; else result=$?; fi
        evidence="$evidence_root/R1-missing-model"
        mkdir -p "$evidence"
        cp "$log_file" "$evidence/log"
        cp "$EVENTS" "$evidence/events"
        if [[ -e $runtime/transcript.txt ]]; then
            cp "$runtime/transcript.txt" "$evidence/transcript.txt"
        else
            printf '%s\n' 'transcript.txt absent' > "$evidence/transcript.absent"
        fi
        count_args=0
        for argfile in "$test_root"/args.*; do
            if [[ -f $argfile ]]; then
                ((count_args += 1))
                cp "$argfile" "$evidence/arguments.$count_args"
            fi
        done
        [[ $result != 0 ]] || fail 'missing VAD model succeeded'
        [[ $count_args == 0 ]] || fail "missing model expected zero invocations, found $count_args"
        printf '%s\n' 'no arguments file/invocation' > "$evidence/arguments.absent"
        grep -q 'VAD model is not readable' "$log_file" || fail 'missing model not logged'
        [[ ! -s $EVENTS && ! -e $INPUT && ! -e $INPUT.clipboard ]] ||
            fail 'missing model invoked transcriber, keyboard, Return or clipboard'
        ;;
    R2)
        install_real_wrapper
        curl -fsSL -o "$test_root/es-gracias.oga" https://upload.wikimedia.org/wikipedia/commons/4/46/Es-gracias.oga
        [[ $(stat -c %s "$test_root/es-gracias.oga") == 10322 ]] || fail 'reference audio size mismatch'
        [[ $(sha256sum "$test_root/es-gracias.oga" | cut -d' ' -f1) == c06348f21d7bace028964439fabe0fbfdf052b1bb7a8ad264a9513adcad588bf ]] || fail 'reference audio checksum mismatch'
        # Fibonacci, “Es-gracias.oga”, Wikimedia Commons, CC BY-SA 2.5; converted to mono 16 kHz PCM.
        "$REAL_FFMPEG" -nostdin -loglevel error -y -i "$test_root/es-gracias.oga" -ac 1 -ar 16000 -c:a pcm_s16le "$test_root/gracias.wav"
        duration=$($REAL_FFPROBE -v error -show_entries format=duration -of default=noprint_wrappers=1:nokey=1 "$test_root/gracias.wav")
        duration_ms=$(awk -v d="$duration" 'BEGIN { printf "%d", d * 1000 }')
        (( duration_ms >= 300 )) || fail 'reference duration below 300ms'
        reset_take; cp "$test_root/gracias.wav" "$runtime/take.wav"; SUBMIT=true
        run_transcription "$duration_ms" || fail 'reference transcription failed'
        grep -q 'VAD is enabled, processing speech segments only' "$log_file" || fail 'missing VAD runtime marker'
        grep -Fq "saving output to '$runtime/transcript.txt'" "$log_file" || fail 'missing output marker'
        ! grep -q 'unknown argument' "$log_file" || fail 'unknown argument'
        recognized=$(tr '[:upper:]' '[:lower:]' < "$runtime/transcript.txt" | tr -cd '[:alpha:]')
        [[ $recognized == gracias ]] || fail "recognized <$recognized>"
        expected_text=$(< "$runtime/transcript.txt")
        [[ $(< "$INPUT") == "$expected_text " ]] || fail 'typed text or final space mismatch'
        [[ $(tail -n 1 "$EVENTS") == 'wtype -k Return' ]] || fail 'Return not after text'
        ;;
    R3)
        whisper_cli=$(whisper_cli_path)
        mkdir -p "${whisper_cli%/*}"
        cat > "$whisper_cli" <<'MOCK'
#!/bin/bash
printf 'whisper\n' >> "$EVENTS"
while (($#)); do if [[ $1 == -of ]]; then output=$2; shift; fi; shift; done
printf '%s\n' "$MOCK_TEXT" > "$output.txt"
MOCK
        chmod +x "$whisper_cli"
        SUBMIT=true; export MOCK_TEXT=$'áéíóú ñ — texto\nsegundo   '
        printf '\0' > "$runtime/take.wav"
        run_transcription 300 || fail 'multi-segment transcription failed'
        [[ $(< "$INPUT") == $'áéíóú ñ — texto segundo ' ]] || fail 'joined text/final space mismatch'
        [[ $(tail -n 1 "$EVENTS") == 'wtype -k Return' ]] || fail 'Return order'
        for MOCK_TEXT in '' '   '; do
            export MOCK_TEXT; : > "$EVENTS"; rm -f "$INPUT"
            run_transcription 300 || fail 'empty transcription failed'
            ! grep -Eq '^wtype|^wl-copy' "$EVENTS" || fail 'empty text caused writing'
        done
        : > "$EVENTS"; run_transcription 299 || fail 'short take failed'
        [[ ! -s $EVENTS ]] || fail 'short take invoked transcriber/writer'
        ;;
    *) fail 'Use R1, R2 or R3' ;;
esac
printf 'PASS %s (evidence: %s)\n' "$criterion" "$test_root"
