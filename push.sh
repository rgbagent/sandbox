#!/usr/bin/env sh
set -eu

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

. "$SCRIPT_DIR/scripts/runtime.sh"

case "$RUNTIME" in
    proot)
        printf '%s\n' 'Error: the universal push script does not support PRoot-Distro.' >&2
        printf '%s\n' 'PRoot-Distro can push only a single-architecture image and may overwrite a multi-architecture registry tag.' >&2
        printf '%s\n' 'To force a PRoot-Distro push, invoke scripts/pd-push.sh directly with FORCE_PUSH=1.' >&2
        exit 1
        ;;
    podman)
        exec "$SCRIPT_DIR/scripts/podman-push.sh" "$@"
        ;;
    docker)
        exec "$SCRIPT_DIR/scripts/docker-push.sh" "$@"
        ;;
esac
