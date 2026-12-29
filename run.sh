#!/bin/sh
set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"

WORKSPACE_DIR="${WORKSPACE_DIR:-$PWD/workspace}"

if [ ! -d "$WORKSPACE_DIR" ]; then
    mkdir -p "$WORKSPACE_DIR"
    printf 'Created workspace directory: %s\n' "$WORKSPACE_DIR"
fi

export WORKSPACE_DIR

. "$SCRIPT_DIR/scripts/runtime.sh"

case "$RUNTIME" in
    pd)
        exec "$SCRIPT_DIR/scripts/pd-run.sh"
        ;;
    podman)
        exec "$SCRIPT_DIR/scripts/podman-run.sh"
        ;;
esac
