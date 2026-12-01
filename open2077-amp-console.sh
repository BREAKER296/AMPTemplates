#!/bin/bash
# Open77 <-> AMP console bridge
# Starts Open77.Server and forwards every line typed into the AMP console
# to the server's RCON listener (Open77 RCON protocol v1, loopback only).
# Part of https://github.com/BREAKER296/AMPTemplates

cd "$(dirname "$0")" || exit 1

PORT="${OP77_BRIDGE_RCON_PORT:-11782}"

# RCON password: use OP77_RCON_PASSWORD if set (min. 16 chars), else a random persisted one
if [ -n "$OP77_RCON_PASSWORD" ] && [ "${#OP77_RCON_PASSWORD}" -lt 16 ]; then
    echo "[AMP-RCON] Remote Admin Password is shorter than 16 characters - using an internal random password instead"
fi
if [ "${#OP77_RCON_PASSWORD}" -lt 16 ]; then
    if [ ! -s .rcon-password ]; then
        (umask 077; head -c 96 /dev/urandom | base64 | tr -dc 'A-Za-z0-9' | head -c 40 > .rcon-password)
    fi
    OP77_RCON_PASSWORD="$(cat .rcon-password)"
fi
export OP77_RCON_PASSWORD

# --- Branding: banner / icon from AMP (URL or file name in serverfiles) ---
# get_image <value> <basename> <allowed exts> -> prints the local file name
get_image() {
    local val="$1" base="$2" allowed="$3" ext f
    [ -z "$val" ] && return 1
    if [[ "$val" =~ ^https?:// ]]; then
        ext="${val##*.}"; ext="${ext%%[?#]*}"; ext=$(printf '%s' "$ext" | tr 'A-Z' 'a-z')
        [ "$ext" = jpeg ] && ext=jpg
        [[ " $allowed " == *" $ext "* ]] || ext="${allowed%% *}"
        f="$base.$ext"
        if wget -q -O "$f.tmp" "$val" 2>/dev/null || curl -fsSL -o "$f.tmp" "$val" 2>/dev/null; then
            mv -f "$f.tmp" "$f"
        else
            rm -f "$f.tmp"
            echo "[AMP] Could not download $val" >&2
            [ -f "$f" ] || return 1
            echo "[AMP] Using the previously downloaded $f" >&2
        fi
    else
        f="$val"
    fi
    if [[ "$f" == */* || "$f" == *" "* || ! -f "$f" ]]; then
        echo "[AMP] Image '$f' not found in serverfiles (use a URL or a plain file name without spaces)" >&2
        return 1
    fi
    printf '%s' "$f"
}
BRANDING=()
BANNER=$(get_image "$OP77_AMP_BANNER" server-banner "jpg png webp") || BANNER=""
ICON=$(get_image "$OP77_AMP_ICON" server-icon "png") || ICON=""
if [ -n "$ICON" ] && [ "$(stat -c %s "$ICON")" -gt 262144 ]; then
    echo "[AMP] Icon $ICON is larger than 256 KiB - not used" >&2; ICON=""
fi
TOTAL=0
[ -n "$BANNER" ] && TOTAL=$((TOTAL + $(stat -c %s "$BANNER")))
[ -n "$ICON" ] && TOTAL=$((TOTAL + $(stat -c %s "$ICON")))
if [ -n "$BANNER" ] && [ "$TOTAL" -gt 387000 ]; then
    echo "[AMP] Banner + icon are $((TOTAL / 1024)) KiB together (limit ~378 KiB) - banner NOT used, otherwise the server would drop out of the list. Save the banner as JPEG/WebP ~80% quality." >&2
    BANNER=""
fi
[ -n "$BANNER" ] && BRANDING+=(--set "identity.banner=$BANNER") && echo "[AMP] Banner: $BANNER ($(( $(stat -c %s "$BANNER") / 1024 )) KiB)"
[ -n "$ICON" ] && BRANDING+=(--set "identity.icon=$ICON") && echo "[AMP] Icon: $ICON ($(( $(stat -c %s "$ICON") / 1024 )) KiB)"

./Open77.Server "$@" "${BRANDING[@]}" \
    --set rcon.enabled=true \
    --set rcon.bindAddress=127.0.0.1 \
    --set rcon.port="$PORT" < /dev/null &
PID=$!
trap 'kill -TERM "$PID" 2>/dev/null' TERM INT

json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

send_frame() {
    local s="$1" n
    n=$(printf '%s' "$s" | LC_ALL=C wc -c)
    printf "\\x$(printf %02x $(((n >> 24) & 255)))\\x$(printf %02x $(((n >> 16) & 255)))\\x$(printf %02x $(((n >> 8) & 255)))\\x$(printf %02x $((n & 255)))" >&3
    printf '%s' "$s" >&3
}

# read_frame <timeout seconds> -> sets FRAME
read_frame() {
    local h n
    FRAME=""
    h=$(timeout "$1" dd bs=1 count=4 <&3 2>/dev/null | od -An -tu1)
    set -- $h
    [ $# -eq 4 ] || return 1
    n=$((($1 << 24) + ($2 << 16) + ($3 << 8) + $4))
    [ "$n" -gt 0 ] && [ "$n" -le 1048576 ] || return 1
    FRAME=$(timeout 10 dd bs=1 count="$n" <&3 2>/dev/null)
    return 0
}

# print_body <json> <status>: show "output" (or "error") from the command result
print_body() {
    local b="$1" out err
    out=$(printf '%s' "$b" | grep -o '"output": *"\(\\.\|[^"\\]\)*"' | head -n1 | sed 's/^"output": *"//; s/"$//')
    err=$(printf '%s' "$b" | grep -o '"error": *"\(\\.\|[^"\\]\)*"' | head -n1 | sed 's/^"error": *"//; s/"$//')
    if [ -n "$out" ] || [[ "$b" =~ \"output\":\ *\"\" ]]; then
        out=${out//\\\"/\"}
        printf '%b\n' "$out" | sed 's/^/[RCON] /'
    elif [ -n "$err" ]; then
        echo "[RCON] Error: ${err//\\\"/\"}"
    else
        echo "[RCON] $b"
    fi
    [ -n "$2" ] && [ "$2" != "200" ] && echo "[RCON] (status $2)"
}

run_cmd() {
    local cmd="$1"
    if ! exec 3<>"/dev/tcp/127.0.0.1/$PORT" 2>/dev/null; then
        echo "[AMP-RCON] Cannot reach RCON on 127.0.0.1:$PORT (server still starting?)"
        return
    fi
    if ! read_frame 5 || [[ "$FRAME" != *'"type":"hello"'* ]]; then
        echo "[AMP-RCON] No RCON greeting received"
        exec 3<&-; return
    fi
    send_frame "{\"id\":1,\"op\":\"auth\",\"version\":1,\"password\":\"$(json_escape "$OP77_RCON_PASSWORD")\"}"
    if ! read_frame 5 || [[ "$FRAME" != *'"ok":true'* ]]; then
        echo "[AMP-RCON] Authentication failed: ${FRAME:-no reply}"
        exec 3<&-; return
    fi
    send_frame "{\"id\":2,\"op\":\"command\",\"command\":\"$(json_escape "$cmd")\"}"
    local t=15 got=0 body="" status=""
    while read_frame "$t"; do
        got=1
        case "$FRAME" in
            *'"type":"response"'*)
                status=$(printf '%s' "$FRAME" | grep -o '"status":[0-9]*' | head -n1 | cut -d: -f2) ;;
            *'"type":"data"'*)
                body+=$(printf '%s' "$FRAME" | sed -n 's/.*"data":"\([A-Za-z0-9+\/=]*\)".*/\1/p' | base64 -d 2>/dev/null) ;;
            *'"type":"end"'*)
                if [[ "$FRAME" != *'"error":null'* ]]; then echo "[RCON] Error: $FRAME"; fi
                break ;;
            *'"type":"error"'*|*'"ok":false'*)
                echo "[RCON] Error: $FRAME"; break ;;
            *)
                echo "[RCON] $FRAME" ;;
        esac
        t=3
    done
    if [ "$got" -eq 0 ]; then
        echo "[RCON] No reply to: $cmd"
    elif [ -n "$body" ]; then
        print_body "$body" "$status"
    elif [ -n "$status" ] && [ "$status" != "200" ]; then
        echo "[RCON] HTTP status $status"
    fi
    exec 3<&-
}

while kill -0 "$PID" 2>/dev/null; do
    IFS= read -r -t 1 line
    rc=$?
    if [ $rc -eq 0 ]; then
        line="${line%$'\r'}"
        [ -n "$line" ] && echo "> $line" && run_cmd "$line"
    elif [ $rc -le 128 ]; then
        sleep 1   # stdin closed
    fi
done

wait "$PID"; rc=$?
[ $rc -gt 128 ] && { wait "$PID"; rc=$?; }
exit $rc
