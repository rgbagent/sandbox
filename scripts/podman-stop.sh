#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"

exec podman stop "$CONTAINER_NAME"
