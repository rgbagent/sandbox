#!/usr/bin/env sh
set -eu

REGISTRY="${REGISTRY:-ghcr.io}"
NAMESPACE="${NAMESPACE:-rgbagent}"
REPOSITORY="${REPOSITORY:-sandbox}"
VERSION="${VERSION:-}"
FORCE_PUSH="${FORCE_PUSH:-}"

REGISTRY=${REGISTRY%/}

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

if [ "$FORCE_PUSH" != '1' ]; then
    printf '%s\n' 'Error: PRoot-Distro pushes a single-architecture manifest and overwrites the destination tag.' >&2
    printf '%s\n' 'This can replace a multi-architecture image in the registry.' >&2
    printf '%s\n' 'Set FORCE_PUSH=1 to confirm that you want to overwrite both tags.' >&2
    exit 1
fi

if [ -n "${PD_DOCKER_AUTH:-}" ]; then
    case "$PD_DOCKER_AUTH" in
        *:*)
            PD_AUTH_USERNAME=${PD_DOCKER_AUTH%%:*}
            PD_AUTH_TOKEN=${PD_DOCKER_AUTH#*:}
            if [ -z "$PD_AUTH_USERNAME" ] || [ -z "$PD_AUTH_TOKEN" ]; then
                printf '%s\n' 'Error: PD_DOCKER_AUTH must use the format username:token.' >&2
                exit 1
            fi
            ;;
        *)
            printf '%s\n' 'Error: PD_DOCKER_AUTH must use the format username:token.' >&2
            exit 1
            ;;
    esac
elif [ "$REGISTRY" = 'ghcr.io' ]; then
    printf '%s\n' 'Error: PD_DOCKER_AUTH is required for GHCR pushes.' >&2
    printf '%s\n' 'Set it to your GitHub username and a PAT with write:packages (username:token).' >&2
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

IMAGE="$REGISTRY/$NAMESPACE/$REPOSITORY"

if ! CACHED_IMAGES=$("$PD_BIN" list --image --quiet); then
    printf '%s\n' 'Error: could not list cached PRoot-Distro images.' >&2
    exit 1
fi

contains_line() {
    printf '%s\n' "$1" | grep -F -x "$2" >/dev/null 2>&1
}

for PUSH_TAG in "$VERSION" latest; do
    if ! contains_line "$CACHED_IMAGES" "$IMAGE:$PUSH_TAG"; then
        printf 'Error: image is not cached locally: %s:%s\n' "$IMAGE" "$PUSH_TAG" >&2
        printf 'Run scripts/pd-build.sh with VERSION=%s first.\n' "$VERSION" >&2
        exit 1
    fi
done

printf 'Force-pushing single-architecture images to %s\n' "$REGISTRY"
printf 'Architecture: host default (the architecture used by the local PRoot-Distro build)\n'
printf 'The remote tags %s:%s and %s:latest will be overwritten.\n\n' "$IMAGE" "$VERSION" "$IMAGE"

"$PD_BIN" push "$IMAGE:$VERSION"
"$PD_BIN" push "$IMAGE:latest"

printf '\nSuccessfully pushed single-architecture images:\n'
printf '  %s:%s\n' "$IMAGE" "$VERSION"
printf '  %s:latest\n' "$IMAGE"
