#!/bin/sh
set -eu

IMAGE="${IMAGE:-ghcr.io/anomalyco/opencode}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-opencode}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$PWD/workspace}"
HOST_PORT="${HOST_PORT:-4096}"

if podman container exists "$CONTAINER_NAME"; then
    RUNNING="$(podman inspect --format '{{.State.Running}}' "$CONTAINER_NAME")"

    if [ "${OPENCODE_PASSWORD+x}" = x ]; then
        if [ -n "$OPENCODE_PASSWORD" ]; then
            podman update --env "OPENCODE_PASSWORD=$OPENCODE_PASSWORD" "$CONTAINER_NAME"
        else
            podman update --unsetenv OPENCODE_PASSWORD "$CONTAINER_NAME"
        fi

        if [ "$RUNNING" = true ]; then
            exec podman restart "$CONTAINER_NAME"
        fi
    fi

    if [ "$RUNNING" = true ]; then
        exit 0
    fi

    exec podman start "$CONTAINER_NAME"
fi

if [ -n "${OPENCODE_PASSWORD:-}" ]; then
    set -- --env "OPENCODE_PASSWORD=$OPENCODE_PASSWORD"
else
    set --
fi

exec podman run \
    --detach \
    --name "$CONTAINER_NAME" \
    --publish "127.0.0.1:$HOST_PORT:4096" \
    --volume "$WORKSPACE_DIR:/workspace:Z" \
    --workdir /workspace \
    "$@" \
    "$IMAGE:$TAG" \
    serve --hostname 0.0.0.0 --port 4096
