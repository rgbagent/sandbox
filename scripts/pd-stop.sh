#!/bin/sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-opencode}"

exec pd kill "$CONTAINER_NAME"
