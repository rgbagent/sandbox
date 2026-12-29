#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

. "$SCRIPT_DIR/scripts/runtime.sh"

case "$RUNTIME" in
    proot)
        exec "$SCRIPT_DIR/scripts/pd-build.sh" "$@"
        ;;
    podman)
        exec "$SCRIPT_DIR/scripts/podman-build.sh" "$@"
        ;;
    docker)
        exec "$SCRIPT_DIR/scripts/docker-build.sh" "$@"
        ;;
esac
