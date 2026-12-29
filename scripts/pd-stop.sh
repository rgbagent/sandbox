#!/usr/bin/env sh
set -eu

CONTAINER_NAME="${CONTAINER_NAME:-rgbagent-sandbox}"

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

CONTAINER_SESSIONS=$(printf '%s\n' "$ACTIVE_SESSIONS" | awk -v name="$CONTAINER_NAME" '$2 == name { print }')

if [ -z "$CONTAINER_SESSIONS" ]; then
    printf 'Container %s is already stopped.\n' "$CONTAINER_NAME"
    exit 0
fi

printf 'Stopping all active sessions for container %s...\n' "$CONTAINER_NAME"
"$PD_BIN" kill "$CONTAINER_NAME"
printf 'Container %s stopped.\n' "$CONTAINER_NAME"
