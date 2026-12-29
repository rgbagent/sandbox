#!/usr/bin/env sh

if [ -n "${RUNTIME:-}" ]; then
    case "$RUNTIME" in
        proot)
            if ! command -v proot-distro >/dev/null 2>&1 && ! command -v pd >/dev/null 2>&1; then
                printf '%s\n' 'Error: RUNTIME=proot was requested, but neither proot-distro nor pd is available in PATH.' >&2
                exit 1
            fi
            ;;
        podman)
            if ! command -v podman >/dev/null 2>&1; then
                printf '%s\n' 'Error: RUNTIME=podman was requested, but podman is not available in PATH.' >&2
                exit 1
            fi
            ;;
        docker)
            if ! command -v docker >/dev/null 2>&1; then
                printf '%s\n' 'Error: RUNTIME=docker was requested, but docker is not available in PATH.' >&2
                exit 1
            fi
            ;;
        *)
            printf 'Error: unsupported RUNTIME value: %s\n' "$RUNTIME" >&2
            printf '%s\n' 'Supported values: proot, podman, docker.' >&2
            exit 1
            ;;
    esac
else
    if command -v proot-distro >/dev/null 2>&1 || command -v pd >/dev/null 2>&1; then
        RUNTIME=proot
    elif command -v podman >/dev/null 2>&1; then
        RUNTIME=podman
    elif command -v docker >/dev/null 2>&1; then
        RUNTIME=docker
    else
        printf '%s\n' 'Error: no supported runtime found.' >&2
        printf '%s\n' 'Install PRoot-Distro, Podman, or Docker, or set RUNTIME explicitly.' >&2
        exit 1
    fi
fi

export RUNTIME
