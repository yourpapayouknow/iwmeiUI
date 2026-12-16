#!/usr/bin/env bash
# Optional, from any directory: bash renderer/prepare.sh
# Reads the official Cargo archive (HTTPS fallback); never edits Cargo's cache,
# the framework's manifest, or your application. See the root README to opt in.
set -euo pipefail
cd -- "$(dirname -- "$0")"
crate=i-slint-renderer-software-1.18.1
out="build/$crate"
mkdir -p build
work=$(mktemp -d build/.prepare.XXXXXXXX)
trap 'rm -rf -- "$work"' EXIT

digest() {
    if command -v sha256sum >/dev/null; then
        sha256sum < "$1" | cut -d ' ' -f1
    else
        shasum -a 256 < "$1" | cut -d ' ' -f1
    fi
}

cache=${CARGO_HOME:-"$HOME/.cargo"}
if command -v cygpath >/dev/null; then cache=$(cygpath -u "$cache"); fi
archive="$work/$crate.crate"
for path in "$cache"/registry/cache/*/"$crate.crate"; do
    if [[ -f "$path" ]]; then
        cp -- "$path" "$archive"
        break
    fi
done
if [[ ! -f "$archive" ]]; then
    if [[ ${CARGO_NET_OFFLINE:-false} == true ]]; then
        echo "Offline: fetch $crate into the Cargo cache first." >&2
        exit 1
    fi
    curl --fail --show-error --location --proto '=https' \
        "https://static.crates.io/crates/i-slint-renderer-software/$crate.crate" -o "$archive"
fi
if [[ $(digest "$archive") != 2f8c641e138a2cc96537cac4481f5c7c8bb8dcc66d09acaed269329c8738628a ]]; then
    echo "Unexpected upstream package SHA-256. Not extracting." >&2
    exit 1
fi

tar -xzf "$archive" -C "$work"
# Stop host repositories and core.autocrlf from changing the archive bytes.
GIT_CEILING_DIRECTORIES="$(cd "$work" && pwd -P)" \
    git -C "$work/$crate" -c core.autocrlf=false apply --no-index --whitespace=error < slint-1.18.1.patch
if [[ $(digest "$work/$crate/lib.rs") != a02de6a4c01ab338e7b24d22e231bac33de201d93f20e2cf9bbcc47089a029ce ||
      $(digest "$work/$crate/fonts/vectorfont.rs") != ead327f8ddefc8944205c650b6edf13be41206b07598f9b3ef4ef5ace1169ef9 ]]; then
    echo "Patched files do not match the reference." >&2
    exit 1
fi

if [[ -e "$out" || -L "$out" ]]; then
    if [[ -L "$out" ]] || ! diff -qr "$work/$crate" "$out"; then
        echo "Not overwriting a different $out; inspect it before retrying." >&2
        exit 1
    fi
else
    mv -- "$work/$crate" "$out"
fi
printf 'Verified optional renderer: %s/%s\n' "$PWD" "$out"
