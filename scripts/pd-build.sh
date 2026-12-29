#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
VERSION="${VERSION:-}"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CONTAINERFILE="$REPO_DIR/Containerfile"

if [ -z "$REGISTRY" ] || [ -z "$NAMESPACE" ] || [ -z "$REPOSITORY" ]; then
    printf '%s\n' 'Error: REGISTRY, NAMESPACE, and REPOSITORY must not be empty.' >&2
    exit 1
fi

if [ -z "$VERSION" ]; then
    printf '%s\n' 'Error: VERSION is required (for example: VERSION=0.1.0).' >&2
    exit 1
fi

if ! printf '%s\n' "$VERSION" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$'; then
    printf 'Error: invalid VERSION: %s\n' "$VERSION" >&2
    printf '%s\n' 'Use a version such as 0.1.0 or 0.1.0-rc.1.' >&2
    exit 1
fi

if [ "${#VERSION}" -gt 128 ]; then
    printf '%s\n' 'Error: VERSION must not exceed 128 characters.' >&2
    exit 1
fi

if [ ! -f "$CONTAINERFILE" ]; then
    printf 'Error: Containerfile not found: %s\n' "$CONTAINERFILE" >&2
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

if ! command -v proot >/dev/null 2>&1; then
    printf '%s\n' 'Error: proot is required because the Containerfile contains RUN instructions.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}"

printf 'Building %s:%s and %s:latest for the host architecture\n' "$IMAGE" "$VERSION" "$IMAGE"
printf '%s\n' 'Compression: gzip (PRoot-Distro default; compression level is not configurable)'
printf '%s\n\n' 'The build will be stored locally. Nothing will be pushed to a registry.'

"$PD_BIN" build \
    --file "$CONTAINERFILE" \
    --tag "$IMAGE:$VERSION" \
    --tag "$IMAGE:latest" \
    "$REPO_DIR"

printf '\nBuild completed. Images are available in the local PRoot-Distro cache:\n'
printf '  %s:%s\n' "$IMAGE" "$VERSION"
printf '  %s:latest\n' "$IMAGE"
printf '%s\n' 'Nothing was pushed to a registry.'
