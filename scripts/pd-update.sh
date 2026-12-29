#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
TAG="${TAG:-latest}"
CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REMOVE_SCRIPT="$SCRIPT_DIR/pd-remove.sh"
INSTALL_SCRIPT="$SCRIPT_DIR/pd-install.sh"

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

if [ ! -f "$REMOVE_SCRIPT" ] || [ ! -f "$INSTALL_SCRIPT" ]; then
    printf '%s\n' 'Error: pd-install.sh or pd-remove.sh is missing from the scripts directory.' >&2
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

if ! INSTALLED_CONTAINERS=$("$PD_BIN" list --quiet); then
    printf '%s\n' 'Error: could not list installed PRoot-Distro containers.' >&2
    exit 1
fi

contains_line() {
    printf '%s\n' "$1" | grep -F -x "$2" >/dev/null 2>&1
}

if ! contains_line "$INSTALLED_CONTAINERS" "$CONTAINER_NAME"; then
    printf 'Error: PRoot-Distro container not found: %s\n' "$CONTAINER_NAME" >&2
    printf 'Install it with: scripts/pd-install.sh\n' >&2
    exit 1
fi

TEMP_CONTAINER_NAME="${CONTAINER_NAME}-update-$$"

if contains_line "$INSTALLED_CONTAINERS" "$TEMP_CONTAINER_NAME"; then
    printf 'Error: temporary container name is already in use: %s\n' "$TEMP_CONTAINER_NAME" >&2
    exit 1
fi

IMAGE="${REGISTRY%/}/${NAMESPACE}/${REPOSITORY}:${TAG}"
TEMP_CONTAINER_CREATED=false

cleanup() {
    if [ "$TEMP_CONTAINER_CREATED" = true ]; then
        if ! "$PD_BIN" remove "$TEMP_CONTAINER_NAME" >/dev/null 2>&1; then
            printf 'Warning: could not remove temporary container %s.\n' "$TEMP_CONTAINER_NAME" >&2
        fi
    fi
}

trap cleanup 0

printf 'Refreshing cached image %s...\n' "$IMAGE"
REGISTRY="$REGISTRY" \
NAMESPACE="$NAMESPACE" \
REPOSITORY="$REPOSITORY" \
TAG="$TAG" \
sh "$REMOVE_SCRIPT"

printf 'Pulling %s into temporary container %s...\n' "$IMAGE" "$TEMP_CONTAINER_NAME"
REGISTRY="$REGISTRY" \
NAMESPACE="$NAMESPACE" \
REPOSITORY="$REPOSITORY" \
TAG="$TAG" \
CONTAINER_NAME="$TEMP_CONTAINER_NAME" \
sh "$INSTALL_SCRIPT"
TEMP_CONTAINER_CREATED=true

printf 'Removing temporary container %s...\n' "$TEMP_CONTAINER_NAME"
"$PD_BIN" remove "$TEMP_CONTAINER_NAME"
TEMP_CONTAINER_CREATED=false

trap - 0

printf '\nUpdated cached image: %s\n' "$IMAGE"
printf 'Existing container %s was not changed and still uses its current filesystem.\n' "$CONTAINER_NAME"
