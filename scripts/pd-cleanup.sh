#!/bin/sh
set -eu

IMAGE="${IMAGE:-ghcr.io/anomalyco/opencode}"
TAG="${TAG:-latest}"

exec pd remove --image "$IMAGE:$TAG"
