#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"
HOST_PORT="${HOST_PORT:-4096}"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DEFAULT_AGENT_DIR=$(dirname -- "$REPO_DIR")
AGENT_DIR="${AGENT_DIR:-$DEFAULT_AGENT_DIR}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$AGENT_DIR/workspace}"

if [ -z "$REGISTRY" ] || [ -z "$NAMESPACE" ] || [ -z "$REPOSITORY" ] || [ -z "$TAG" ]; then
    printf '%s\n' 'Error: REGISTRY, NAMESPACE, REPOSITORY, and TAG must not be empty.' >&2
    exit 1
fi

case "$HOST_PORT" in
    ''|*[!0-9]*)
        printf '%s\n' 'Error: HOST_PORT must be a number between 1 and 65535.' >&2
        exit 1
        ;;
esac

if [ "$HOST_PORT" -lt 1 ] || [ "$HOST_PORT" -gt 65535 ]; then
    printf '%s\n' 'Error: HOST_PORT must be a number between 1 and 65535.' >&2
    exit 1
fi

if ! command -v docker >/dev/null 2>&1; then
    printf '%s\n' 'Error: docker is not installed or not available in PATH.' >&2
    exit 1
fi

if ! DOCKER_SECURITY_OPTIONS=$(docker info --format '{{json .SecurityOptions}}' 2>/dev/null); then
    printf '%s\n' 'Error: could not connect to Docker. Check that the daemon is running and accessible.' >&2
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

# Bind mounts and published ports belong to the Docker daemon host, not the CLI client.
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
        printf '%s\n' 'Remote Docker daemons use their own filesystem and network namespace, so the workspace bind mount and localhost port mapping would apply remotely.' >&2
        exit 1
        ;;
esac

if docker container inspect "$CONTAINER_NAME" >/dev/null 2>&1; then
    if [ "$(docker inspect --format '{{.State.Running}}' "$CONTAINER_NAME")" = 'true' ]; then
        printf 'Container %s is already running. Published port:\n' "$CONTAINER_NAME"
        docker port "$CONTAINER_NAME" 4096/tcp
        printf '%s\n' 'Container mounts:'
        docker inspect --format '{{range .Mounts}}{{printf "  %s -> %s\n" .Source .Destination}}{{end}}' "$CONTAINER_NAME"
        exit 0
    fi

    printf 'Error: container %s already exists but is stopped.\n' "$CONTAINER_NAME" >&2
    printf 'Remove it with: docker rm %s\n' "$CONTAINER_NAME" >&2
    printf '%s\n' 'Then run this script again to recreate it with the current settings.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    printf 'Error: image not found: %s\n' "$IMAGE" >&2
    printf '%s\n' 'Run scripts/docker-install.sh first.' >&2
    exit 1
fi

WORKSPACE_CREATED=false

if [ -e "$WORKSPACE_DIR" ] && [ ! -d "$WORKSPACE_DIR" ]; then
    printf 'Error: workspace path exists but is not a directory: %s\n' "$WORKSPACE_DIR" >&2
    exit 1
fi

if [ ! -d "$WORKSPACE_DIR" ]; then
    if ! mkdir -p "$WORKSPACE_DIR"; then
        printf 'Error: could not create workspace directory: %s\n' "$WORKSPACE_DIR" >&2
        exit 1
    fi
    WORKSPACE_CREATED=true
fi

if ! WORKSPACE_DIR=$(CDPATH= cd -- "$WORKSPACE_DIR" && pwd -P); then
    printf '%s\n' 'Error: could not resolve the workspace directory path.' >&2
    exit 1
fi

docker run \
    --detach \
    --name "$CONTAINER_NAME" \
    --pull=never \
    --restart=no \
    --publish "127.0.0.1:${HOST_PORT}:4096" \
    --volume "${WORKSPACE_DIR}:/workspace:Z" \
    "$IMAGE"

printf '\nOpenCode server is running at http://127.0.0.1:%s\n' "$HOST_PORT"
if [ "$WORKSPACE_CREATED" = true ]; then
    printf 'Created missing workspace directory: %s\n' "$WORKSPACE_DIR"
else
    printf 'Using existing workspace directory: %s\n' "$WORKSPACE_DIR"
fi
printf '%s\n' 'Mounted workspace at /workspace (read-write; SELinux-private when enabled).'
