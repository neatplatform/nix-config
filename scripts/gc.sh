#!/usr/bin/env bash

## Delete old generations and unreachable store paths from the Nix store.
##
## Usage: scripts/gc.sh [age]
##
##   age  Keep generations newer than this, e.g. 30d (default).
##        Use "all" to delete every old generation, which also removes everything you could roll back to.
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

age="${1:-30d}"
if [[ "$age" == "all" ]]; then
  args=(--delete-old)
  info "Deleting all old generations"
else
  args=(--delete-older-than "$age")
  info "Deleting generations older than $age"
fi

# First delete the old generations of the current user's profiles (e.g. Home Manager),
# then delete the old generations of the root's profiles (e.g. system configuration).
nix-collect-garbage "${args[@]}"
as_root nix-collect-garbage "${args[@]}"
