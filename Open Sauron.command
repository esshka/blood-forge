#!/bin/bash
set -eu
cd "$(dirname "$0")"
if [[ ! -x ./Studio ]]; then
    echo "Build Studio with ./build.sh first." >&2
    exit 1
fi
if [[ ! -e Sauron.pose ]]; then
    cp characters/Sauron.pose Sauron.pose
fi
exec ./Studio --character characters/Sauron.forge --pose
