#!/bin/bash
# Native macOS build. Keep the pinned raylib archive inside the checkout.
set -euo pipefail
cd "$(dirname "$0")"

if [[ $(uname -sm) != "Darwin arm64" ]]; then
    echo "Use this script on an Apple Silicon Mac. On Windows use build.ps1." >&2
    exit 1
fi
if ! command -v blood >/dev/null; then
    export PATH="$HOME/.blood/bin:$PATH"
fi
if ! command -v blood >/dev/null; then
    echo "Install Blood 0.0.24 for macOS arm64 first." >&2
    exit 1
fi
blood --version

raylib=raylib-6.2_macos
archive=".deps/$raylib.tar.gz"
sha=100437734a44d56ed9d2a1c4b249dbfc6d6cc3477a45e306f9f56fe5f1e2b4ef
mkdir -p .deps
if [[ ! -f "$archive" ]]; then
    curl -fSL --retry 2 "https://github.com/raysan5/raylib/releases/download/6.2/$raylib.tar.gz" -o "$archive.part"
    mv "$archive.part" "$archive"
fi
if ! echo "$sha  $archive" | shasum -a 256 -c -; then
    echo "Invalid raylib archive. Remove $archive and retry." >&2
    exit 1
fi
# Extract only the static library so Studio also works in isolation.
tar -xzf "$archive" -C .deps "$raylib/lib/libraylib.a" "$raylib/LICENSE"

blood check
blood test
blood lint
blood build -o Studio
echo "Run ./Studio to open Blood Forge."
