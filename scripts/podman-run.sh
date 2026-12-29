#!/bin/sh
set -eu

IMAGE="${IMAGE:-ghcr.io/anomalyco/opencode}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-opencode}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$PWD/workspace}"
HOST_PORT="${HOST_PORT:-4096}"

if podman container exists "$CONTAINER_NAME"; then
    exec podman start "$CONTAINER_NAME"
fi

exec podman run \
    --detach \
    --name "$CONTAINER_NAME" \
    --publish "127.0.0.1:$HOST_PORT:4096" \
    --volume "$WORKSPACE_DIR:/workspace:Z" \
    --workdir /workspace \
    "$IMAGE:$TAG" \
    serve --hostname 0.0.0.0 --port 4096
