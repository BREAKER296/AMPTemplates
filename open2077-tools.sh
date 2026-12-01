#!/bin/bash
# Open2077 AMP helper (Linux)
#   open2077-tools.sh install <download-url or empty>
#   open2077-tools.sh access  <invite codes, comma separated> <applications true|false>
# Part of https://github.com/BREAKER296/AMPTemplates

cd "$(dirname "$0")" || exit 1

install_server() {
    local URL="$1" VER="" PAGE P ARCHIVE SUB
    local UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
    if [ -z "$URL" ]; then
        echo "No download URL set - looking up latest stable build on open2077.net/host..."
        for P in https://open2077.net/host https://open2077.net/en/host https://open2077.net/de/host; do
            PAGE=$(wget -qO- --user-agent="$UA" "$P" 2>/dev/null || curl -fsSL -A "$UA" "$P" 2>/dev/null)
            URL=$(printf '%s' "$PAGE" \
                | sed -e 's|\\u002[Ff]|/|g' -e 's|\\/|/|g' -e 's|&#43;|+|g' -e 's|%2[Bb]|+|g' \
                | grep -oE 'https://cdn[.]open77[.]dev/server/[^"<> ]+-linux-x64[.]tar[.]gz' | head -n1)
            [ -n "$URL" ] && break
            echo "  $P: ${#PAGE} bytes received, no Linux build link found"
        done
        if [ -n "$URL" ]; then echo "Latest build: $URL"; else echo "Could not detect latest build automatically"; fi
    fi

    if [ -n "$URL" ]; then
        VER=$(basename "$(dirname "$URL")")
        if [ -f Open77.Server ] && [ "$(cat .open77-version 2>/dev/null)" = "$VER" ]; then
            echo "Open77 server $VER is already installed - skipping download"
        else
            echo "Downloading Open77 server $VER..."
            if ! wget -q -O open77-server.tar.gz "$URL" 2>/dev/null && ! curl -fsSL -o open77-server.tar.gz "$URL"; then
                echo "Download failed - check the Linux Download URL"
                rm -f open77-server.tar.gz
                exit 1
            fi
        fi
    fi

    ARCHIVE=$(ls -t ./*.tar.gz 2>/dev/null | head -n1)
    if [ -z "$ARCHIVE" ]; then
        [ -f Open77.Server ] && exit 0
        echo "No server found. Set the Linux Download URL or upload the server .tar.gz to the serverfiles folder."
        exit 1
    fi
    echo "Extracting $(basename "$ARCHIVE")..."
    tar -xzf "$ARCHIVE" && rm -f "$ARCHIVE" || exit 1
    if [ ! -f Open77.Server ]; then
        SUB=$(dirname "$(find . -maxdepth 3 -type f -name Open77.Server | head -n1)")
        if [ -n "$SUB" ] && [ "$SUB" != . ]; then cp -a "$SUB"/. . && rm -rf "$SUB"; fi
    fi
    chmod +x Open77.Server 2>/dev/null
    [ -n "$VER" ] && echo "$VER" > .open77-version
    if [ -f Open77.Server ]; then
        echo "Open77 server ${VER:-(manual upload)} installed"
    else
        echo "Open77.Server not found after extraction"; exit 1
    fi
}

apply_access() {
    local CODES APPS LUA F=resources/system/open77_preflight/config.lua
    if [ ! -f "$F" ]; then echo "$F not found - invite codes not applied"; exit 0; fi
    CODES=$(printf '%s' "$1" | tr -cd 'A-Za-z0-9,_-')
    case "$2" in true|True|TRUE|1) APPS=true ;; *) APPS=false ;; esac
    LUA=$(printf '%s' "$CODES" | tr ',' '\n' | sed '/^$/d; s/.*/"&"/' | paste -sd, -)
    # remove earlier AMP blocks (also the broken one-line block of template v5-v15)
    sed -i -e '/AMP-MANAGED-BEGIN.*AMP-MANAGED-END/d' -e '/AMP-MANAGED-BEGIN/,/AMP-MANAGED-END/d' "$F"
    {
        echo '-- AMP-MANAGED-BEGIN (set in AMP: Open2077 > Access)'
        echo 'PreflightConfig = PreflightConfig or {}'
        echo 'PreflightConfig.whitelist = PreflightConfig.whitelist or {}'
        echo "PreflightConfig.whitelist.inviteCodes = { $LUA }"
        echo "PreflightConfig.whitelist.applications = $APPS"
        echo '-- AMP-MANAGED-END'
    } >> "$F"
    echo "Invite codes applied to $F (codes: $(printf '%s' "$CODES" | tr ',' '\n' | grep -c .), applications: $APPS)"
}

case "$1" in
    install) install_server "$2" ;;
    access)  apply_access "$2" "$3" ;;
    *) echo "usage: $0 install <url> | access <codes> <true|false>"; exit 1 ;;
esac
