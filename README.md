# sandbox

A lightweight sandbox for running "OpenCode" (https://opencode.ai) in an isolated environment.

Uses the official [OpenCode image](https://github.com/anomalyco/opencode/pkgs/container/opencode) image, which based on `alpine` and includes:
- OpenCode CLI (bun compiled `opencode` binary)
- C/C++ libs `libgcc` and `libstdc++` (Bun runtime dependencies used by OpenCode)
- `ripgrep`

Other tools such as `git`, `curl`, `bash` or `python` must be installed by the user.

Bootstrap scripts automatically detect the available runtime and delegates to the appropriate runtime scripts.

**Supported runtimes**: 
- podman 
- proot-distro (`pd`)

## Install

Pulls the latest OpenCode image and prepares it for use.

```sh
./install.sh
```

## Cleanup

Removes the cached image while preserving the container.

```sh
./cleanup.sh
```

## Stop

Stops the running container.

```sh
./stop.sh
```

## Run

Creates and starts the container if needed, or starts the existing container. Automatically creates the workspace directory if missing.

```sh
./run.sh
```
