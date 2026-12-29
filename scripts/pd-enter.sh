#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"

exec pd login "$CONTAINER_NAME"
