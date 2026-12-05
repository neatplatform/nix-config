#!/usr/bin/env bash

## Check the flake for common issues.
##
## Usage: scripts/lint.sh
##

source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

# Use the flake's own formatter, so CI checks with exactly what `nix fmt` runs locally.
info "Checking formatting (nixfmt)"
"${NIX[@]}" fmt -- --ci

info "Linting for anti-patterns (statix)"
tool statix check .

# Unused module arguments like `{ config, lib, pkgs, ... }` are normal, so do not flag them.
info "Finding dead code (deadnix)"
tool deadnix --fail --no-lambda-pattern-names .
