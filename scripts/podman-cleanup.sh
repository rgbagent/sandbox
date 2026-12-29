#!/bin/sh
set -eu

IMAGE="${IMAGE:-ghcr.io/anomalyco/opencode}"
TAG="${TAG:-latest}"

exec podman rmi "$IMAGE:$TAG"
