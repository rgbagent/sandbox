#!/usr/bin/env sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"

if [ -z "$CONTAINER_NAME" ]; then
    printf '%s\n' 'Error: CONTAINER_NAME must not be empty.' >&2
    exit 1
fi

if ! command -v podman >/dev/null 2>&1; then
    printf '%s\n' 'Error: podman is not installed or not available in PATH.' >&2
    exit 1
fi

if ! ROOTLESS=$(podman info --format '{{.Host.Security.Rootless}}' 2>/dev/null); then
    printf '%s\n' 'Error: could not query Podman. Check that it is installed and working.' >&2
    exit 1
fi

if [ "$ROOTLESS" != 'true' ]; then
    printf '%s\n' 'Error: this script requires rootless Podman. Run it as your regular user, without sudo.' >&2
    exit 1
fi

if ! podman container exists "$CONTAINER_NAME"; then
    printf 'Error: container not found: %s\n' "$CONTAINER_NAME" >&2
    exit 1
fi

if [ "$(podman inspect --format '{{.State.Running}}' "$CONTAINER_NAME")" != 'true' ]; then
    printf 'Container %s is already stopped.\n' "$CONTAINER_NAME"
    exit 0
fi

podman container stop "$CONTAINER_NAME"
printf 'Stopped container %s.\n' "$CONTAINER_NAME"
