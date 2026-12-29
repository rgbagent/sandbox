#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"

if [ "$(podman inspect --format '{{.State.Running}}' "$CONTAINER_NAME")" != true ]; then
    podman start "$CONTAINER_NAME"
fi

exec podman exec --interactive --tty "$CONTAINER_NAME" /bin/sh
