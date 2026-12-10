#!/usr/bin/env bash
set -euo pipefail

# GitHub-hosted runners need room for the SteamOS and gamescope build layers.
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup \
  /opt/hostedtoolcache/CodeQL /usr/local/share/boost
docker system prune -af >/dev/null
df -h /
