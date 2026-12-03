#!/usr/bin/env bash

## Build, check or activate a host's system configuration with darwin-rebuild.
##
## Usage: scripts/rebuild.sh <build|check|switch|rollback|generations> [extra darwin-rebuild args...]
##
## Set HOST to pick a host other than this Mac.
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

action="${1:-}"
[[ $# -gt 0 ]] && shift

case "$action" in
  build | check)
    info "darwin-rebuild $action for $(host)"
    darwin_rebuild "$action" --flake ".#$(host)" "$@"
    ;;
  switch)
    info "darwin-rebuild switch for $(host)"
    darwin_rebuild --root switch --flake ".#$(host)" "$@"
    ;;
  rollback)
    info "Rolling back to the previous generation"
    darwin_rebuild --root switch --rollback "$@"
    ;;
  generations)
    darwin_rebuild --list-generations "$@"
    ;;
  *)
    fail "usage: $0 <build|check|switch|rollback|generations> [args...]"
    ;;
esac
