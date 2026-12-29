#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
VERSION="${VERSION:-}"
PLATFORMS="${PLATFORMS:-linux/amd64,linux/arm64}"
COMPRESSION_LEVEL="${COMPRESSION_LEVEL:-9}"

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

if [ -z "$PLATFORMS" ]; then
    printf '%s\n' 'Error: PLATFORMS must not be empty.' >&2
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

if [ ! -f "$CONTAINERFILE" ]; then
    printf 'Error: Containerfile not found: %s\n' "$CONTAINERFILE" >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    printf '%s\n' 'Error: docker is not installed or not available in PATH.' >&2
    exit 1
fi

if ! DOCKER_SECURITY_OPTIONS=$(docker info --format '{{json .SecurityOptions}}' 2>/dev/null); then
    printf '%s\n' 'Error: could not connect to Docker. Check that the rootless daemon is running and accessible.' >&2
    exit 1
fi

case "$DOCKER_SECURITY_OPTIONS" in
    *'"name=rootless"'*)
        ;;
    *)
        printf '%s\n' 'Error: this script requires rootless Docker. Start a rootless Docker daemon and run the script as its owning user.' >&2
        exit 1
        ;;
esac

# Build context and image storage belong to the Docker daemon, so require a local context.
if [ -n "${DOCKER_CONTEXT:-}" ]; then
    DOCKER_CONTEXT_NAME=$DOCKER_CONTEXT
    DOCKER_ENDPOINT=$(docker context inspect "$DOCKER_CONTEXT_NAME" --format '{{.Endpoints.docker.Host}}' 2>/dev/null || true)
elif [ -n "${DOCKER_HOST:-}" ]; then
    DOCKER_ENDPOINT=$DOCKER_HOST
else
    DOCKER_CONTEXT_NAME=$(docker context show 2>/dev/null || true)
    DOCKER_ENDPOINT=$(docker context inspect "$DOCKER_CONTEXT_NAME" --format '{{.Endpoints.docker.Host}}' 2>/dev/null || true)
fi

case "$DOCKER_ENDPOINT" in
    unix://*|npipe://*|fd://*)
        ;;
    tcp://localhost:*|tcp://127.0.0.1:*|tcp://\[::1\]:*)
        ;;
    *)
        printf '%s\n' 'Error: this script requires a local Docker daemon/context.' >&2
        printf '%s\n' 'Remote Docker builders use their own image store, so the build would not be available to the local Docker runtime.' >&2
        exit 1
        ;;
esac

if ! docker buildx version >/dev/null 2>&1; then
    printf '%s\n' 'Error: Docker Buildx is not installed or not available.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}"

printf 'Building %s:%s and %s:latest for %s\n' "$IMAGE" "$VERSION" "$IMAGE" "$PLATFORMS"
printf 'Compression: gzip (level %s)\n\n' "$COMPRESSION_LEVEL"

if ! docker buildx build \
    --builder default \
    --platform "$PLATFORMS" \
    --tag "$IMAGE:$VERSION" \
    --tag "$IMAGE:latest" \
    --output "type=image,push=false,compression=gzip,compression-level=$COMPRESSION_LEVEL,force-compression=true" \
    --file "$CONTAINERFILE" \
    "$REPO_DIR"; then
    printf '\n%s\n' 'Docker build failed.' >&2
    printf '%s\n' 'Multi-platform local builds require the containerd image store (Docker Engine 29+ or a Docker Desktop installation with containerd image store enabled).' >&2
    printf '%s\n' 'Alternatively, set PLATFORMS to a single platform.' >&2
    exit 1
fi

printf '\nBuild completed. Images are available locally:\n'
printf '  %s:%s\n' "$IMAGE" "$VERSION"
printf '  %s:latest\n' "$IMAGE"
printf '%s\n' 'Nothing was pushed to a registry.'
