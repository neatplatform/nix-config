#!/usr/bin/env bash

## Build this host's configuration and show what would change compared to the running system.
##
## Usage: scripts/diff.sh [extra darwin-rebuild args...]
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

[[ -e /run/current-system ]] || fail "No active system to compare against; run 'make switch' first"

"$ROOT/scripts/rebuild.sh" build "$@"

info "Changes from /run/current-system to ./result"
tool nvd diff /run/current-system ./result
