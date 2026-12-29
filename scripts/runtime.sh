#!/bin/sh

if [ -n "${RUNTIME:-}" ]; then
    case "$RUNTIME" in
        pd)
            if ! command -v pd >/dev/null 2>&1 &&
               ! command -v proot-distro >/dev/null 2>&1; then
                printf '%s\n' 'Error: PRoot-Distro is not installed.' >&2
                return 1
            fi
            ;;
        podman)
            if ! command -v podman >/dev/null 2>&1; then
                printf '%s\n' 'Error: Podman is not installed.' >&2
                return 1
            fi
            ;;
        *)
            printf 'Error: Unsupported runtime: %s\n' "$RUNTIME" >&2
            return 1
            ;;
    esac
else
    if command -v pd >/dev/null 2>&1 ||
       command -v proot-distro >/dev/null 2>&1; then
        RUNTIME=pd
    elif command -v podman >/dev/null 2>&1; then
        RUNTIME=podman
    else
        printf '%s\n' 'Error: No supported runtime found (pd or Podman).' >&2
        return 1
    fi
fi

export RUNTIME
