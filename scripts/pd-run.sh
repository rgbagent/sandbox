#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$PWD/workspace}"

exec pd run \
    --isolated \
    --bind "$WORKSPACE_DIR:/workspace" \
    --work-dir /workspace \
    --detach \
    "$CONTAINER_NAME" \
    -- \
    opencode serve --hostname 127.0.0.1 --port 4096
