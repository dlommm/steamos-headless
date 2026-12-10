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
