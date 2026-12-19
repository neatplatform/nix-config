#!/usr/bin/env bash

## Check the flake outputs, then evaluate every host's full system configuration without building it.
##
## Fails if flake.lock is missing an input or out of sync with flake.nix, instead of silently rewriting it.
## Run `nix flake lock` and commit flake.lock to fix it.
##
## Usage: scripts/eval.sh
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

info "Checking flake outputs"
"${NIX[@]}" flake check --all-systems --no-update-lock-file

for host in $(hosts); do
  info "Evaluating $host"
  "${NIX[@]}" build --dry-run --no-update-lock-file ".#darwinConfigurations.$host.system"
done
