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

if command -v proot-distro >/dev/null 2>&1; then
    PD_BIN=proot-distro
elif command -v pd >/dev/null 2>&1; then
    PD_BIN=pd
else
    printf '%s\n' 'Error: proot-distro is not installed or not available in PATH.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"

if ! CACHED_IMAGES=$("$PD_BIN" list --image --quiet); then
    printf '%s\n' 'Error: could not list cached PRoot-Distro images.' >&2
    exit 1
fi

contains_line() {
    printf '%s\n' "$1" | grep -F -x "$2" >/dev/null 2>&1
}

if ! contains_line "$CACHED_IMAGES" "$IMAGE"; then
    printf 'Image is not cached: %s\n' "$IMAGE"
    exit 0
fi

printf 'Removing cached image %s...\n' "$IMAGE"
"$PD_BIN" remove --image "$IMAGE"
printf '%s\n' 'Installed PRoot-Distro containers are unchanged.'
