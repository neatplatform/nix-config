## Common Nix operations for this repo. Run `make` or `make help` to list them.
##
## Variables:
##
##   HOST=<hostname>   Host to build or switch (default: this machine's hostname)
##   INPUT=<name ...>  Inputs to update (default: all)
##   AGE=<age|all>     Keep generations newer than this when collecting garbage (default: 30d)
##

.DEFAULT_GOAL := help

SHELL := /bin/bash
NIX   := nix --extra-experimental-features "nix-command flakes"

export HOST
INPUT ?=
AGE   ?= 30d


#### System

.PHONY: build
build: ## Build the host's config without activating it (result in ./result)
	@scripts/rebuild.sh build

.PHONY: check
check: ## Build the host's config and run activation checks without switching
	@scripts/rebuild.sh check

.PHONY: diff
diff: ## Build the host's config and show package changes from the running system
	@scripts/diff.sh

.PHONY: switch
switch: ## Build and activate the host's config (also works on a fresh machine)
	@scripts/rebuild.sh switch

.PHONY: rollback
rollback: ## Roll back to the previous system generation
	@scripts/rebuild.sh rollback

.PHONY: generations
generations: ## List system generations
	@scripts/rebuild.sh generations


#### Flake

.PHONY: update
update: ## Update flake inputs and rewrite flake.lock (INPUT=<name> for specific ones)
	$(NIX) flake update $(INPUT)

.PHONY: outputs
outputs: ## List the flake's outputs
	$(NIX) flake show

.PHONY: inputs
inputs: ## Show the flake's inputs and their locked revisions
	$(NIX) flake metadata

.PHONY: hosts
hosts: ## List the hosts this flake defines
	@source scripts/common.sh && hosts

.PHONY: develop
develop: ## Enter the dev shell (nixd, nixfmt, nvd, nom)
	$(NIX) develop

.PHONY: repl
repl: ## Start a Nix REPL with this flake loaded
	$(NIX) repl --expr 'builtins.getFlake "$(CURDIR)"'


#### Code Quality

.PHONY: fmt
fmt: ## Format every .nix file
	$(NIX) fmt

.PHONY: lint
lint: ## Check formatting, anti-patterns (statix) and dead code (deadnix)
	@scripts/lint.sh

.PHONY: eval
eval: ## Check the flake and evaluate every host's config
	@scripts/eval.sh

.PHONY: shellcheck
shellcheck: ## Check the shell scripts with ShellCheck
	@source scripts/common.sh && tool shellcheck -x scripts/*.sh

.PHONY: ci
ci: lint eval shellcheck ## Run all CI checks locally


#### Store

.PHONY: gc
gc: ## Delete old generations and collect garbage (AGE=<age|all>, default 30d)
	@scripts/gc.sh $(AGE)

.PHONY: optimise
optimise: ## Deduplicate identical files in the store via hard links
	$(NIX) store optimise

.PHONY: clean
clean: ## Remove ./result symlinks left by builds
	rm -f result result-*

#### Help

.PHONY: help
help: ## Show this help
	@awk 'BEGIN { FS = ":.*## " } \
		/^####/ { printf "\n\033[1m%s\033[0m\n\n", substr($$0, 6) } \
		/^[a-zA-Z0-9._-]+:.*## / { printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)
	@echo
