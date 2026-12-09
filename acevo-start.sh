#!/bin/bash
# Assetto Corsa EVO dedicated server start script for AMP (Linux, Wine + Xvfb)
# Part of https://github.com/BREAKER296/AMPTemplates
#
# 1. builds the -serverconfig / -seasondefinition payloads from the AMP settings
#    (environment variables SERVER_*, EVENT_*, ...) with launch_payloads.py from
#    https://github.com/zino1337/acevo-server (MIT), downloaded on Update
# 2. creates the Wine prefix on first start
# 3. runs AssettoCorsaEVOServer.exe under Wine on a virtual X display

cd "$(dirname "$0")" || exit 1

EXE=AssettoCorsaEVOServer.exe
GEN_DIR="${ACEVO_GENERATOR_DIR:-$(cd .. && pwd)/generator}"
unset ACEVO_MODS_DIR  # set by older template versions; the generator does not know it
GEN="$GEN_DIR/scripts/launch_payloads.py"
unset ACEVO_GENERATOR_DIR   # only used by this script; the generator warns about unknown ACEVO_* vars
RUN_DIR="$(mktemp -d /tmp/acevo.XXXXXX)"
XVFB_PID=""
SERVER_PID=""

log() { echo "[ACEVO] $*"; }

cleanup() {
    [ -n "$SERVER_PID" ] && kill -TERM "$SERVER_PID" 2>/dev/null
    for _ in $(seq 1 20); do
        [ -n "$SERVER_PID" ] && kill -0 "$SERVER_PID" 2>/dev/null || break
        sleep 1
    done
    wineserver -k >/dev/null 2>&1
    [ -n "$XVFB_PID" ] && kill -TERM "$XVFB_PID" 2>/dev/null
    rm -rf "$RUN_DIR"
}
trap 'log "Stopping server..."; cleanup; exit 0' TERM INT

# --- checks ---------------------------------------------------------------
if [ ! -f "$EXE" ]; then
    log "ERROR: $EXE not found in $(pwd). Run Update first (needs a Steam account that owns Assetto Corsa EVO)."
    exit 1
fi
if [ ! -f "$GEN" ]; then
    log "ERROR: payload generator missing ($GEN). Run Update first."
    exit 1
fi

# empty values from AMP mean "use the generator default"
for v in $(env | grep -oE '^(SERVER|EVENT|PRACTICE|QUALIFY|WARMUP|RACE|FREEROAM)_[A-Z0-9_]+=$' | tr -d '='); do
    unset "$v"
done
# passwords may legitimately be empty -> keep them as empty strings
export SERVER_DRIVER_PASSWORD="${SERVER_DRIVER_PASSWORD:-}"
export SERVER_SPECTATOR_PASSWORD="${SERVER_SPECTATOR_PASSWORD:-}"
export SERVER_ADMIN_PASSWORD="${SERVER_ADMIN_PASSWORD:-}"

# --- 1. payloads --------------------------------------------------------------
log "Building server configuration..."
if ! python3 -s -E "$GEN" \
        --server-out "$RUN_DIR/server.b64" \
        --season-out "$RUN_DIR/season.b64" \
        --report-out "$RUN_DIR/report.json" \
        --arguments-out "$RUN_DIR/args.bin" 2>"$RUN_DIR/gen.err"; then
    log "ERROR: building the configuration failed:"
    sed 's/^/[ACEVO]   /' "$RUN_DIR/gen.err"
    rm -rf "$RUN_DIR"
    exit 1
fi
sed 's/^WARN: /[ACEVO] Warning: /' "$RUN_DIR/gen.err"

python3 -s -E - "$RUN_DIR/report.json" <<'PY' 2>/dev/null
import json, sys
r = json.load(open(sys.argv[1]))
s, e = r.get("server_summary", {}), r.get("season_summary", {})
print(f"[ACEVO] Server: {s.get('server_name')} | max {s.get('max_players')} drivers | {s.get('car_count')} cars | ports {s.get('ports')}")
print(f"[ACEVO] Event: {e.get('game_type')} | track {e.get('track')} | {e.get('weather')} | durations {e.get('durations')}")
PY

SERVER_PAYLOAD="$(cat "$RUN_DIR/server.b64")"
SEASON_PAYLOAD="$(cat "$RUN_DIR/season.b64")"
EXTRA=()
if [ -s "$RUN_DIR/args.bin" ]; then
    mapfile -d '' -t EXTRA < "$RUN_DIR/args.bin"
fi
if [ -z "$SERVER_PAYLOAD" ] || [ -z "$SEASON_PAYLOAD" ]; then
    log "ERROR: empty configuration payload"
    rm -rf "$RUN_DIR"
    exit 1
fi

# --- 2. virtual display + Wine prefix ----------------------------------------
DISPLAY_NUM=99
while [ -e "/tmp/.X11-unix/X$DISPLAY_NUM" ] || [ -e "/tmp/.X$DISPLAY_NUM-lock" ]; do
    DISPLAY_NUM=$((DISPLAY_NUM + 1))
done
export DISPLAY=":$DISPLAY_NUM"
Xvfb "$DISPLAY" -screen 0 1024x768x24 -nolisten tcp -ac +extension GLX +render >/dev/null 2>&1 &
XVFB_PID=$!
sleep 1
if ! kill -0 "$XVFB_PID" 2>/dev/null; then
    log "ERROR: Xvfb could not be started on $DISPLAY"
    rm -rf "$RUN_DIR"
    exit 1
fi

if [ ! -f "$WINEPREFIX/system.reg" ]; then
    log "First start: creating Wine prefix (this takes a minute)..."
    mkdir -p "$WINEPREFIX"
    # mscoree/mshtml disabled: otherwise Wine opens a "install Wine Mono/Gecko?" dialog
    # on the invisible Xvfb display and waits forever
    if WINEDLLOVERRIDES="mscoree,mshtml=;winemenubuilder.exe=d" timeout 300 wineboot --init >/dev/null 2>&1; then
        timeout 120 wineserver -w >/dev/null 2>&1
        log "Wine prefix ready"
    else
        log "Warning: wineboot did not finish within 5 minutes - continuing anyway"
        wineserver -k >/dev/null 2>&1
    fi
fi

# --- 3. server ---------------------------------------------------------------
# The server overwrites its log file on every start, so after a crash + auto
# restart the evidence is gone. Keep a copy of the previous run (last 10).
SERVER_LOG_DIR="$WINEPREFIX/drive_c/users/$(whoami)/Saved Games/ACE-Server"
SERVER_LOG="$SERVER_LOG_DIR/Assetto Corsa EVO Server.txt"
LOG_ARCHIVE="$(pwd)/../server-logs"
if [ -s "$SERVER_LOG" ]; then
    mkdir -p "$LOG_ARCHIVE"
    stamp=$(date -r "$SERVER_LOG" +%Y-%m-%d_%H-%M-%S 2>/dev/null || date +%Y-%m-%d_%H-%M-%S)
    cp -f "$SERVER_LOG" "$LOG_ARCHIVE/server_$stamp.txt" \
        && log "Previous server log saved as server-logs/server_$stamp.txt"
    ls -1t "$LOG_ARCHIVE"/server_*.txt 2>/dev/null | tail -n +11 | xargs -r rm -f
fi

log "Starting $EXE (Wine $(wine --version 2>/dev/null), display $DISPLAY)"
# Output filter: the server dumps its full configuration (incl. passwords) and
# every loaded module/car at start. Drop those lines and mask any password value.
filter_output() {
    # Wine passes the Windows line endings (CRLF) through. The trailing \r breaks
    # every regex anchored with $ - here and in AMP (join/leave, app ready).
    sed -u -E \
        -e 's/\r$//' \
        -e '/^\[[^]]+\] \[(server|others)\] \[info\] ([[:space:]]|[][{}],?$|Allowed Cars: |Module: |ServerConfiguration pasted|BuildSeasonDefinitionRequest pasted)/d' \
        -e '/^([0-9]+:)?[0-9a-f]{4}:(fixme|err|warn):/d' \
        -e 's/("[a-z_]*password[a-z_]*"[[:space:]]*:[[:space:]]*)"[^"]*"/\1"***"/g'
}
wine "./$EXE" -log_debug=gameplay "${EXTRA[@]}" \
    -serverconfig "$SERVER_PAYLOAD" \
    -seasondefinition "$SEASON_PAYLOAD" > >(filter_output) 2>&1 &
SERVER_PID=$!

wait "$SERVER_PID"
rc=$?
log "Server exited with code $rc"
SERVER_PID=""
cleanup
exit $rc
