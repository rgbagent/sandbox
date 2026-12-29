#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"

if [ -z "$REGISTRY" ] || [ -z "$NAMESPACE" ] || [ -z "$REPOSITORY" ] || [ -z "$TAG" ] || [ -z "$CONTAINER_NAME" ]; then
    printf '%s\n' 'Error: REGISTRY, NAMESPACE, REPOSITORY, TAG, and CONTAINER_NAME must not be empty.' >&2
    exit 1
fi

case "$CONTAINER_NAME" in
    [!a-zA-Z0-9]*|*[!a-zA-Z0-9_.-]*)
        printf '%s\n' 'Error: CONTAINER_NAME must start with a letter or digit and contain only letters, digits, underscores, dots, or hyphens.' >&2
        exit 1
        ;;
esac

if command -v proot-distro >/dev/null 2>&1; then
    PD_BIN=proot-distro
elif command -v pd >/dev/null 2>&1; then
    PD_BIN=pd
else
    printf '%s\n' 'Error: proot-distro is not installed or not available in PATH.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"

printf 'Installing %s as PRoot-Distro container %s...\n' "$IMAGE" "$CONTAINER_NAME"
"$PD_BIN" install --name "$CONTAINER_NAME" "$IMAGE"
