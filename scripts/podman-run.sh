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

if podman container exists "$CONTAINER_NAME"; then
    if [ "$(podman inspect --format '{{.State.Running}}' "$CONTAINER_NAME")" = 'true' ]; then
        printf 'Container %s is already running. Published port:\n' "$CONTAINER_NAME"
        podman port "$CONTAINER_NAME" 4096/tcp
        printf '%s\n' 'Container mounts:'
        podman inspect --format '{{range .Mounts}}{{printf "  %s -> %s\n" .Source .Destination}}{{end}}' "$CONTAINER_NAME"
        exit 0
    fi

    printf 'Error: container %s already exists but is stopped.\n' "$CONTAINER_NAME" >&2
    printf 'Remove it with: podman rm %s\n' "$CONTAINER_NAME" >&2
    printf '%s\n' 'Then run this script again to recreate it with the current settings.' >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"

if ! podman image exists "$IMAGE"; then
    printf 'Error: image not found: %s\n' "$IMAGE" >&2
    printf '%s\n' 'Run scripts/podman-install.sh first.' >&2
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

podman run \
    --detach \
    --name "$CONTAINER_NAME" \
    --pull=never \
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
