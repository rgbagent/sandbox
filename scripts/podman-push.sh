#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
VERSION="${VERSION:-}"
COMPRESSION_LEVEL="${COMPRESSION_LEVEL:-9}"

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

case "$COMPRESSION_LEVEL" in
    ''|*[!0-9]*)
        printf '%s\n' 'Error: COMPRESSION_LEVEL must be an integer between 1 and 9.' >&2
        exit 1
        ;;
esac

if [ "$COMPRESSION_LEVEL" -lt 1 ] || [ "$COMPRESSION_LEVEL" -gt 9 ]; then
    printf '%s\n' 'Error: COMPRESSION_LEVEL must be between 1 and 9.' >&2
    exit 1
fi

if ! command -v podman >/dev/null 2>&1; then
    printf '%s\n' 'Error: podman is not installed or not available in PATH.' >&2
    exit 1
fi

if ! ROOTLESS=$(podman info --format '{{.Host.Security.Rootless}}' 2>/dev/null); then
    printf '%s\n' 'Error: could not query Podman. Check that it is installed and working.' >&2
    exit 1
fi

if [ "$ROOTLESS" != 'true' ]; then
    printf '%s\n' 'Error: this script requires rootless Podman. Run it as your regular user, without sudo.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}"

if ! podman manifest exists "$IMAGE:$VERSION" >/dev/null 2>&1; then
    printf 'Error: local multi-architecture manifest not found: %s:%s\n' "$IMAGE" "$VERSION" >&2
    printf '%s\n' 'Run scripts/podman-build.sh with the same VERSION first.' >&2
    exit 1
fi

if ! podman manifest exists "$IMAGE:latest" >/dev/null 2>&1; then
    printf 'Error: local multi-architecture manifest not found: %s:latest\n' "$IMAGE" >&2
    printf '%s\n' 'Run scripts/podman-build.sh with the same VERSION first.' >&2
    exit 1
fi

printf 'Pushing %s:%s and %s:latest to %s\n' "$IMAGE" "$VERSION" "$IMAGE" "$REGISTRY"
printf 'Compression: gzip (level %s)\n\n' "$COMPRESSION_LEVEL"

podman manifest push \
    --all \
    --compression-format gzip \
    --compression-level "$COMPRESSION_LEVEL" \
    "$IMAGE:$VERSION" \
    "docker://$IMAGE:$VERSION"

podman manifest push \
    --all \
    --compression-format gzip \
    --compression-level "$COMPRESSION_LEVEL" \
    "$IMAGE:latest" \
    "docker://$IMAGE:latest"

printf '\nSuccessfully pushed:\n'
printf '  %s:%s\n' "$IMAGE" "$VERSION"
printf '  %s:latest\n' "$IMAGE"
