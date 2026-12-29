#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
VERSION="${VERSION:-}"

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

# Images and pushes belong to the Docker daemon, so require a local context.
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
        printf '%s\n' 'Remote Docker daemons use a separate image store, so the locally built images would not be available to push.' >&2
        exit 1
        ;;
esac

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}"

if ! docker image inspect "$IMAGE:$VERSION" >/dev/null 2>&1; then
    printf 'Error: local image not found: %s:%s\n' "$IMAGE" "$VERSION" >&2
    printf '%s\n' 'Run scripts/docker-build.sh with the same VERSION first.' >&2
    exit 1
fi

if ! docker image inspect "$IMAGE:latest" >/dev/null 2>&1; then
    printf 'Error: local image not found: %s:latest\n' "$IMAGE" >&2
    printf '%s\n' 'Run scripts/docker-build.sh with the same VERSION first.' >&2
    exit 1
fi

printf 'Pushing %s:%s and %s:latest to %s\n\n' "$IMAGE" "$VERSION" "$IMAGE" "$REGISTRY"

docker push "$IMAGE:$VERSION"
docker push "$IMAGE:latest"

printf '\nSuccessfully pushed:\n'
printf '  %s:%s\n' "$IMAGE" "$VERSION"
printf '  %s:latest\n' "$IMAGE"
