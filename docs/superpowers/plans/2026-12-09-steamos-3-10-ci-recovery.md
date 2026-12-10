# SteamOS 3.10 CI recovery implementation plan

> Execute these tasks in order with Superpowers executing-plans. The checked items record verification already performed on the local Dockerfile fix.

**Goal**

Restore releases on GitHub Actions and catch SteamOS mirror changes before they reach Docker Hub `latest`.

**Approach**

Land the small compatibility fix first. Add a credential-free build for pull requests and scheduled preview checks, then tighten the publishing workflow. Keep the dated image tags and GitHub release metadata that users already rely on.

**Files**

`Dockerfile` selects the compatible package. `.github/workflows/build.yml` owns publication. Add `.github/workflows/validate.yml` for pull requests and the preview check. Add `scripts/smoke-image.sh` so both workflows can test the same image. Update `docs/development.md` when the workflow behavior changes.

## 1. Restore a release from GitHub Actions

- [x] Compare the November 2 successful run (41466669586, SteamOS 3.9) with the November 9 and December 7 failures (42644491237 and 47893138208, SteamOS 3.10). The build failed with `error: target not found: steamos-networking-tools`.
- [x] Select `holo-networking-tools` when `pacman -Si` finds it in the repository databases already synced by the bootstrap stage. Otherwise request `steamos-networking-tools` in the same install transaction as the other base image packages.
- [x] Verify package resolution against Valve's 3.8, 3.9, and 3.10 databases. Build `latest` with `--pull --no-cache` and confirm the 3.10 image records that series in `/etc/steamos-headless-release` and contains `holo-networking-tools`.
- [ ] Run the Dockerfile fix on an owner branch using the existing `latest` mirror behavior. Monitor with `gh run watch --exit-status` and verify the published `branch-<name>` image reports SteamOS 3.10. Use this branch image for the [hardware validation](2026-12-09-amd-nvidia-streaming-validation.md).
- [ ] When landing the fix, make the publishing workflow read `vars.STEAMOS_RELEASE_SERIES` with a `3.9` fallback so recovery can ship on the last successful series. Keep the owner's branch build on `latest` for preview testing. Verify the default-branch dated and series tags with `docker buildx imagetools inspect`, compare their digests, and check the GitHub release and its `release.txt` asset with `gh release view`.

## 2. Validate images before publishing

- [ ] Add a local smoke script with the following contract. It takes an image reference and an expected SteamOS series, or the literal `latest` when the series is selected dynamically. Call it after the image build in both workflows.

```bash
#!/usr/bin/env bash
set -euo pipefail

image=${1:?image reference required}
series=${2:?SteamOS series or latest required}

docker run --rm --network none --entrypoint /bin/bash "$image" -euc '
  release=/etc/steamos-headless-release
  grep -Eq "^STEAMOS_VERSION=[0-9]+\.[0-9]+$" "$release"
  if [[ "$1" != latest ]]; then
    grep -Fxq "STEAMOS_VERSION=$1" "$release"
  fi
  grep -Eq "^SUNSHINE_VERSION=.+" "$release"
  pacman -Q gamescope steam-jupiter-stable >/dev/null
  pacman -Q holo-networking-tools >/dev/null 2>&1 ||
    pacman -Q steamos-networking-tools >/dev/null
  test -x /usr/local/bin/entrypoint
  test -x /usr/local/bin/sunshine
' bash "$series"
```

- [ ] Create `validate.yml` with a `pull_request` trigger and a weekly `schedule` separate from publication. Keep the PR trigger unfiltered so the check can later be required without leaving docs-only PRs pending. Grant `contents: read` to the job, disable checkout credential persistence, and build with no registry login, release token, or push. Reuse the runner disk cleanup from `build.yml`. Keep PR concurrency keyed by ref and cancel superseded runs.
- [ ] Use the same `STEAMOS_RELEASE_SERIES` variable and `3.9` fallback for PR validation. Run weekly validation with `STEAMOS_VERSION=latest`, which follows Valve's highest numbered mirror series. Advance the tested series after the candidate passes the streaming plan.
- [ ] Verify a PR run produces a successful smoke check and no publish steps. Verify the scheduled event exercises `latest`; use an authorized manual run with the same preview inputs if waiting for the schedule would delay verification.

## 3. Restrict publishing credentials and verify promotion

- [ ] Move `contents: write` to the default-branch GitHub release job. Give build and branch-tag jobs `contents: read`; expose registry credentials only to the job that pushes. Keep existing owner branch test tags available through the existing push workflow. Require the default branch for dated tags, the series tag, `latest`, and GitHub Release creation.
- [ ] Pass the default branch to the shell via `env`, disable persisted checkout credentials, and start multiline publishing steps with `set -euo pipefail`. Use maintained Node 24 actions pinned to verified upstream commit SHAs with version comments. Run `actionlint` and `zizmor` on both workflow files.
- [ ] Keep the image built and tested in the publishing job together through the push. Pass the version, pushed digest, and release metadata to the release job. Verify the registry digest before making the GitHub release, and attach the same metadata used for the image tags.
- [ ] Update the CI table in `docs/development.md`. Check one owner branch build, one PR validation, one preview validation, and one default-branch release. Confirm only the last run changes `latest` and creates a GitHub release.

## Completion

GitHub Actions has produced a verified release, an ordinary PR can build and smoke-test the image with a read-only token, and the highest mirror series can fail compatibility checks without replacing the published image. The [gamescope rebuild follow-up](2026-12-09-gamescope-rebuild.md) can ship independently.
