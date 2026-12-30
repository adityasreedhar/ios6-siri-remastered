#!/bin/bash
# Siri Server for iOS 6: the computer's half of iOS 6 Siri Remastered.
#
#   curl -fsSL https://raw.githubusercontent.com/adityasreedhar/ios6-siri-remastered/main/install.sh | bash
#
# Everything goes in one folder, ~/siri-server, plus one item that starts it
# when you log in. Run the same line again to update it; your settings stay.
# To remove it all:  ~/siri-server/siri uninstall
set -euo pipefail

DIR="${SIRI_SERVER_DIR:-$HOME/siri-server}"
PORT=8807
FROM="${SIRI_SERVER_SOURCE:-https://github.com/adityasreedhar/ios6-siri-remastered/releases/latest/download/siri-server.tar.gz}"

UV=0.14.0
OLLAMA=0.40.26
OLLAMA_SUM=9398294c675959cbe0e01aa87682dc01efd36a38d307eaa7ce1ba4bae040ab3c
SPEECH=Systran/faster-distil-whisper-small.en

bold() { printf '\n\033[1m%s\033[0m\n' "$*"; }
stop() { printf '\n%s\n' "$*" >&2; exit 1; }
# Typed answers come from the keyboard: the script itself arrives on stdin.
ask() {  # ask "question" "default"
    local a=""
    if { : </dev/tty; } 2>/dev/null; then
        printf '%s ' "$1" >/dev/tty
        IFS= read -r a </dev/tty || a=""
    fi
    printf '%s' "${a:-$2}"
}
sum() { if command -v sha256sum >/dev/null; then sha256sum "$1"; else shasum -a 256 "$1"; fi | cut -d' ' -f1; }
get() {  # get URL FILE SHA256
    curl -fL --retry 3 --progress-bar -o "$2" "$1" || stop "Couldn't download $1. Check the internet connection and run this again."
    [ "$(sum "$2")" = "$3" ] || { rm -f "$2"; stop "The download from $1 was damaged. Run this again."; }
}
answers() { curl -fs -m 3 "$1" >/dev/null 2>&1; }

check() {
    OS=$(uname -s); ARCH=$(uname -m); GPU=0
    case "$OS-$ARCH" in
        Darwin-arm64)
            [ "$(sw_vers -productVersion | cut -d. -f1)" -ge 14 ] || stop "This needs macOS 14 or newer."
            # macOS doesn't let a program that starts by itself read other disks.
            case "$DIR" in /Volumes/*) stop "Siri Server has to be on this Mac's own disk, not on $DIR." ;; esac
            TRIPLE=aarch64-apple-darwin; UV_SUM=9f29a3f22aff771cb5695eb5e3f77e359177e6d09ea0278b0aa3928ec6b63fb1
            MEM=$(( $(sysctl -n hw.memsize) / 1073741824 )) ;;
        Linux-x86_64)  TRIPLE=x86_64-unknown-linux-gnu;  UV_SUM=5ef099434875a9c9178db4c6d058b829f9b0619aaf9258ee38dec848acc216b9 ;;
        Linux-aarch64) TRIPLE=aarch64-unknown-linux-gnu; UV_SUM=8c02faed8eca1fba99194a9ee56c4795ff78d894bb28559cc2898257d7a88fef ;;
        *) stop "This setup is for Macs with Apple Silicon and for Linux. For other computers, see https://github.com/adityasreedhar/ios6-siri-remastered#other-computers" ;;
    esac
    [ "$(id -u)" -ne 0 ] || stop "Run this as yourself, not as root."
    if [ "$OS" = Linux ]; then
        MEM=$(( ($(awk '/MemTotal/{print $2}' /proc/meminfo) + 524288) / 1048576 ))
        if command -v nvidia-smi >/dev/null; then
            GPU=$(nvidia-smi --query-gpu=memory.total --format=csv,noheader,nounits 2>/dev/null | head -1 || true)
            GPU=$(( ${GPU:-0} / 1000 ))
        fi
    fi
    [ "$MEM" -ge 7 ] || stop "This computer has $MEM GB of memory. Siri needs at least 8 GB."
    MODEL=qwen3.5:4b; SIZE=4
    if { [ "$OS" = Darwin ] && [ "$MEM" -ge 24 ]; } || [ "$GPU" -ge 8 ]; then
        MODEL=qwen3.5:9b; SIZE=8
    fi
    mkdir -p "$DIR"
    FREE=$(( $(df -Pk "$DIR" | awk 'NR==2{print $4}') / 1048576 ))
    if [ ! -f "$DIR/settings.env" ] && [ "$FREE" -lt $((SIZE + 4)) ]; then
        stop "There are $FREE GB free on this disk. Siri needs $((SIZE + 4)) GB."
    fi
    if [ ! -f "$DIR/settings.env" ] && curl -s -m 3 "http://localhost:$PORT/" >/dev/null; then
        stop "Something on this computer is already using port $PORT. If it's an older Siri server, stop that first."
    fi
}

questions() {
    CITY=""; UNITS=""
    if [ -f "$DIR/settings.env" ]; then
        bold "Updating Siri Server. Your settings stay as they are."
        return
    fi
    bold "Siri Server for iOS 6"
    echo "This downloads about $SIZE GB into $DIR and starts Siri's server there."
    case "$(ask "Go ahead? [Y/n]" y)" in [Nn]*) rmdir "$DIR" 2>/dev/null || true; stop "Nothing was installed." ;; esac
    CITY=$(ask "Your city, for the weather (Return to skip):" "")
    case "${LC_ALL:-${LC_MEASUREMENT:-${LANG:-en_US}}}" in *_US*|C*|POSIX*) UNITS=imperial ;; *) UNITS=metric ;; esac
    case "$(ask "Fahrenheit or Celsius? [$([ $UNITS = imperial ] && echo F/c || echo f/C)]" "$UNITS")" in
        [Ff]*|imperial) UNITS=imperial ;; [Cc]*|metric) UNITS=metric ;;
    esac
}

fetch() {
    mkdir -p "$DIR/bin" "$DIR/data/config" "$DIR/data/cache/img" "$DIR/download"
    touch "$DIR/.siri-server"

    bold "1 of 4  Siri's server"
    case "$FROM" in
        http*) curl -fL --retry 3 --progress-bar -o "$DIR/download/server.tar.gz" "$FROM" || stop "Couldn't download Siri's server. Check the internet connection and run this again." ;;
        *) cp "$FROM" "$DIR/download/server.tar.gz" ;;
    esac
    rm -rf "$DIR/server.new"; mkdir "$DIR/server.new"
    tar xzf "$DIR/download/server.tar.gz" -C "$DIR/server.new" --strip-components 1
    [ -f "$DIR/server.new/orchestrator/app.py" ] || stop "The server download isn't what it should be. Run this again."

    bold "2 of 4  Python and speech"
    if [ "$("$DIR/bin/uv" --version 2>/dev/null | cut -d' ' -f2)" != "$UV" ]; then
        get "https://github.com/astral-sh/uv/releases/download/$UV/uv-$TRIPLE.tar.gz" "$DIR/download/uv.tar.gz" "$UV_SUM"
        tar xzf "$DIR/download/uv.tar.gz" -C "$DIR/bin" --strip-components 1
    fi
    # All of it inside the folder, and none of this computer's own Python.
    export UV_PYTHON_INSTALL_DIR="$DIR/python" UV_CACHE_DIR="$DIR/download/uv" UV_NO_CONFIG=1 UV_PYTHON_PREFERENCE=only-managed
    [ -x "$DIR/venv/bin/python" ] || "$DIR/bin/uv" venv -q --python 3.12 "$DIR/venv"
    "$DIR/bin/uv" pip sync -q --python "$DIR/venv/bin/python" --require-hashes "$DIR/server.new/requirements.lock" \
        || stop "Couldn't install Python's packages. Run this again."
    (cd "$DIR/server.new/orchestrator" && HF_HOME="$DIR/data/speech" HF_HUB_DISABLE_TELEMETRY=1 HF_HUB_VERBOSITY=error CT2_VERBOSE=-1 STT_MODEL="$SPEECH" "$DIR/venv/bin/python" speech.py) \
        || stop "Couldn't download the speech model. Run this again."

    bold "3 of 4  The language model"
    # An update stays with the Ollama it began with.
    OLLAMA_AT=http://127.0.0.1:11434
    WAS=$(sed -n 's/^OLLAMA_URL=//p' "$DIR/settings.env" 2>/dev/null || true)
    if [ "$WAS" != http://127.0.0.1:11435 ] && answers "$OLLAMA_AT/api/version"; then
        echo "Using the Ollama that's already on this computer."
        pull ollama 127.0.0.1:11434
    elif [ "$OS" = Darwin ]; then
        OLLAMA_AT=http://127.0.0.1:11435
        if [ "$(cat "$DIR/ollama/version" 2>/dev/null)" != "$OLLAMA" ]; then
            get "https://github.com/ollama/ollama/releases/download/v$OLLAMA/ollama-darwin.tgz" "$DIR/download/ollama.tgz" "$OLLAMA_SUM"
            rm -rf "$DIR/ollama"; mkdir "$DIR/ollama"
            tar xzf "$DIR/download/ollama.tgz" -C "$DIR/ollama"
            echo "$OLLAMA" > "$DIR/ollama/version"
        fi
        if ! answers "$OLLAMA_AT/api/version"; then
            OLLAMA_HOST=127.0.0.1:11435 OLLAMA_MODELS="$DIR/data/models" "$DIR/ollama/ollama" serve >"$DIR/download/ollama.log" 2>&1 &
            HELPER=$!; trap 'kill $HELPER 2>/dev/null || true' EXIT
            for _ in $(seq 30); do answers "$OLLAMA_AT/api/version" && break; sleep 1; done
        fi
        pull "$DIR/ollama/ollama" 127.0.0.1:11435
        if [ -n "${HELPER:-}" ]; then kill "$HELPER" 2>/dev/null || true; wait "$HELPER" 2>/dev/null || true; trap - EXIT; fi
    else
        echo "Siri's language model runs on Ollama. Its own installer comes next, and it may ask for your password."
        curl -fsSL https://ollama.com/install.sh | sh || stop "Ollama didn't install. Install it from https://ollama.com, then run this again."
        for _ in $(seq 30); do answers "$OLLAMA_AT/api/version" && break; sleep 1; done
        pull ollama 127.0.0.1:11434
    fi
}

pull() {  # pull OLLAMA-PROGRAM HOST
    [ ! -f "$DIR/settings.env" ] || MODEL=$(sed -n 's/^MYNAH_MODEL=//p' "$DIR/settings.env")
    if command -v "$1" >/dev/null; then OLLAMA_HOST="$2" "$1" pull "$MODEL"
    else curl -fsS -m 7200 "http://$2/api/pull" -d "{\"model\":\"$MODEL\",\"stream\":false}" >/dev/null
    fi || stop "Couldn't download the language model. Run this again: it carries on where it stopped."
}

start() {
    bold "4 of 4  Starting Siri"
    LOCAL=""
    [ "$OS" != Darwin ] || LOCAL="$(scutil --get LocalHostName 2>/dev/null || true)"
    if [ ! -f "$DIR/settings.env" ]; then
        cat > "$DIR/settings.env" <<END
MYNAH_MODEL=$MODEL
STT_MODEL=$SPEECH
DEFAULT_UNITS=$UNITS
SERVER_PORT=$PORT
OLLAMA_URL=$OLLAMA_AT
MYNAH_LLM_KEEP_ALIVE=30m
END
        [ -z "$CITY" ] || printf 'DEFAULT_LOCATION=%q\n' "$CITY" >> "$DIR/settings.env"
    fi
    [ -z "$LOCAL" ] || echo "$LOCAL.local" > "$DIR/data/name"
    [ ! -x "$DIR/siri" ] || "$DIR/siri" stop >/dev/null 2>&1 || true
    rm -rf "$DIR/server"; mv "$DIR/server.new" "$DIR/server"
    cp "$DIR/server/setup/siri" "$DIR/siri"; chmod 755 "$DIR/siri"
    "$DIR/siri" start
    printf 'Waking up'
    READY=""
    for _ in $(seq 60); do
        case "$(curl -fs -m 100 "http://localhost:$PORT/healthz" 2>/dev/null || true)" in
            *'"serving":true'*) READY=yes; break ;;
        esac
        printf '.'; sleep 2
    done
    echo
    [ -n "$READY" ] || stop "Siri's server is installed but isn't answering. See what it says with:  $DIR/siri log"
    if [ -n "$CITY" ]; then
        curl -s -m 30 "http://localhost:$PORT/config" | grep -q '"lat": *null' &&
            echo "I couldn't find $CITY. You can set your city on the page that opens next." || true
    fi
    rm -rf "$DIR/download"
    bold "Siri is ready."
    echo "On your iPad, iPhone or iPod: Settings, Siri Remastered, Find My Server."
    echo "Settings and a place to try it: http://localhost:$PORT"
    [ "$OS" != Darwin ] || { echo "This Mac has to be awake for Siri to answer."; [ -n "${SIRI_SERVER_QUIET:-}" ] || open "http://localhost:$PORT"; }
}

main() { check; questions; fetch; start; }
main
