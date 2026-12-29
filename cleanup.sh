#!/bin/sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

. "$SCRIPT_DIR/scripts/runtime.sh"

case "$RUNTIME" in
    pd)
        exec "$SCRIPT_DIR/scripts/pd-cleanup.sh"
        ;;
    podman)
        exec "$SCRIPT_DIR/scripts/podman-cleanup.sh"
        ;;
esac
