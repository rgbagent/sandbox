#!/bin/sh
set -eu

IMAGE="${IMAGE:-ghcr.io/anomalyco/opencode}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-opencode}"

exec pd install --name "$CONTAINER_NAME" "$IMAGE:$TAG"
