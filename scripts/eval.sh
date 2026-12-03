#!/usr/bin/env bash

## Check the flake outputs, then evaluate every host's full system configuration without building it.
##
## Usage: scripts/eval.sh
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

info "Checking flake outputs"
"${NIX[@]}" flake check --all-systems

for host in $(hosts); do
  info "Evaluating $host"
  "${NIX[@]}" build --dry-run ".#darwinConfigurations.$host.system"
done
