#!/usr/bin/env bash

## Shared helpers for the scripts in this directory.
## Source it, do not run it.
##

set -euo pipefail

# Run everything from the repository root.
# Relative paths in a shell script are resolved against the directory
# the user is currently in, not the directory the script is stored in.
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# Always run nix with flakes and the `nix` command enabled.
# Do not rely on nix.conf to enable them:
# under sudo, Nix runs as root and loads root's nix.conf, not the user's.
NIX=(nix --extra-experimental-features "nix-command flakes")

# Print an info message, or an error and exit.
# Both write to stderr, so they never mix with output a caller captures.
info() { printf '\033[1;34m==>\033[0m %s\n' "$*" >&2; }
fail() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

# Print the name of the host to build.
# This is $HOST if set, or else this Mac's LocalHostName,
# the same name darwin-rebuild picks when none is given.
host() {
  if [[ -n "${HOST:-}" ]]; then
    echo "$HOST"
  else
    scutil --get LocalHostName
  fi
}

# Print the name of every host in the flake's darwinConfigurations, one per line.
hosts() {
  "${NIX[@]}" eval --raw .#darwinConfigurations --apply 'c: builtins.concatStringsSep "\n" (builtins.attrNames c)'
  echo
}

# Run a command as root.
# sudo looks up commands in its own secure_path, not in the user's PATH,
# so it cannot find commands installed by Nix.
# This function resolves the command in the user's PATH and passes its full path to sudo,
# so the command runs even if it is not installed system-wide.
as_root() {
  local cmd
  cmd="$(command -v "$1")" || fail "$1 not found"
  shift
  sudo "$cmd" "$@"
}

# Run a command-line tool from the user's PATH if available.
# Otherwise, run it from the nixpkgs revision pinned in flake.lock.
tool() {
  local name="$1"
  shift
  if command -v "$name" >/dev/null 2>&1; then
    "$name" "$@"
  else
    "${NIX[@]}" run --inputs-from . "nixpkgs#$name" -- "$@"
  fi
}

# Run darwin-rebuild with the given arguments.
# If the first argument is --root, it runs as root.
#
# Before the first switch, darwin-rebuild is not installed yet,
# so it runs from the nix-darwin revision pinned in flake.lock instead.
darwin_rebuild() {
  # `command` just runs what follows it, so the array is never empty.
  local run=(command)
  if [[ "${1:-}" == "--root" ]]; then
    run=(as_root)
    shift
  fi

  if command -v darwin-rebuild >/dev/null 2>&1; then
    "${run[@]}" darwin-rebuild "$@"
  else
    info "darwin-rebuild is not installed; running it from the pinned nix-darwin input"
    "${run[@]}" "${NIX[@]}" run --inputs-from . nix-darwin#darwin-rebuild -- "$@"
  fi
}
