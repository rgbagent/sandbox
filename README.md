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

## TLDR

```sh
git clone https://github.com/rgbagent/sandbox.git && TAG=2.7.0 ./sandbox/install.sh && TAG=2.7.0 OPENCODE_PASSWORD='password' ./sandbox/run.sh
```

## Install

Pulls the latest OpenCode image and prepares it for use.

```sh
TAG=2.7.0 ./install.sh
```

**Note:** The `latest` image tag still points to OpenCode V1, while current package managers install OpenCode V2. 

Supply version tag with the latest V2 version (currently: `2.7.0`) to install the **REAL** latest version.

## Cleanup

Removes the cached image while preserving the container.

```sh
TAG=2.7.0 ./cleanup.sh
```

## Stop

Stops the running container.

```sh
./stop.sh
```

## Run

Creates the container (if missing) and starts it in the detached mode.

Automatically creates the host `workspace` directory (from where it's executed if it's missing).

Mounts host `workspace` directory to the container `/workspace` directory.

Starts OpenCode in server mode which can be accessed at: `127.0.0.1:4096`.

```sh
TAG=2.7.0 OPENCODE_PASSWORD='password' ./run.sh
```

Supply `OPENCODE_PASSWORD` for custom password.

Runtimes:
- `podman` - supply password once (persists across the runs) or **OpenCode** generate default one and to update it simply supply it again.
- `pd` - requires password on each run (not persisted) if omitted uses **OpenCode** default password.

## Enter

Opens an interactive shell inside the container. 
Starts the container first if it isn't already running.

```sh
./enter.sh
```
