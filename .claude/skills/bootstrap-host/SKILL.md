---
name: bootstrap-host
description: >
  Bootstrap a new machine with this flake. Creates and verifies its config in hosts/<hostname>/,
  then guides the user through the first switch and the manual setup after it.
  Use when the user wants to bootstrap, create, or add a host, or set up a new machine with this repo.
---

# Bootstrap a New Host

Write the config for a new host, check that it builds, then guide the user through activating it on that machine.

In this repo, a *host* is the config in `hosts/<hostname>/`, and the *new machine* is the computer it describes.

`README.md` holds the exact commands for the manual steps.
Read it first, and point the user to those sections instead of rewriting them.

**You prepare and verify; the user activates.** Never run `make switch`, `sudo`, `chsh`, or anything that handles private keys.
The first switch replaces system settings and can uninstall apps, and it needs the user's password.

## 1. Gather The Facts

Tell the user what you are about to check, then run:

```bash
uname -m                    # Architecture
whoami                      # Username
scutil --get LocalHostName  # Hostname
nix --version               # Is Nix installed?
ls hosts                    # Existing hosts
```

  - **Not `arm64`:** stop. Hosts must be Apple Silicon.
  - **Nix is missing:** ask the user to install it with README Quick Start step 1.
    It must be the official installer, because activation aborts on *Determinate* Nix.
  - **The host already exists:** do not recreate it. Skip to step 4.

Then ask the user for the rest. Skip any question that does not apply:

  - **Hostname:** only if the current one is generic (e.g., `MacBook-Pro`). Letters, digits, and hyphens only.
  - **Computer name:** the name shown in *Finder* and *AirDrop*. Defaults to the hostname.
  - **Starting host:** which existing host to copy, if there is more than one.
  - **Apps and packages:** what to add or drop compared to the starting host.
  - **Git identity:** name, email, and GPG key ID, if different. The email must match the key's UID.
  - **Sleep timeouts:** only if the user wants different values from the starting host.
  - **SSH public keys:** any keys allowed to log in to this machine.

## 2. Create The Host

Copy the starting host, then edit all three files:

```bash
cp -R hosts/<existing> hosts/<hostname>
```

  - `settings.nix`: set `username`, `computerName`, `sleep`, and `git`.
    - Keep `platform = "aarch64-darwin"`.
    - Do not add `hostname`, which comes from the directory name.
    - Display sleep must not be longer than computer sleep, where `0` means never.
  - `default.nix`: adjust `brews`, `casks`, and `masApps`.
    - Reset `authorizedKeys.keys` to `[ ]` unless the user gave keys for this Mac.
      Never carry over another host's keys silently, since they grant remote login access.
  - `home.nix`: adjust `home.packages`.

Put only what is specific to this machine here.
If something should apply to every host, suggest moving it to `modules/`,
but do not change shared modules as part of this task without asking.

Then stage the directory. Flakes ignore untracked files, so an unstaged host is skipped without an error:

```bash
git add hosts/<hostname>
make hosts  # Must now list the new host
```

### State Versions

The shared `stateVersion` defaults stay as they are.
A new host may set its own newer values, because it has no existing state to protect.
Look up the latest ones that the pinned inputs support:

```bash
nix --extra-experimental-features "nix-command flakes" eval \
  .#darwinConfigurations.<hostname>.config.system.maxStateVersion
nix --extra-experimental-features "nix-command flakes" eval --raw \
  .#darwinConfigurations.<hostname>.config.home-manager.users.<username>.home.version.release
```

  - If the first is newer than `system.stateVersion` in `modules/darwin/system.nix`, set `system.stateVersion` in the host's `default.nix`.
  - If the second is newer than `home.stateVersion` in `modules/home/default.nix`, set `home.stateVersion` in the host's `home.nix`.
  - Remove any value copied from the starting host that does not match these.
  - Skip this if the machine has already used `nix-darwin` or `home-manager`, and keep the values it was using.

## 3. Verify

```bash
make fmt
make ci
make build HOST=<hostname>
```

  - `make build` needs an Apple Silicon. It does not activate anything.
  - `make diff` works only on a machine that already runs this config, so skip it for a first setup.
  - A warning about missing authorized keys is expected while the list is empty.
  - New files must be staged, but edits to staged files are picked up without another `git add`.

Fix failures in the new host's files.
If a shared module is the cause, explain it to the user before changing it.

## 4. Check The New Machine Before Switching

Run these on the new machine, or ask the user to. Report what you find before the user switches.

**Apps that would be deleted.** This matters most on a machine that is already in use.
The first switch adopts an existing *Homebrew*, then uninstalls every formula and cask missing from the config,
including the casks' app data (`cleanup = "zap"`). If `brew` exists, compare its packages with the config:

```bash
brew leaves
brew list --cask

nix --extra-experimental-features "nix-command flakes" eval --json \
  .#darwinConfigurations.<hostname>.config.homebrew \
  --apply 'h: { brews = map (b: b.name) h.brews; casks = map (c: c.name) h.casks; }'
```

List everything that would be removed, and have the user decide what to add to the config.
After any change, repeat step 3.

**Problems that abort activation:**

| Check | Fix |
| ----- | --- |
| `/usr/local/bin/determinate-nixd` exists | Reinstall Nix with the official installer |
| No macOS account matches `settings.username` (compare with `whoami`) | Correct `settings.nix` |
| `/etc/bashrc`, `/etc/zshrc`, or similar has custom content | Only if the switch stops on it: rename it with a `.before-nix-darwin` suffix |

**Before the user switches:**

  - They are signed in to the App Store app, or `masApps` installs fail.
  - The repo is cloned at `~/src/github.com/neatplatform/nix-config`,
    or the Nix aliases in `modules/home/shell/aliases.nix` will not work.
  - The new host is in that clone. If you prepared it on another machine, it must be committed, pushed, and pulled.
    Commit or push only when the user asks.

## 5. Hand Over The First Switch

Ask the user to run this in their own terminal, from the repo root:

```bash
make switch HOST=<hostname>
```

`HOST` is needed only if the machine's current name differs from `<hostname>`.
This switch sets the name, so later commands work without it.

If it fails, read the error with the user and fix the cause. It is safe to run again.
If the switch warns that Rosetta is not installed, the user can run `softwareupdate --install-rosetta`.

## 6. Finish The Setup

After the switch, the user opens a new terminal and follows these README sections:

  1. **Set Up Terminal**: import the Terminal profiles, and set fish as the login shell.
  2. **Set Up Git**: create an SSH key, add it to GitHub, and import the GPG key.
     - Commits fail until the GPG key is imported, because signing is on by default.
     - The user handles private keys and passphrases. Never ask to see them.

## Report

When you finish, or have to stop early, give the user a short summary:

  - **Created:** the files in `hosts/<hostname>/`, and whether they are only staged or also committed.
  - **Verified:** the result of `make ci` and `make build`.
  - **Would be removed:** the apps and packages the first switch would uninstall, or that there are none.
  - **Not checked:** every step you skipped or could not run, and why. Never imply that an unchecked step passed.
  - **Left to do:** the manual steps that remain, in order, with the README section for each where there is one.

If the switch has not happened yet, put the removals first, because they can delete app data.
