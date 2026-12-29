# rgbagent sandbox

A small, runtime-neutral wrapper for building, installing, running, updating, stopping, removing, and publishing the `rgbagent/sandbox` OpenCode image.

The repository keeps the runtime-specific behavior in shell scripts. The top-level scripts select a runtime and delegate to the corresponding implementation in `scripts/`.

## What the image contains

The `Containerfile` is based on `ghcr.io/anomalyco/opencode:2.6.7`. It adds `bash`, `curl`, and `git`, sets `/workspace` as the working directory, and declares port `4096`.

The image runs OpenCode as root inside its container environment. Podman and Docker are expected to run rootlessly; PRoot-Distro provides a root-like userland without granting Android or host root privileges.

The image starts OpenCode with:

```sh
opencode serve --hostname 0.0.0.0 --port 4096
```

`EXPOSE 4096` is image metadata. It does not publish a host port by itself. The runtime `run` scripts configure host access separately.

## Quick start

Run commands from the repository directory. The shell scripts are executable; no `sudo` is needed for the supported rootless Podman and Docker workflows.

```sh
# Build both the versioned image and the latest tag locally.
VERSION=0.1.0 ./build.sh

# Pull/install the latest image.
./install.sh

# Start OpenCode.
./run.sh

# Stop it.
./stop.sh

# Pull/install the selected tag again.
./update.sh
```

The build and push operations require an explicit `VERSION`. The default image reference is `ghcr.io/rgbagent/sandbox`.

To publish a build, authenticate with GHCR first, then run:

```sh
VERSION=0.1.0 ./push.sh
```

PRoot-Distro is deliberately rejected by the universal `push.sh`; see [PRoot-Distro publishing](#proot-distro-publishing) before using its runtime-specific push script.

## Runtime selection

The shared selector is `scripts/runtime.sh`. All universal scripts source it.

When `RUNTIME` is not set, runtime detection uses this priority:

1. PRoot-Distro (`proot-distro` or its `pd` alias)
2. Podman
3. Docker

The first available runtime wins. On Termux, PRoot-Distro will therefore be selected ahead of Podman or Docker if more than one is installed.

Select a runtime explicitly to avoid relying on detection order:

```sh
RUNTIME=proot ./run.sh
RUNTIME=podman VERSION=0.1.0 ./build.sh
RUNTIME=docker ./install.sh
```

Supported values are `proot`, `podman`, and `docker`. If the selected runtime executable is missing, the script exits with an error; it does not silently fall back to another runtime.

## Universal commands

| Script | Purpose |
|---|---|
| `build.sh` | Build the image locally; does not push it. |
| `install.sh` | Pull the image, or install it as a named PRoot-Distro container. |
| `update.sh` | Refresh the local image/cache; does not replace a running or installed container. |
| `run.sh` | Start the OpenCode server in the configured runtime. |
| `stop.sh` | Stop the named container or PRoot-Distro sessions. |
| `remove.sh` | Remove the local image/cache entry; does not uninstall a container. |
| `push.sh` | Push the versioned and `latest` tags with Podman or Docker. Rejects PRoot-Distro. |

The runtime-specific implementations are in `scripts/`:

- `podman-*.sh` — Podman
- `docker-*.sh` — Docker
- `pd-*.sh` — PRoot-Distro

They can be invoked directly when runtime-specific behavior is needed.

## Configuration

All configuration is provided through environment variables. There is no `VERSION` file and no separate configuration file.

| Variable | Default | Used by | Description |
|---|---|---|---|
| `RUNTIME` | automatic | Universal scripts | `proot`, `podman`, or `docker`. |
| `REGISTRY` | `ghcr.io` | All runtime scripts | Registry hostname. A trailing slash is tolerated. |
| `NAMESPACE` | `rgbagent` | All runtime scripts | Registry namespace or owner. |
| `REPOSITORY` | `sandbox` | All runtime scripts | Image repository name. |
| `VERSION` | required for build/push | Build and push scripts | Version tag, e.g. `0.1.0` or `0.1.0-rc.1`. |
| `TAG` | `latest` | Install, update, remove | Image tag to pull, refresh, or remove. |
| `PLATFORMS` | `linux/amd64,linux/arm64` | Podman and Docker build | Comma-separated target platforms. |
| `COMPRESSION_LEVEL` | `9` | Podman build/push; Docker build | Gzip compression level, from 1 to 9. |
| `CONTAINER_NAME` | `rgbagent-sandbox` | Run/stop; PRoot install/update | Container or PRoot-Distro installation name. |
| `HOST_PORT` | `4096` | Run scripts | Host port for OpenCode. Must be between 1 and 65535. |
| `AGENT_DIR` | Parent directory of this repository | Run scripts | Base directory used to derive the default workspace location. |
| `WORKSPACE_DIR` | `$AGENT_DIR/workspace` | Run scripts | Host directory mounted at `/workspace`. |
| `PD_DOCKER_AUTH` | unset | PRoot install/push | PRoot-Distro registry credentials in `username:token` form. |
| `FORCE_PUSH` | unset | `pd-push.sh` | Must be `1` to allow a PRoot-Distro push. |

Example overrides:

```sh
# Build a specific release.
VERSION=0.2.0 ./build.sh

# Build only for the current host platform with Podman or Docker.
RUNTIME=podman PLATFORMS=linux/arm64 VERSION=0.2.0 ./build.sh

# Pull a fixed release instead of latest.
TAG=0.1.0 ./install.sh

# Use another local workspace and host port.
WORKSPACE_DIR="$HOME/agent-workspace" HOST_PORT=5000 ./run.sh
```

`PLATFORMS` is used only by the Podman and Docker build scripts. `pd-build.sh` builds for the host architecture and does not currently expose a platform override.

## Build and image tags

A build creates two local tags for the same version of the image:

- `ghcr.io/rgbagent/sandbox:$VERSION`
- `ghcr.io/rgbagent/sandbox:latest`

For example:

```sh
VERSION=0.1.0 ./build.sh
```

The build scripts do not log in, publish, or contact the registry to push anything. Building and publishing are separate operations. `push.sh` expects both local tags to exist and refuses to build or retag images for you.

### Podman

- Rootless Podman is required by the build, push, run, and stop scripts. Run the entire workflow as your regular user, without `sudo`. The install/update/remove helpers act on the currently selected Podman store and do not enforce rootless mode themselves, so using `sudo` for those commands can put the image in a different store from the one used by the run script.
- The default target is `linux/amd64,linux/arm64`; override it with `PLATFORMS` when needed.
- Multi-architecture builds use a local manifest. The temporary build reference begins with `localhost/`; this is a name in Podman's local image storage, not a local registry server and not a registry address embedded into the published image.
- The script tags the completed local manifest with the final `ghcr.io/...` image references. It does not push them.
- Cross-architecture `RUN` instructions require suitable QEMU user-mode emulation/binfmt support on the host. Native builds do not need emulation.
- Gzip compression is explicitly selected. The default `COMPRESSION_LEVEL=9` is the maximum gzip level supported by Podman.

### Docker

- The workflow targets **rootless Docker Engine**. Build, push, run, and stop verify that Docker reports the rootless security option. Rootful Docker is not supported; do not run the scripts with `sudo`. Docker Desktop is not assumed to satisfy this check and may be rejected if its daemon does not report `name=rootless`.
- The Docker install/update/remove scripts simply act on the currently selected Docker context; they do not enforce rootless mode themselves. Use the same rootless Docker context for the entire workflow so images are pulled, built, and run in the same image store.
- Build, push, and run require a local Docker context because they use the local image store and host filesystem for the workspace bind mount. Remote Docker contexts are rejected by those scripts.
- Docker Buildx is required for building. The default target is `linux/amd64,linux/arm64`.
- Multi-platform images must be loadable into the local Docker image store. The Docker containerd image store supports this. It is the default on fresh Docker Engine 29+ installations; upgraded daemons may still use the legacy image store until containerd image store is enabled. See [Docker's containerd image store documentation](https://docs.docker.com/engine/storage/containerd/).
- Cross-platform `RUN` steps need QEMU user-mode emulation. Official BuildKit releases commonly bundle QEMU emulators; if a foreign-platform build fails with an execution/format error, check the builder's emulation support. See [Docker multi-platform builds](https://docs.docker.com/build/building/multi-platform/).
- The build uses gzip compression with `COMPRESSION_LEVEL=9` and stores the result locally. It does not use Buildx's `--push` option. The Docker push script uploads the image as stored; it does not expose a separate compression setting.

### PRoot-Distro

The PRoot workflow is primarily intended for Termux on Android.

- Use a recent PRoot-Distro release that provides the `build` and `push` commands; this script set is designed around the current 5.12.x command interface. Both `proot-distro` and the `pd` alias are accepted.
- `pd-build.sh` runs the Containerfile through PRoot-Distro's own builder. It requires the `proot` executable because this Containerfile includes a `RUN` instruction.
- The build script targets the host architecture. On a typical 64-bit Android device this is `aarch64` / `linux/arm64`. PRoot-Distro itself has cross-architecture options, but this wrapper does not expose them.
- PRoot-Distro builds one architecture at a time; it does not create a multi-platform manifest list. The universal `push.sh` therefore refuses PRoot-Distro.
- The builder supports common Dockerfile/Containerfile instructions, but not BuildKit-only features such as `RUN --mount`, `RUN --network`, `RUN --security`, `COPY --link`, or `COPY --parents`. `RUN` executes under PRoot, not a fully isolated container runtime; build steps needing real PID/network/IPC namespaces, cgroups, or seccomp may fail or behave differently.
- PRoot-Distro controls its own OCI layer encoding. This wrapper does not expose a compression-format or compression-level setting for PRoot builds; it uses the builder's built-in default. Podman and Docker explicitly request gzip level 9.
- `pd-run.sh` uses `--isolated`, which is a Termux/Android option. It skips nonessential Android and Termux host-path bindings, then bind-mounts only the configured workspace. This is not kernel-level sandboxing: PRoot shares the host kernel and network namespace.
- PRoot uses a root-like userland without granting actual Android root. Processes still run under the Termux app's host privileges.

For further detail, see the [PRoot-Distro documentation](https://pypi.org/project/proot-distro/5.12.0/) and [PRoot-Distro repository](https://github.com/termux/proot-distro).

## Running OpenCode and workspace persistence

All run scripts use the same defaults:

- Container/session name: `rgbagent-sandbox`
- OpenCode port inside the runtime: `4096`
- Host port: `4096`
- Workspace mount: host `$WORKSPACE_DIR` to `/workspace`

By default, the workspace is created beside the repository, under the parent agent directory:

```text
<agent-directory>/
├── sandbox/
│   ├── Containerfile
│   ├── README.md
│   └── scripts/
└── workspace/       # Created automatically by run.sh if missing
```

The workspace is mounted read/write. It survives container removal or recreation because it lives outside the container filesystem. If the configured workspace path exists but is not a directory, the run script exits with an error. For PRoot-Distro, `WORKSPACE_DIR` must not contain a colon (`:`), because PRoot-Distro uses that character to separate the bind source and destination.

### Networking

For Podman and Docker, OpenCode listens on `0.0.0.0:4096` inside the container. The run scripts publish it on **host loopback only**:

```text
127.0.0.1:$HOST_PORT  ->  container:4096
```

Clients on the host connect to `http://127.0.0.1:4096` by default. Other LAN devices cannot connect through this published port because it is not bound to the host's LAN interfaces. `EXPOSE 4096` in the Containerfile does not publish the port.

PRoot shares the Android host network rather than creating a separate network namespace. Its run script therefore tells OpenCode to bind directly to `127.0.0.1:$HOST_PORT`; there is no Docker-style port mapping. Connect from the Android device to `http://127.0.0.1:4096`.

### Existing containers and restart behavior

- If a Podman or Docker container with the configured name is already running, the run script reports its port and mounts and does not create a duplicate.
- If that container exists but is stopped, the run script asks you to remove it before recreating it. It does not silently replace the container.
- PRoot-Distro checks for an existing detached `run` session and avoids starting a duplicate.
- No runtime is configured to automatically restart the OpenCode server after a host reboot or runtime shutdown. Run `./run.sh` again when needed.

### Stopping

`./stop.sh` uses each runtime's native stop mechanism:

- Podman: stops the named container.
- Docker: stops the named container.
- PRoot-Distro: sends `SIGTERM` to every active session belonging to the named PRoot-Distro container, including its guest process tree. This can stop more than the detached OpenCode session if you also have other sessions open in that same PRoot-Distro container.

PRoot-Distro detached sessions discard their normal output. Use `proot-distro ps` (or `pd ps`) to inspect sessions. Use `./stop.sh` to terminate them.

### SELinux mount labeling

The Podman and Docker run scripts use the `:Z` bind-mount suffix. On SELinux-enabled hosts, this applies a private SELinux label to the workspace for this container. It does not change ordinary Unix ownership or mode bits (`chown`/`chmod`). The scripts use the private form because the workspace is intended for one sandbox container; do not share that same directory concurrently with other containers using `:Z`. On hosts without SELinux, the label option has no practical effect.

### OpenCode data outside the workspace

The scripts explicitly persist only `/workspace`. OpenCode also stores its application data/session database under `/root/.local/share/opencode` and its configuration under `/root/.config/opencode` in the container filesystem. Stopping a Podman or Docker container preserves those files, but removing and recreating that container does not. A PRoot-Distro installation keeps its root filesystem across ordinary stops, but reset/removal deletes it. If you need OpenCode sessions and global configuration to survive container recreation, back them up or add persistent mounts for those directories; the current run scripts do not mount them.

The server has no password configured by these scripts. It is bound to host loopback only, so it is not published to the LAN. Local processes on the host/device can still connect. Do not change the binding to a public interface without adding authentication and appropriate network controls.

## Update and removal semantics

The word *update* means refreshing the local image, not replacing the running container or installed PRoot-Distro filesystem.

### Podman and Docker

`update.sh` pulls the selected `TAG` (default `latest`). Existing containers continue using the image from which they were created. They are not updated in place.

To recreate a stopped container with the newly pulled image, remove the old container using the runtime's native command (for example, `podman rm rgbagent-sandbox` or `docker rm rgbagent-sandbox`), then run `./run.sh` again. Stop it first if it is still running.

`remove.sh` removes the local image tag. It does not remove a container. The runtime may refuse to remove an image that is still referenced by a container.

### PRoot-Distro

PRoot-Distro stores installed container filesystems independently from its cached OCI image. Refreshing or deleting the cached image does not change an already-installed container.

`pd-update.sh` refreshes the cache without destroying the installed container:

1. Confirms the named PRoot-Distro container exists.
2. Removes the selected cached image reference.
3. Installs the refreshed image under a temporary container name.
4. Removes the temporary container, leaving the refreshed image in the cache.
5. Leaves the original installed container filesystem untouched.

The original container still runs its existing filesystem after this operation. The refreshed image is used by future installs; it is not applied to the existing container.

`pd-remove.sh` removes only the cached image. It does **not** uninstall the named PRoot-Distro container.

To replace an installed PRoot-Distro filesystem with the image recorded for that container, PRoot-Distro provides `proot-distro reset <name>`. Reset deletes the existing root filesystem and reinstalls it; **all data stored inside that container is lost**. The external `/workspace` bind mount survives, but packages, configuration, home-directory files, and other data inside the PRoot-Distro filesystem do not. The project update script deliberately does not run reset.

To uninstall a PRoot-Distro container itself, use `proot-distro remove <name>` (without `--image`). This is destructive to that container's filesystem. The project's `remove.sh` does not do this.

## Publishing to GHCR

The default destination is:

```text
ghcr.io/rgbagent/sandbox
```

Each push publishes both:

- `ghcr.io/rgbagent/sandbox:$VERSION`
- `ghcr.io/rgbagent/sandbox:latest`

Build both tags locally first with the same `VERSION`. Push scripts verify that the expected local images/manifests exist. They do not rebuild or retag them.

### GitHub authentication

For GHCR, GitHub requires a **Personal Access Token (classic)** for command-line authentication. Use the GitHub username associated with the token. If the organization requires SSO, authorize the token for that organization.

- `read:packages` is needed to pull private packages.
- `write:packages` is needed to publish packages.
- Public packages can be pulled anonymously once their visibility is public. A newly published GHCR package is private by default, so change its visibility in the package settings if anonymous pulls are intended.

Authenticate Podman or Docker before pushing:

```sh
# Podman
printf '%s' "$CR_PAT" | podman login ghcr.io --username "$GITHUB_USER" --password-stdin

# Docker
printf '%s' "$CR_PAT" | docker login ghcr.io --username "$GITHUB_USER" --password-stdin
```

Do not put the token directly into a command argument or commit it to the repository. Store it in a secret manager or read it interactively into an environment variable. GitHub's [Container registry documentation](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry) describes token scopes and authentication.

PRoot-Distro does not use Docker's or Podman's login store. It reads credentials from `PD_DOCKER_AUTH` in the form `username:token`. For a private GHCR pull, use a token with `read:packages`; for a push, use `write:packages`:

```bash
read -r -p 'GitHub username: ' GITHUB_USER
read -r -s -p 'GitHub PAT: ' GH_TOKEN
printf '\n'

# Private PRoot-Distro install:
PD_DOCKER_AUTH="$GITHUB_USER:$GH_TOKEN" RUNTIME=proot ./install.sh

# PRoot-Distro push is intentionally separate and requires FORCE_PUSH=1:
PD_DOCKER_AUTH="$GITHUB_USER:$GH_TOKEN" \
FORCE_PUSH=1 VERSION=0.1.0 \
./scripts/pd-push.sh

unset GH_TOKEN
```

The `pd-push.sh` script does not print the credential value. Avoid enabling shell tracing (`set -x`) while credentials are in the environment.

### Package-to-repository association

A command-line push does not automatically link the GHCR package to this GitHub repository, even when the namespace and repository names match. GitHub recommends setting the `org.opencontainers.image.source` image label or linking the package to the repository through GitHub package settings. The current `Containerfile` does not yet set that label.

### Podman and Docker push behavior

- Podman pushes both architecture variants of each manifest using `podman manifest push --all`.
- Docker uses `docker push` without a `--platform` restriction, so the complete multi-platform index is pushed from a compatible local image store.
- Both workflows require the local build to have produced the two expected tags.

### PRoot-Distro publishing is intentionally guarded

PRoot-Distro builds and pushes a single architecture at a time; it does not publish a multi-platform manifest list. Publishing its ARM64 build to the ordinary `latest` or version tag can replace the existing multi-architecture manifest in GHCR.

For this reason:

- The universal `./push.sh` exits with an error when PRoot-Distro is selected.
- To deliberately publish from PRoot-Distro, invoke `scripts/pd-push.sh` directly and set `FORCE_PUSH=1`.
- `pd-push.sh` pushes both `$VERSION` and `latest`; both remote tags can become single-architecture tags. It does not create `-arm64` tags automatically.

Example (only when you deliberately intend to overwrite the shared tags):

```sh
FORCE_PUSH=1 VERSION=0.1.0 PD_DOCKER_AUTH="$GITHUB_USER:$GH_TOKEN" \
./scripts/pd-push.sh
```

Do not use this as a normal release path when the registry tags are meant to remain multi-architecture.

## Runtime-specific notes at a glance

| Concern | Podman | Docker | PRoot-Distro |
|---|---|---|---|
| Expected mode | Rootless | Rootless Docker Engine | Termux/PRoot, no host root |
| Default build platforms | `linux/amd64,linux/arm64` | `linux/amd64,linux/arm64` | Host architecture only in this wrapper |
| Multi-platform manifest | Yes | Yes, with compatible Buildx/local image store | No |
| Build compression | Gzip, level 9 | Gzip, level 9 | PRoot-Distro-managed; no wrapper setting |
| Run networking | Host port bound to `127.0.0.1` | Host port bound to `127.0.0.1` | Shared host network; server bound to `127.0.0.1` |
| Workspace mount | Read/write bind mount; `:Z` SELinux relabel | Read/write bind mount; `:Z` SELinux relabel | Read/write PRoot bind mount |
| Stop | Native container stop | Native container stop | `proot-distro kill` all sessions for the named container |
| Update | Pull image only | Pull image only | Refresh image cache using a temporary container |
| Push | Multi-platform manifest push | Push multi-platform image/index | Single architecture; requires `FORCE_PUSH=1` via `pd-push.sh` |

## Script inventory

Top-level scripts are runtime-neutral:

- `build.sh`
- `install.sh`
- `update.sh`
- `remove.sh`
- `run.sh`
- `stop.sh`
- `push.sh`

Runtime-specific scripts live under `scripts/`:

- `podman-build.sh`, `podman-install.sh`, `podman-update.sh`, `podman-remove.sh`, `podman-run.sh`, `podman-stop.sh`, `podman-push.sh`
- `docker-build.sh`, `docker-install.sh`, `docker-update.sh`, `docker-remove.sh`, `docker-run.sh`, `docker-stop.sh`, `docker-push.sh`
- `pd-build.sh`, `pd-install.sh`, `pd-update.sh`, `pd-remove.sh`, `pd-run.sh`, `pd-stop.sh`, `pd-push.sh`
- `runtime.sh` — shared runtime detection
- `install-tools.sh` — installs the additional tools in the image

## Useful upstream documentation

- [OpenCode](https://opencode.ai/)
- [Podman build](https://docs.podman.io/en/latest/markdown/podman-build.1.html)
- [Podman manifest push](https://docs.podman.io/en/latest/markdown/podman-manifest-push.1.html)
- [Docker multi-platform builds](https://docs.docker.com/build/building/multi-platform/)
- [Docker containerd image store](https://docs.docker.com/engine/storage/containerd/)
- [Docker Buildx image exporter](https://docs.docker.com/build/exporters/image-registry/)
- [PRoot-Distro 5.12.0 documentation](https://pypi.org/project/proot-distro/5.12.0/)
- [GitHub Container Registry](https://docs.github.com/en/packages/working-with-a-github-packages-registry/working-with-the-container-registry)
