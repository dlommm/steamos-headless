# Skip unnecessary gamescope rebuilds implementation plan

> Execute these tasks with Superpowers executing-plans. This follow-up can ship independently of CI recovery.

**Goal**

Skip cloning and compiling gamescope when the packaged version already has the fix for black streams during session changes.

**Approach**

Use verified upstream release containment to decide whether the existing patch is needed before installing the build toolchain. Preserve the patch path for supported older releases that need it and keep the packaged-binary fallback when that build fails.

**Files**

Modify the `gamescope-build` stage in `Dockerfile` and its build description in `docs/development.md`.

## Verify containment before changing the build

- [ ] Check the installed gamescope version in the image release metadata for each supported SteamOS series under test. For 3.10 the local build used `3.17.1-1`.
- [ ] Confirm upstream ancestry with `gh api repos/ValveSoftware/gamescope/compare/6867f50...3.17.1 --jq .status` and verify the tagged source still contains the buffer-attachment check. Determine the first applicable tag on the tested upstream release line the same way. Record the tags and comparison in the Dockerfile comment used to justify skipping the build.

## Skip the redundant build and verify both paths

- [ ] Look up the gamescope package version from the synced pacman databases before installing build dependencies. Compare it with the verified fixed release using `vercmp`. Apply the skip only to release versions covered by that verification. On the skip path create the existing `/out/release` marker and log that the packaged fix is present. On the older path run the existing build and preserve the empty marker on fallback.
- [ ] Build SteamOS 3.10 with plain progress output. Verify the stage logs the skip before any toolchain install or clone, the final image has packaged gamescope, and the release metadata records `GAMESCOPE` without `GAMESCOPE_PATCHED`.
- [ ] Build a supported series with a gamescope tag confirmed to predate the fix. Verify it still attempts the patch and records `GAMESCOPE_PATCHED` when the build succeeds. If no tested series selects a pre-fix package, exercise the selection logic with both sides of the verified threshold and record the coverage limit.
- [ ] Repeat the Gaming Mode and Desktop Mode transition on the streaming candidate. Confirm the stream returns after both transitions.
