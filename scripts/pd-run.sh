#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$PWD/workspace}"

if [ "${OPENCODE_PASSWORD+x}" = x ]; then
    set -- --env "OPENCODE_PASSWORD=$OPENCODE_PASSWORD"
else
    set --
fi

exec pd run \
    --isolated \
    --bind "$WORKSPACE_DIR:/workspace" \
    --work-dir /workspace \
    --detach \
    "$@" \
    "$CONTAINER_NAME" \
    -- \
    serve --hostname 127.0.0.1 --port 4096
