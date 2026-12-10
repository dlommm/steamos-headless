# Usage

## Connecting with Moonlight

[Moonlight](https://moonlight-stream.org) runs on Windows, macOS, Linux, Android, iOS,
Apple TV, Android TV, Chromebooks, the Steam Deck and more.

1. **Create the Sunshine login.** Open `https://<server-ip>:47990` (Sunshine's web UI). The
   certificate is self-signed, so accept the browser's warning. If `SUNSHINE_PASS` is set,
   the login is already there.
2. **Pair.** In Moonlight, the server shows up by itself on the same network (by default as
   **SteamOS-Headless**). If it doesn't, use **Add host** with the server's IP. Select it and
   Moonlight shows a 4-digit PIN. Enter it in the web UI under **PIN**.
3. **Launch an app:**

| Moonlight app | Opens |
|---|---|
| **Steam Big Picture** | Gaming Mode: Steam's Deck interface, the same as a Steam Deck's |
| **Desktop** | Desktop Mode: SteamOS's KDE Plasma desktop with the Steam desktop client |

The first time, Steam runs its setup: pick a language, a time zone and sign in. Steam may
update itself and restart once. That's normal.

## A console that's always on

SteamOS keeps running when nobody is connected, like a console left on. Gaming Mode starts as
soon as the container starts, so Steam can update itself and download games before anyone
connects.

- **Disconnecting** Moonlight leaves everything running. A game keeps running too, and you
  continue where you left off next time, from the same or another device.
- **Quit app** in Moonlight ends the stream, not SteamOS. Close a game from Steam instead.
- Downloads, updates and cloud saves keep going while nobody is connected.

## Resolution and refresh rate

The display takes the resolution and frame rate of the Moonlight client that connects. Set
them in Moonlight's settings. A phone, a 4K TV and a 1440p/144 Hz monitor each get exactly
their own size.

- When a client with a different resolution connects to Gaming Mode, Steam restarts once so
  gamescope runs at the new size. That takes a few seconds.
- Reconnecting from the same device doesn't restart anything.
- The container remembers the last client's resolution and starts at it next time, so the
  first connection after a restart or an update doesn't restart Steam either.
- Desktop Mode is resized in place, without restarting.

## Gaming Mode and Desktop Mode

The container runs one session at a time, like a Deck.

| To | Do |
|---|---|
| Go to the desktop | Steam button → **Power** → **Switch to Desktop**, or launch **Desktop** in Moonlight |
| Go back to Gaming Mode | Double-click **Return to Gaming Mode** on the desktop, or launch **Steam Big Picture** in Moonlight |

Switching modes restarts Steam, because Gaming Mode and Desktop Mode each run their own
Steam. The same happens on a Deck.

If Steam quits, crashes or restarts itself (after an update, for example), the session comes
back by itself.

## The power menu

| Steam's power menu | In the container |
|---|---|
| **Restart** | Restarts the SteamOS session (Steam and gamescope). The container keeps running |
| **Shut Down** | Stops the session until the next Moonlight connection. The container keeps running, and launching an app in Moonlight starts SteamOS again |
| **Sleep** | Steam goes through sleep and wakes right away. Nothing is paused; the server stays on |

To really stop it, stop the container (`docker compose stop`, or from your NAS's UI).

## Controllers, keyboard and mouse

Sunshine creates virtual devices for everything Moonlight sends: gamepads (up to 16,
including motion and touchpad on DualShock/DualSense), keyboard, mouse and touch. Steam
treats them like controllers plugged into a Deck, so Steam Input, per-game layouts and the
Steam button (the guide/home button) work.

Useful Moonlight shortcuts on a PC client:

| Keys | Does |
|---|---|
| `Ctrl+Alt+Shift+Q` | Disconnect |
| `Ctrl+Alt+Shift+Z` | Release the mouse and keyboard |
| `Ctrl+Alt+Shift+S` | Show stream statistics |
| `Ctrl+Alt+Shift+X` | Toggle full screen |

On a gamepad, hold `Start+Select+L1+R1` to disconnect (the Moonlight default).

## Audio

Sound is streamed to the client. Microphones aren't forwarded by Moonlight.

## Games and storage

Steam installs games in `/home/deck` unless you mount a games drive at `/games`, which is
added to Steam automatically. See [storage](storage.md) for putting games on an HDD, several
drives and reusing a library you already have.

## Updating and rolling back

- **Steam client** updates happen inside SteamOS, as on a Deck.
- **SteamOS, drivers and Sunshine** come with the image. Change the image tag to update or
  roll back, and reuse the existing Steam home and game library mounts.

Before updating, record your known-good release and mounts using the commands below. Pick a
newer dated tag from [GitHub Releases](https://github.com/dlommm/steamos-headless/releases)
and [back up your data](storage.md#backup-and-recovery). Dated tags have the form
`YYYY.MM.DD.RUN`. The `latest` and `steamos-<x.y>` tags move as builds are published.

For the repository's `docker-compose.yml`, run these commands in the same Compose project
directory you normally use. Replace `YYYY.MM.DD.RUN` with the selected dated tag. Set
`IMAGE_TAG` in the project's `.env` too so later Compose commands use the selected tag.

```bash
export IMAGE_TAG=YYYY.MM.DD.RUN
docker compose config --images
docker compose pull steamos
docker compose up -d --no-build steamos
```

For a deployment template with a literal `image:` entry, change the tag in the active
configuration. See [Linux](install/linux.md#updating-and-rolling-back),
[TrueNAS](install/truenas.md#updating-and-rolling-back), or
[Unraid](install/unraid.md#updating-and-rolling-back) for the platform steps.

Run these checks before the update and after each image change. Set `container` to the
actual container name. The Unraid XML template defaults to `steamos-headless`.

```bash
container=steamos
docker exec "$container" cat /etc/steamos-headless-release
docker image inspect "$(docker inspect --format '{{.Image}}' "$container")" --format '{{json .RepoDigests}}'
docker inspect "$container" --format '{{range .Mounts}}{{println .Source .Destination}}{{end}}'
```

Before changing tags, record the registry digests of both dated releases. Compare each
running image's repository digest with the one you recorded for that tag. Use the repository
shown by `docker compose config --images` or by your NAS configuration.

```bash
docker buildx imagetools inspect dendlomm/steamos-headless:YYYY.MM.DD.RUN
```

Check the build ID and mount mappings, confirm Steam is still signed in, launch an installed
game from the existing library, and reconnect from an already paired Moonlight client. The
client should reconnect without a new PIN.

To roll back, repeat the same image selection and deployment steps with the known-good dated
tag and repeat the checks. If the older image cannot use the current Steam or Sunshine state,
follow [backup recovery](storage.md#backup-and-recovery).

Steam's **Settings → System → Check for updates** always says SteamOS is up to date, because
the OS is the image. The OS version and build shown there are the image's.

## Playing away from home

Sunshine's ports shouldn't be open to the internet. Use a VPN such as
[Tailscale](https://tailscale.com) or WireGuard between the client and your network, then add
the server in Moonlight by its VPN address.
