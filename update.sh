#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

. "$SCRIPT_DIR/scripts/runtime.sh"

case "$RUNTIME" in
    proot)
        exec "$SCRIPT_DIR/scripts/pd-update.sh" "$@"
        ;;
    podman)
        exec "$SCRIPT_DIR/scripts/podman-update.sh" "$@"
        ;;
    docker)
        exec "$SCRIPT_DIR/scripts/docker-update.sh" "$@"
        ;;
esac
