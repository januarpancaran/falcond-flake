#!/usr/bin/env nix-shell
#!nix-shell -i bash -p gnused gnugrep jq nix git
# shellcheck shell=bash

set -euo pipefail

before=$(sha256sum flake.lock)
nix flake update falcond-src falcond-profiles falcond-gui
if [ "$before" = "$(sha256sum flake.lock)" ]; then
  echo "No upstream changes."
  exit 0
fi

nix flake update nixpkgs

src=$(nix flake archive --json | jq -r '.inputs["falcond-src"].path')
zon="$src/falcond/build.zig.zon"

# A new or removed dependency needs a manual change to flake.nix and package.nix.
deps=$(grep -oE '^[[:space:]]*\.otter_[a-z]+' "$zon" | tr -d ' .' | sort | xargs)
if [ "$deps" != "otter_conf otter_desktop otter_utils" ] || [ "$(grep -cE '^[[:space:]]*\.url =' "$zon")" != 3 ]; then
  echo "Zig dependencies changed: $deps" >&2
  exit 1
fi

for name in conf desktop utils; do
  pin=$(grep -oE "otter-$name\?ref=[^#\"]+#[0-9a-f]{40}" "$zon")
  ref=${pin#*ref=}
  ref=${ref%#*}
  rev=${pin##*#}
  sed -i -E "s|(otter-$name\?ref=refs/tags/)[^&]+&rev=[0-9a-f]+|\1$ref\&rev=$rev|" flake.nix
done

nix flake lock
