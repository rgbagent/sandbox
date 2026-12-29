# sandbox

A set of scripts to install and run agent sandbox with [OpenCode](https://opencode.ai) (server mode) in an isolated container environment.

Uses the official [OpenCode image](https://github.com/anomalyco/opencode/pkgs/container/opencode), which based on `alpine` and includes:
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

Creates (if missing) and starts the container in detached mode.

Automatically creates the `workspace` directory (if missing).
Mounts host `workspace` directory to container `/workspace` directory.
Starts OpenCode in server mode on `127.0.0.1`/`localhost` port `4096`.

```sh
./run.sh
```

## Enter

Opens an interactive shell inside the container. 
Starts the container first if it isn't already running.

```sh
./enter.sh
```
