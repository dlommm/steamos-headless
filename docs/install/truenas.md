# Install on TrueNAS SCALE

Requires TrueNAS SCALE **24.10 (Electric Eel) or newer**, where apps run on Docker.

## 1. GPU

**NVIDIA:** Apps → Configuration → Settings → check **Install NVIDIA Drivers** → Save.
Then turn on DRM modesetting (System → Shell):

```bash
midclt call system.advanced.update '{"kernel_extra_options": "nvidia-drm.modeset=1"}'
```

Reboot, then check `cat /sys/module/nvidia_drm/parameters/modeset` prints `Y`.

Don't set `NVIDIA_VISIBLE_DEVICES` or add GPU resources for this app in the YAML. The
container gets the GPU through privileged mode and installs the matching driver itself.

**AMD:** nothing to install. TrueNAS includes the `amdgpu` driver.

Don't assign the GPU to a VM (or to another app that isolates it); the container needs it on
the host.

## 2. Input permissions

Only needed if the container log says `deck cannot write /dev/uinput`. A privileged
container (the default templates) sets this up itself.

TrueNAS resets `/etc` on updates, so add the udev rule as a startup script:
System → Advanced Settings → Init/Shutdown Scripts → Add

- Type: **Command**
- When: **Post Init**
- Command:

```bash
printf '%s\n' 'KERNEL=="uinput", SUBSYSTEM=="misc", MODE="0660", GROUP="input", OPTIONS+="static_node=uinput"' 'KERNEL=="uhid", SUBSYSTEM=="misc", MODE="0660", GROUP="input"' > /etc/udev/rules.d/60-steamos-headless.rules && udevadm control --reload && udevadm trigger
```

Run the same command once in System → Shell (or reboot).

## 3. Datasets

Datasets → Add Dataset under your pool (ideally an SSD pool for game load times):

- `apps/steamos/home`: Steam client, login, settings and Sunshine pairings (and games, unless you add a games dataset)
- `apps/steamos/nvidia-cache`: NVIDIA driver cache
- Optional, on an HDD pool: a `games` dataset for the game library. Uncomment the `/games` line
  in the YAML. See [storage](../storage.md).

## 4. Install the app

Apps → Discover Apps → **⋮** (top right) → **Install via YAML**. Name it `steamos`, paste
[`deploy/truenas/compose.yaml`](../../deploy/truenas/compose.yaml), and replace `tank` with
your pool name. Save.

Open `https://<truenas-ip>:47990`, create the Sunshine login, then pair Moonlight.

## Updating and rolling back

In **Apps**, select **steamos**, open **Edit**, and change the tag on the `image:` line in
the custom app YAML to a dated tag from
[GitHub Releases](https://github.com/dlommm/steamos-headless/releases). Keep the existing
dataset paths for `/home/deck`, `/var/cache/nvidia`, and any game libraries. Save the
configuration to redeploy the app.

To roll back, edit the YAML again and save it with your known-good dated tag. Run the
[verification commands](../usage.md#updating-and-rolling-back) in the TrueNAS shell to
confirm the build and mounts, then check Steam and Moonlight.
See [TrueNAS app management](https://apps.truenas.com/managing-apps/managing-installed-apps/)
for the app editor.

## Notes

- TrueNAS's web UI uses ports 80/443, and Sunshine uses 47984-48010, so they don't clash
  on the host network.
- The container logs (Apps → steamos → Logs) show the detected GPU, CPU threads and RAM.

## Next steps

- [Usage](../usage.md): pairing Moonlight, Gaming Mode and Desktop Mode, controllers
- [Add-ons](../add-ons.md): Decky Loader, EmuDeck, Heroic and more
- [Troubleshooting](../troubleshooting.md): if something doesn't work
