# Development

## Building the image

```bash
git clone https://github.com/dlommm/steamos-headless.git
cd steamos-headless
cp .env.example .env
docker compose build            # STEAMOS_VERSION / SUNSHINE_VERSION from .env
docker compose up -d
```

Or with plain Docker:

```bash
docker build -t steamos-headless \
  --build-arg STEAMOS_VERSION=latest \
  --build-arg SUNSHINE_VERSION=latest .
```

| Build argument | Default | |
|---|---|---|
| `STEAMOS_VERSION` | `latest` | SteamOS release whose repositories are used, e.g. `3.8`. `latest` is the highest numbered one, which can be a preview |
| `SUNSHINE_VERSION` | `latest` | Sunshine release, without the `v`, e.g. `2026.914.233613` |
| `IMAGE_VERSION` | `dev` | Version string written into the image (CI sets it to the release tag) |

Docker caches build steps, so a rebuild reuses old package downloads. Use
`docker compose build --pull --no-cache` to pick up new SteamOS and Sunshine releases. A full
build downloads several GB and takes a while.

## Repository layout

| Path | What it is |
|---|---|
| [`Dockerfile`](../Dockerfile) | Installs SteamOS from Valve's repositories, patches gamescope when needed, and adds Sunshine and `rootfs/` |
| [`rootfs/`](../rootfs) | Files copied into the image as-is |
| [`rootfs/usr/local/bin/entrypoint`](../rootfs/usr/local/bin/entrypoint) | Container start-up: GPU, services, display, session, Sunshine |
| `rootfs/usr/local/bin/steamos-session*` | The session manager and the scripts Sunshine and SteamOS use to control it |
| `rootfs/usr/local/bin/` (others) | Container stand-ins for SteamOS services: `systemctl`, `steamosctl`, `atomupd-manager`, `login1-shim`, `reboot`... |
| [`rootfs/usr/bin/holo-polkit-helpers/`](../rootfs/usr/bin/holo-polkit-helpers) | Overrides for SteamOS helpers that would act on the host's disks or hardware |
| [`rootfs/etc/steamos-headless/`](../rootfs/etc/steamos-headless) | Default Sunshine apps, sway and Avahi configuration |
| [`deploy/`](../deploy) | Ready-to-use templates per platform |
| [`docs/`](.) | Documentation |
| [`host/`](../host) | Files for the host (the udev rule) |
| [`.github/workflows/build.yml`](../.github/workflows/build.yml) | Build, push to Docker Hub, and create the GitHub release |
| [`.github/workflows/validate.yml`](../.github/workflows/validate.yml) | Build and smoke-test PR and preview images |

[How it works](how-it-works.md) explains how these fit together.

## Guidelines

- **Mirror SteamOS.** Use Valve's own packages and scripts wherever they exist. Before writing
  a `steamos-*`, `holo-*` or `jupiter-*` stand-in, check which Valve package ships the real
  one (`pacman -F <file>` in the image) and install that instead.
- **Only stand in for OS services.** Where Valve's scripts expect systemd, logind, polkit, SDDM
  or the A/B updater, provide the same interface in container terms. Override a Valve script
  only where running it would act on the host (formatting, trimming, factory reset, hardware
  writes).
- **Keep user data in `/home/deck`.** Anything that must survive an image update goes there.
  The container's own state lives in `~/.config/steamos-headless`.
- **Think beyond host networking and one GPU.** Test with a container that has its own network
  namespace (macvlan) and on hosts with more than one GPU where possible.
- Scripts are Bash with `set -uo pipefail` (or `-euo`). Check them with `bash -n` and
  [ShellCheck](https://www.shellcheck.net).

## Debugging a running container

```bash
docker exec -it steamos bash                          # root shell
docker exec -it -u deck steamos bash                  # as the deck user
docker exec steamos tail -f /home/deck/.local/state/steamos-session.log
```

With `SSH_AUTHORIZED_KEYS` set, `ssh -p 2222 deck@<server>` works too. The
[troubleshooting guide](troubleshooting.md) lists every log file.

## CI and releases

[Publish Image](../.github/workflows/build.yml) runs when the Dockerfile, root filesystem,
build scripts, or publishing workflow changes. It also runs every Monday and supports manual
runs. Builds fetch current packages for the selected SteamOS series and the latest Sunshine.

| Branch | Pushes to Docker Hub | GitHub Release |
|---|---|---|
| `main` | `latest`, `<date>.<run>` and `steamos-<x.y>` | Yes, listing the component versions |
| any other | `branch-<name>` only | No |

Default-branch releases and PR validation use the `STEAMOS_RELEASE_SERIES` Actions variable,
with SteamOS `3.9` as the fallback. Owner branch builds use the highest numbered series in
Valve's mirror. Test the image on a real server using its `branch-<name>` tag or digest.

[Validate Image](../.github/workflows/validate.yml) runs on PRs with a read-only GitHub token.
Its Sunday schedule and manual preview mode build the highest numbered SteamOS series.
The build checks installed packages and image metadata with
`bash scripts/smoke-image.sh <image> <series-or-latest>` without logging into Docker Hub.
Run the hardware checklist below before advancing `STEAMOS_RELEASE_SERIES`.

Publishing uses `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` after the smoke check.
The GitHub release job verifies the published digest before attaching the component versions.
A rerun that rebuilds the image appends its attempt number to the dated tag.

The build keeps packaged gamescope when its verified upstream release already includes the
stream-resume fix. For other versions, it tries applying the fix to the upstream tag and keeps
the packaged binary if that build fails.

## Hardware streaming release checklist

Use the same candidate on an AMD host and an NVIDIA host, with test storage and a test
Steam account. Choose a dated release or an owner-branch test tag. Resolve and record its
digest before the first run. In a test checkout of the repository, set `IMAGE_TAG` to that
tag and check that Compose resolves to the expected repository and tag. Use the configured
repository in the command below if it differs from the default.

```bash
export IMAGE_TAG=YYYY.MM.DD.RUN
docker buildx imagetools inspect "dendlomm/steamos-headless:$IMAGE_TAG"
docker compose config --quiet
docker compose config --images
docker compose pull steamos
docker compose up -d --no-build steamos
docker image inspect "$(docker inspect --format '{{.Image}}' steamos)" --format '{{json .RepoDigests}}'
```

Match the running image's repository digest to the selected digest on every host. Record
the GPU model, host kernel and driver versions, network mode, and Moonlight version.
Use default renderer and encoder settings, with `ALLOW_NO_GPU` and `RENDERER_FALLBACK`
at their default of `0`. Check the startup log for the render node, renderer, and expected
encoder (`vaapi` for AMD, `nvenc` for NVIDIA). Confirm the encoder in the Sunshine log
during the live stream.

### AMD and NVIDIA runs

- Pair in Moonlight and launch **Steam Big Picture**. Stream for five minutes with moving
  video and audible audio. Record the resolution, frame rate, and any interruptions from
  the [Moonlight statistics overlay](usage.md#controllers-keyboard-and-mouse).
- Navigate Steam and launch a game with a controller. Disconnect and reconnect the
  controller and verify it still works. Disconnect and reconnect Moonlight and confirm the
  running game resumes.
- While connected, [switch to Desktop Mode and return to Gaming Mode](usage.md#gaming-mode-and-desktop-mode).
  Verify video, audio, and controller input after each switch. Steam restarts during each
  switch. Mark a persistent black screen or failed reconnect as a failure.
- Connect at a different resolution in Gaming Mode and confirm Steam restarts once.
  Reconnect at the same resolution and confirm the stream resumes without another restart.

### Macvlan run

Repeat pairing or reconnect, live video and audio, and controller input on at least one
host with a macvlan network. For Unraid, follow
[Custom: br0](install/unraid.md#network-type) and confirm the network uses macvlan before
recording the run. Keep the `/run/udev` mount for controller hotplug. If discovery fails,
add the container's LAN IP in Moonlight and record both discovery and direct IP results.

### Release evidence

Save relevant excerpts from `docker logs steamos`, `/home/deck/.local/state/steamos-session.log`,
and `/run/steamos/sunshine.log`. Use the actual container name and redact pairing PINs,
credentials, and host identifiers before sharing. See [log locations](troubleshooting.md#start-with-the-log).

Record each check as **pass**, **fail**, or **blocked**, with individual results and issue
links in the last column. Record missing hardware or fixtures as blocked before promotion,
and repeat failed checks on the same hardware after fixes.

| Run | Tag and digest | GPU, kernel, driver, network, Moonlight | Resolution and frame rate | Results, log excerpts, issues |
|---|---|---|---|---|
| AMD | | | | |
| NVIDIA | | | | |
| Macvlan | | | | |

Before promotion, confirm that both GPU runs passed video, audio, hardware encoding,
input and reconnect, and recovery in both modes, and that the macvlan run passed.
