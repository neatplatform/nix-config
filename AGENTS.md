# AGENTS.md

Guidance for AI agents working in this repository.
See `README.md` for machine setup and Nix background.

## Purpose

This flake declares complete macOS machine configurations: system settings, packages, apps, and dotfiles.

  - `nix-darwin` manages the system
  - `home-manager` manages the user environment (as a nix-darwin module)
  - `nix-homebrew` installs Homebrew and pins its taps

Everything tracks `nixpkgs-unstable`, pinned by `flake.lock`.

## Structure

```
flake.nix                Inputs, host discovery, formatter, and dev shell
flake.lock               Generated lockfile pinning exact input revisions; commit it, never edit it by hand
hosts/<hostname>/        One directory per machine
  settings.nix           Per-host values (platform, username, sleep, git identity)
  default.nix            System config: imports modules/darwin, adds host apps (brews, casks, masApps)
  home.nix               User config: imports modules/home, adds host packages
modules/darwin/          Shared nix-darwin modules
modules/home/            Shared home-manager modules
scripts/                 Bash scripts behind the Makefile targets; common.sh holds the shared helpers
Makefile                 Entry point for common operations; run `make` to list targets
```

  - `flake.nix` turns every directory under `hosts/` into `darwinConfigurations.<hostname>`.
    The directory name must equal the output of `scutil --get LocalHostName`.
  - `settings.nix` is a plain attribute set, not a module.
    `flake.nix` adds `hostname` and defaults for `computerName` and `homePath`,
    then passes the result to every module as `settings`, along with `inputs`.

## Commands

Prefer `make` targets over raw `nix` or `darwin-rebuild` commands. Run `make` to list them all.

| Command | Use |
| ------- | --- |
| `make fmt` | Format every `.nix` file. |
| `make ci` | Run `lint` (nixfmt, statix, deadnix), `shellcheck`, and `eval` (flake check, evaluate every host). |
| `make build` | Build the config into `./result` without activating it. |
| `make diff` | Build, then show package changes from the running system. |
| `make shellcheck` | Check the shell scripts with ShellCheck. |

Before finishing a change, run `make fmt` and `make ci`.
Also run `make diff` if the change affects what gets installed.

**Do not run these unless the user asks**, since they change the live machine or delete data:
`make switch`, `make rollback`, `make gc`, and the equivalent `darwin-rebuild` and `nix-collect-garbage` commands.
Run `make update` only when the task is to update inputs, and keep `flake.lock` updates out of unrelated changes.

## Where Things Go

| Change | Location |
| ------ | -------- |
| Value that differs between machines | `settings.nix`, read through `settings` |
| macOS preference | `system.defaults` in `modules/darwin/system.nix` |
| CLI tool for one machine | `home.packages` in `hosts/<hostname>/home.nix` |
| CLI tool for every machine | `environment.systemPackages` in `modules/darwin/environment.nix` |
| Tool with a home-manager `programs.<name>` module | `modules/home/cli.nix`, or its own file if it needs much config |
| GUI app, or a formula missing or broken in nixpkgs | `homebrew` in `hosts/<hostname>/default.nix` |
| App extensions and settings | `modules/home/applications/` |
| Shell alias | Next to the tool's config, or `modules/home/shell/aliases.nix` if general |

  - Prefer nixpkgs for CLI tools. Use Homebrew mainly for GUI apps.
  - Prefer a typed option over a free-form one: `programs.<name>` before `home.file` or `xdg.configFile`,
    and a `system.defaults` option before `CustomUserPreferences` or `CustomSystemPreferences`.
  - Lists and attribute sets merge across modules, so a host adds entries without repeating the shared ones.
    For a shared scalar that hosts may override, use `lib.mkDefault`.

## Conventions

  - Start each module with a `##` header comment that says what it covers.
  - Comment the *why* and any non-obvious effect, and link the option's documentation where useful.
  - Never hardcode a username, hostname, or home path in `modules/`. Use `settings`.
  - Add each new module to the `imports` list of its directory's `default.nix`.
  - Group packages under category comments (`# Kubernetes`, `# Security`, etc.).
  - Scripts source `common.sh`, which sets strict mode, changes to the repo root.
    - It provides `info`, `fail`, `host`, `as_root`, `tool`, and `darwin_rebuild`.
    - Reuse these helpers.
  - Scripts must run on a fresh Mac, so keep them compatible with Bash 3.2 and with both BSD and GNU tools.
  - Give each new Makefile target a `## description`, which `make help` prints.
  - Update `README.md` when a change affects setup steps, structure, or commands.

## Gotchas

  - **Untracked files are invisible to the flake.**
    - Run `git add` on new files before evaluating or building.
    - An untracked module fails as a missing path, and an untracked host is silently skipped.
  - **Homebrew cleanup is `zap`.**
    - On the next switch, removing a cask or formula from the config uninstalls it, and for casks deletes the app's data too.
    - Anything installed by hand with `brew` is also removed.
    - `masApps` is the exception: removing an entry does not uninstall the app.
  - **Taps are immutable.**
    - `brew tap` does not work. To add a tap, add a `flake = false` input in `flake.nix`,
      map it in `nix-homebrew.taps` in `modules/darwin/homebrew.nix`, and run `nix flake lock`.
  - **Switching does not upgrade Homebrew packages.**
    - `upgrade` and `autoUpdate` are off, and tap revisions come from `flake.lock`.
  - **`make eval` fails if `flake.lock` is out of sync.**
    - After changing inputs, run `nix flake lock` and commit the lockfile.
  - **`make lint` can modify files.**
    - Its formatting check rewrites unformatted files and then fails. Review the diff and rerun.
  - **An OpenSSH warning about authorized keys is expected**
    - A warning message appears while a host's `authorizedKeys.keys` is empty.
    - It does not fail evaluation.
  - **Do not bump `stateVersion`**
    - It is set in `modules/darwin/system.nix` and `modules/home/default.nix`. Leave both unchanged when upgrading.
    - It tells modules which version's defaults to keep, so upgrades do not change defaults that existing state depends on.
  - **Do not add the user to `users.knownUsers`.**
    - `nix-darwin` can delete accounts in that list.
    - The login shell is set by hand with `chsh`.
  - **Activation scripts run on every switch.**
    - They must be idempotent, meaning safe to run repeatedly.
    - `nix-darwin` scripts run as `root`. Only a fixed set of names works,
      and a script with any other name never runs, without an error.
    - `home-manager` scripts run as the user and can have any name.
      - Prefix commands that change files with `run`, so a dry run skips them.
      - Order them after `writeBoundary` if they change `$HOME`.
  - **Terminal profiles are linked, not imported.**
    - Edits made in Terminal must be exported back to `modules/home/terminal/`.
  - **The repo path is hardcoded**
    - The Nix aliases in `modules/home/shell/aliases.nix` point to it.
    - Update the `flake` variable there if the clone moves.
  - **Never commit secrets.**
    - There is no secrets management here, and Nix store contents are world-readable.
    - Currently, private SSH and GPG keys are added by hand.
