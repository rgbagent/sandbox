#!/usr/bin/env sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"
HOST_PORT="${HOST_PORT:-4096}"

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
DEFAULT_AGENT_DIR=$(dirname -- "$REPO_DIR")
AGENT_DIR="${AGENT_DIR:-$DEFAULT_AGENT_DIR}"
WORKSPACE_DIR="${WORKSPACE_DIR:-$AGENT_DIR/workspace}"

if [ -z "$CONTAINER_NAME" ]; then
    printf '%s\n' 'Error: CONTAINER_NAME must not be empty.' >&2
    exit 1
fi

case "$CONTAINER_NAME" in
    [!a-zA-Z0-9]*|*[!a-zA-Z0-9_.-]*)
        printf '%s\n' 'Error: CONTAINER_NAME must start with a letter or digit and contain only letters, digits, underscores, dots, or hyphens.' >&2
        exit 1
        ;;
esac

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

if ! printf '%s\n' "$INSTALLED_CONTAINERS" | grep -F -x "$CONTAINER_NAME" >/dev/null 2>&1; then
    printf 'Error: PRoot-Distro container not found: %s\n' "$CONTAINER_NAME" >&2
    printf '%s\n' 'Run scripts/pd-install.sh first.' >&2
    exit 1
fi

if ! ACTIVE_SESSIONS=$("$PD_BIN" ps); then
    printf '%s\n' 'Error: could not list active PRoot-Distro sessions.' >&2
    exit 1
fi

RUNNING_SESSION=$(printf '%s\n' "$ACTIVE_SESSIONS" | awk -v name="$CONTAINER_NAME" '$2 == name && $3 ~ /^run/ { print; exit }')

if [ -n "$RUNNING_SESSION" ]; then
    printf 'A run session already exists for container %s:\n' "$CONTAINER_NAME"
    printf '%s\n' "$RUNNING_SESSION"
    printf '%s\n' 'Not starting a duplicate session.'
    exit 0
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

case "$WORKSPACE_DIR" in
    *:*)
        printf '%s\n' 'Error: WORKSPACE_DIR must not contain a colon because PRoot-Distro uses it to separate bind source and destination.' >&2
        exit 1
        ;;
esac

# PRoot shares the host network, so bind OpenCode to loopback only.
if ! "$PD_BIN" run \
    --isolated \
    --bind "$WORKSPACE_DIR:/workspace" \
    --work-dir /workspace \
    --detach \
    "$CONTAINER_NAME" \
    -- serve --hostname 127.0.0.1 --port "$HOST_PORT"; then
    printf '%s\n' 'Error: failed to start the OpenCode server session.' >&2
    exit 1
fi

printf '\nOpenCode server is running at http://127.0.0.1:%s\n' "$HOST_PORT"
if [ "$WORKSPACE_CREATED" = true ]; then
    printf 'Created missing workspace directory: %s\n' "$WORKSPACE_DIR"
else
    printf 'Using existing workspace directory: %s\n' "$WORKSPACE_DIR"
fi
printf '%s\n' 'Mounted workspace at /workspace (read-write).'
printf '%s\n' 'PRoot-Distro detached session output is discarded; use proot-distro ps to inspect sessions and proot-distro kill to stop the session.'
