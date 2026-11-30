#!/bin/sh

set -eu

Version=${1:?Usage: $0 VERSION}

if ! printf '%s\n' "$Version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$'; then
    printf 'Invalid version: %s\n' "$Version" >&2
    exit 1
fi

cd "$(dirname "$0")"

sed -i -E 's/^([[:space:]]*"version":[[:space:]]*")[^"]+"/\1'"$Version"'"/' \
    extension/manifest.json \
    extension/manifest.json.firefox

sed -i -E 's/^version = ".*"/version = "'"$Version"'"/' \
    native-host/Cargo.toml
