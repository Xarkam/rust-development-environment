#!/usr/bin/env bash
# Linux entry point. Shared logic lives in the Unix installer.
set -euo pipefail
if [[ "$(uname -s)" != Linux ]]; then
    echo "This script is for Linux only." >&2
    exit 1
fi
exec bash "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/install-unix.sh" "$@"
