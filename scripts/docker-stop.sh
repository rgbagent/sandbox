#!/usr/bin/env sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"

if [ -z "$CONTAINER_NAME" ]; then
    printf '%s\n' 'Error: CONTAINER_NAME must not be empty.' >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    printf '%s\n' 'Error: docker is not installed or not available in PATH.' >&2
    exit 1
fi

if ! DOCKER_SECURITY_OPTIONS=$(docker info --format '{{json .SecurityOptions}}' 2>/dev/null); then
    printf '%s\n' 'Error: could not connect to Docker. Check that the rootless daemon is running and accessible.' >&2
    exit 1
fi

case "$DOCKER_SECURITY_OPTIONS" in
    *'"name=rootless"'*)
        ;;
    *)
        printf '%s\n' 'Error: this script requires rootless Docker. Start a rootless Docker daemon and run the script as its owning user.' >&2
        exit 1
        ;;
esac

if ! CONTAINER_RUNNING=$(docker container inspect --format '{{.State.Running}}' "$CONTAINER_NAME" 2>/dev/null); then
    printf 'Error: container not found: %s\n' "$CONTAINER_NAME" >&2
    exit 1
fi

if [ "$CONTAINER_RUNNING" != 'true' ]; then
    printf 'Container %s is already stopped.\n' "$CONTAINER_NAME"
    exit 0
fi

docker container stop "$CONTAINER_NAME"
printf 'Stopped container %s.\n' "$CONTAINER_NAME"
