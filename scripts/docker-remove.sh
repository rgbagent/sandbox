#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
TAG="${TAG:-latest}"

if [ -z "$REGISTRY" ] || [ -z "$NAMESPACE" ] || [ -z "$REPOSITORY" ] || [ -z "$TAG" ]; then
    printf '%s\n' 'Error: REGISTRY, NAMESPACE, REPOSITORY, and TAG must not be empty.' >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    printf '%s\n' 'Error: docker is not installed or not available in PATH.' >&2
    exit 1
fi

docker image rm "${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"
