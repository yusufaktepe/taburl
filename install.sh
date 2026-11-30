#!/bin/sh

set -eu

Prefix=$HOME/.local
Config=${XDG_CONFIG_HOME:-$HOME/.config}
Build=1
Uninstall=0
Browsers=
All='google-chrome chromium BraveSoftware/Brave-Browser vivaldi microsoft-edge'
Name=com.current_tab_url.json
ID=dfdaochkjekjofhipdmedphgacfipand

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
        all) Browsers=$All ;;
        -h|--help)
            cat <<EOF
Usage: $0 [OPTIONS] [BROWSER ...]

Browsers: chrome (default), chromium, brave, vivaldi, edge, all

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
Bin=${Prefix%/}/bin/chrome-current-url

[ "${Prefix#/}" != "$Prefix" ] || {
    echo "Prefix must be absolute" >&2
    exit 1
}

if [ "$Uninstall" -eq 1 ]; then
    for Browser in $Browsers; do
        rm -f "$Config/$Browser/NativeMessagingHosts/$Name"
    done

    for Browser in $All; do
        [ ! -f "$Config/$Browser/NativeMessagingHosts/$Name" ] || exit 0
    done

    rm -f "$Bin"
    exit 0
fi

cd "$(dirname "$0")"

if [ "$Build" -eq 1 ]; then
    cargo build --release --manifest-path native-host/Cargo.toml
fi

install -Dm755 \
    "${CARGO_TARGET_DIR:-native-host/target}/release/chrome-current-url" \
    "$Bin"

for Browser in $Browsers; do
    Dir=$Config/$Browser/NativeMessagingHosts
    mkdir -p "$Dir"

    cat > "$Dir/$Name" <<EOF
{
  "name": "com.current_tab_url",
  "description": "Current Chrome tab URL",
  "path": "$Bin",
  "type": "stdio",
  "allowed_origins": ["chrome-extension://$ID/"]
}
EOF

    printf 'Registered: %s\n' "$Browser"
done

