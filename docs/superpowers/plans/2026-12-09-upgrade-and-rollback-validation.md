# Upgrade and rollback validation implementation plan

> Execute these tasks with Superpowers executing-plans. Rehearse on test storage before applying the procedure to an existing installation.

**Goal**

Prove that users can update an image and return to a known-good image while preserving persistent state.

**Approach**

Start from an exact dated release and use a second dated release as the candidate. Recreate the container around the same storage on each transition. Verify state in the application and document the platform-specific image selection.

**Files**

Modify `docs/usage.md`, `docs/storage.md`, `docs/install/linux.md`, `docs/install/truenas.md`, and `docs/install/unraid.md`. Verify against `docker-compose.yml`, `deploy/linux/compose.yaml`, `deploy/truenas/compose.yaml`, `deploy/unraid/compose.yaml`, and `deploy/unraid/steamos-headless.xml`.

## 1. Set up a baseline and record state

- [ ] Choose two exact dated release tags listed by `gh release list --repo dlommm/steamos-headless`. Use the last known-good release as the baseline and a newer release that has passed the image smoke check as the candidate. Record the digest for each with `docker buildx imagetools inspect`.
- [ ] Start the baseline with isolated test mounts. Sign in to Steam, pair one Moonlight device, install or discover a small game in an optional external `/games` library, and confirm it launches. Record the image version from `docker exec steamos cat /etc/steamos-headless-release` and the active mounts from `docker inspect steamos --format '{{range .Mounts}}{{println .Source .Destination}}{{end}}'`.
- [ ] Stop the test container long enough to snapshot or copy the test data. Include `/home/deck` and the external library if the rehearsal changes it. Restart the baseline before the update.

## 2. Upgrade and roll back on each deployment

- [ ] On Compose, export `IMAGE_TAG` with the selected dated tag in the same shell, then run `docker compose config --images`, `docker compose pull steamos`, and `docker compose up -d --no-build steamos`. For a static deployment template, change the service's `image:` tag in the active configuration instead.
- [ ] On TrueNAS, set the dated tag in the custom app's Compose configuration and redeploy. On Unraid, set the dated tag in the container's Repository field or the active Compose template and apply. Verify the same host paths remain mapped on each platform.
- [ ] After upgrading, confirm the candidate build ID, Steam sign-in, the existing game library and a successful game launch, and reconnection from the paired device without a new PIN. Repeat with the baseline tag to verify rollback. Compare the image digests and mount destinations at every transition.
- [ ] If the baseline can boot but newer application state is incompatible, document the failure and test restoring the pre-upgrade snapshot on disposable mounts. Keep direct image rollback and recovery from backup as distinct procedures.

## 3. Publish the procedure with evidence

- [ ] Add the exact tag commands and mount checks to the usage and storage docs. Add the tested image selection steps to Linux, TrueNAS, and Unraid install guides. Explain where install layout, named volumes, and bind mounts affect the procedure.
- [ ] Record baseline and candidate digests, platform versions, and pass or failure for each state check after upgrade and rollback. Have a second reader follow the written procedure on a fresh test deployment.
- [ ] Verify that the instructions retain the same volume and bind mount definitions throughout the rollback. Document any platform checks still blocked by hardware access.

## Completion

The recorded tests cover Docker Compose, TrueNAS, and Unraid. A prior release can be restored by tag and the same Steam login, game library, and Moonlight pairing work after the upgrade and rollback. Any state-format incompatibility has a tested recovery path.
