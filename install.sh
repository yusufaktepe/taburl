#!/bin/sh

set -eu

Prefix=$HOME/.local
Config=${XDG_CONFIG_HOME:-$HOME/.config}
MozillaDir=$Config/mozilla
[ -d "$MozillaDir" ] || MozillaDir=$HOME/.mozilla
Build=1
Uninstall=0
Browsers=
All='google-chrome chromium BraveSoftware/Brave-Browser vivaldi microsoft-edge firefox'
Name=com.taburl.json
ID=dfdaochkjekjofhipdmedphgacfipand
FirefoxID={e037421a-609f-41c2-bcef-0d5910de6f79}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --prefix)
            Prefix=${2:?Missing prefix}
            shift
            ;;
        --no-build) Build=0 ;;
        --uninstall) Uninstall=1 ;;
        chrome|google-chrome) Browsers="$Browsers google-chrome" ;;
        chromium) Browsers="$Browsers chromium" ;;
        brave) Browsers="$Browsers BraveSoftware/Brave-Browser" ;;
        vivaldi) Browsers="$Browsers vivaldi" ;;
        edge|microsoft-edge) Browsers="$Browsers microsoft-edge" ;;
        firefox) Browsers="$Browsers firefox" ;;
        all) Browsers=$All ;;
        -h|--help)
            cat <<EOF
Usage: $0 [OPTIONS] [BROWSER ...]

Browsers: chrome (default), chromium, brave, vivaldi, edge, firefox, all

Options:
  --prefix DIR  Installation prefix (default: ~/.local)
  --no-build    Skip compilation
  --uninstall   Uninstall selected browsers
  -h, --help    Show this help
EOF
            exit 0
            ;;
        *)
            printf 'Unknown argument: %s\n' "$1" >&2
            exit 1
            ;;
    esac
    shift
done

Browsers=${Browsers:-google-chrome}
Bin=${Prefix%/}/bin/taburl

[ "${Prefix#/}" != "$Prefix" ] || {
    echo "Prefix must be absolute" >&2
    exit 1
}

if [ "$Uninstall" -eq 1 ]; then
    for Browser in $Browsers; do
        Dir=$Config/$Browser/NativeMessagingHosts
        if [ "$Browser" = firefox ]; then
            rm -f "$Config/mozilla/native-messaging-hosts/$Name" "$HOME/.mozilla/native-messaging-hosts/$Name"
        else
            rm -f "$Dir/$Name"
        fi
    done

    for Browser in $All; do
        Dir=$Config/$Browser/NativeMessagingHosts
        if [ "$Browser" = firefox ]; then
            [ ! -f "$Config/mozilla/native-messaging-hosts/$Name" ] || exit 0
            Dir=$HOME/.mozilla/native-messaging-hosts
        fi
        [ ! -f "$Dir/$Name" ] || exit 0
    done

    rm -f "$Bin"
    exit 0
fi

cd "$(dirname "$0")"

if [ "$Build" -eq 1 ]; then
    cargo build --release --manifest-path native-host/Cargo.toml
fi

install -Dm755 \
    "${CARGO_TARGET_DIR:-native-host/target}/release/taburl" \
    "$Bin"

for Browser in $Browsers; do
    Dir=$Config/$Browser/NativeMessagingHosts
    Allowed="\"allowed_origins\": [\"chrome-extension://$ID/\"]"
    if [ "$Browser" = firefox ]; then
        Dir=$MozillaDir/native-messaging-hosts
        Allowed="\"allowed_extensions\": [\"$FirefoxID\"]"
    fi
    mkdir -p "$Dir"

    cat > "$Dir/$Name" <<EOF
{
  "name": "com.taburl",
  "description": "TabURL native messaging host",
  "path": "$Bin",
  "type": "stdio",
  $Allowed
}
EOF

    printf 'Registered: %s\n' "$Browser"
done
