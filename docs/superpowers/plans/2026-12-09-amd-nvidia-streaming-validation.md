# AMD and NVIDIA streaming validation implementation plan

> Execute these tasks with Superpowers executing-plans. Record the image digest and the evidence for each hardware run.

**Goal**

Verify that one candidate image streams and recovers correctly on real AMD and NVIDIA hardware.

**Approach**

Run the same candidate on one AMD host and one NVIDIA host using Moonlight. Repeat the reconnect checks on at least one host with macvlan networking. Keep the repeatable procedure in the development guide.

**Files**

Use `docker-compose.yml` for host networking and the network setup in `docs/install/unraid.md` for macvlan. Update `docs/development.md` with the release checklist. Use `docs/usage.md` for mode switching and `docs/troubleshooting.md` for diagnostics.

## 1. Prepare the candidate and the hosts

- [ ] Use a dated image or an owner branch test tag. Resolve it with `docker buildx imagetools inspect` and record its digest before testing. Use the same digest for every run.
- [ ] Record the GPU model, kernel and host driver version, test network mode, and Moonlight version. Use test storage and a test Steam account. Validate the Linux Compose configuration with `docker compose config --quiet` and set `IMAGE_TAG` to the candidate tag. Compare the actual image's repository digests with the selected digest after pulling.
- [ ] Confirm the host renderer and hardware encoder in the startup log. Expect VA-API on AMD and NVENC on NVIDIA. Check the Sunshine log during a live stream to verify its encoder selection. Use the default hardware settings with software fallback disabled.

## 2. Exercise streaming and recovery

Execute each check on AMD and NVIDIA.

- [ ] Pair in Moonlight and launch Steam Big Picture. Stream for five minutes with visible motion and audible sound. Use the Moonlight stats overlay to record resolution, frame rate, and observed interruptions. Record encoder evidence from the server logs.
- [ ] Use a controller to navigate Steam and launch a game. Disconnect and reconnect the controller and confirm it still works. Disconnect and reconnect Moonlight and confirm the running session resumes.
- [ ] Switch to Desktop Mode while connected, confirm video and audio return, then use Return to Gaming Mode and confirm both recover. A Steam restart on a mode change is expected. A persistent black screen or an inability to reconnect fails the check.
- [ ] Connect once at a different resolution. Verify the Gaming Mode restart occurs once and reconnecting at that resolution works without another restart.
- [ ] Repeat pairing or reconnect, audio, and controller input with a macvlan deployment on one host. Keep the `/run/udev` mount and test direct IP pairing if discovery across the network segment is unavailable.

## 3. Record the release evidence

- [ ] Capture relevant excerpts from `docker logs steamos`, `/home/deck/.local/state/steamos-session.log`, and the Sunshine log path in `docs/troubleshooting.md`. Remove pairing PINs, credentials, and host identifiers from shared evidence.
- [ ] Add the procedure and an evidence template in `docs/development.md` with rows for AMD host, NVIDIA host, and macvlan. Record results as pass, fail, or blocked for each check, with the image digest and any issue links.
- [ ] Rerun failed checks on the same hardware after fixes. Record missing hardware or fixtures as blocked before any promotion decision.

## Completion

The recorded candidate digest passes video, audio, hardware encoding, input reconnect, and both mode changes on AMD and NVIDIA, with at least one passing macvlan run.
