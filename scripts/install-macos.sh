#!/usr/bin/env bash
# macOS entry point, compatible with the Bash 3.2 shipped by Apple.
set -euo pipefail
if [[ "$(uname -s)" != Darwin ]]; then
    echo "This script is for macOS only." >&2
    exit 1
fi
exec bash "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/install-unix.sh" "$@"
