# nix-config

Nix is a purely **functional package manager**.
It treats packages like values in purely functional programming languages.
Packages are built by functions that do not have side-effects, and they are **immutable**.

## Quick Start

1. Install the prerequisites, Nix itself (with the official installer), and clone this repo.
   Open a new terminal after installing Nix so it is on your `PATH`.

    ```bash
    xcode-select --install  # Command Line Tools (git, compilers)
    sh <(curl --proto '=https' --tlsv1.2 -L https://nixos.org/nix/install)

    # Enable flakes and the new `nix` command manually:
    mkdir -p ~/.config/nix
    echo "experimental-features = nix-command flakes" >> ~/.config/nix/nix.conf

    git clone https://github.com/neatplatform/nix-config.git
    cd nix-config
    ```

2. On a new machine, add a host for it. Skip this step if the machine already has one.
   The `/bootstrap-host` skill can guide you through this step and the rest of the setup.

    ```bash
    whoami                      # The username
    scutil --get LocalHostName  # The hostname
    make hosts                  # The hosts this flake already defines
    ```

    - Copy an existing host directory to `hosts/<hostname>/`, then update its `settings.nix` for the new machine.
      `flake.nix` picks up every directory under `hosts/` automatically.
    - Run `git add .`, since flakes only see files tracked by git.
      An untracked host directory is silently ignored.
    - Run `make build` to check that the new host's config builds, without activating it.

3. Sign in to the App Store app (needed for `masApps`), then build and activate the config:

    ```bash
    make switch
    ```

    If activation stops on existing files in `/etc` (e.g., `/etc/bashrc`, `/etc/zshrc`),
    rename each one with a `.before-nix-darwin` suffix and run `make switch` again.

4. From then on, edit the config and apply changes with:

    ```bash
    make diff      # Build and show what would change, without activating
    make switch    # Build and activate
    make rollback  # Roll back to the previous generation if something breaks
    ```

### Set Up Terminal

After running `make switch` for the first time on a new machine,
import the Terminal profiles and set the login shell manually.

#### Import Terminal Profiles

The macOS Terminal profiles are stored in `modules/home/terminal/`,
and `make switch` links them into `~/.config/terminal/`.

1. Import the profiles you want. Each command opens a new window and adds the profile to Terminal:

    ```bash
    open ~/.config/terminal/"<name>.terminal"
    ```

2. In **Terminal > Settings > Profiles**, select a profile and click **Default**.

Nix only links the files and does not import them,
since Terminal has no declarative way to load profiles from a directory.
Running `open` on every switch would open new windows and could add duplicate profiles.

Changes made in Terminal are not saved back to this repo.
To keep them, export the profile from the same settings page and replace its file in `modules/home/terminal/`.

#### Set Default Shell

Nix installs and configures *fish*, and adds it to `/etc/shells` so macOS accepts it as a login shell.
It does not set fish as your login shell, because your user account was created by macOS and is managed by macOS, not Nix.
`modules/darwin/users.nix` sets `shell = pkgs.fish`, but `nix-darwin` applies that only to the users in `users.knownUsers`.

Do not add your user to `users.knownUsers` to work around this.
That list is for accounts that `nix-darwin` owns, meaning it can create them and also **delete** them:
a user that stays in the list but is no longer defined in the config can be deleted on the next switch.
The [nix-darwin documentation](https://nix-darwin.github.io/nix-darwin/manual/#opt-users.knownUsers)
advises not to add the admin user or other system users to it.

1. Change your login shell, and enter your macOS password when prompted:

    ```bash
    chsh -s /run/current-system/sw/bin/fish
    ```

2. Open a new terminal window and check that the login shell has changed:

This is needed once per machine. The path always points to the current version of fish, so updates do not break it.

### Set Up Git

This config sets up Git, SSH, and commit signing, but private keys are never checked in.
After running `make switch` for the first time on a new machine, add the keys manually:

1. Generate an SSH key for this machine, and set a passphrase when prompted:

    ```bash
    ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "<hostname>"
    ```

2. Load the key into `ssh-agent` and save its passphrase in the macOS Keychain:

    ```bash
    ssh-add --apple-use-keychain ~/.ssh/id_ed25519
    ```

3. Copy the public key, then add it to GitHub under **Settings > SSH and GPG keys** as an *authentication key*:

    ```bash
    cat ~/.ssh/id_ed25519.pub | pbcopy
    ```

4. Download the **private** GPG key from your *password manager*, import it, and delete the downloaded file:

    ```bash
    gpg --import <file>
    rm <file>
    ```

5. Check that the GPG key is listed, and that its ID and email match `settings.git` in `hosts/<hostname>/settings.nix`:

    ```bash
    gpg --list-secret-keys --keyid-format long
    ```

6. Check that GitHub accepts the SSH key. It should greet you by your username:

    ```bash
    ssh -T git@github.com
    ```

## Concepts

| Component | Description |
| --------- | ----------- |
| Nix | The package manager. It installs everything into `/nix/store`, in paths keyed by a hash of the inputs. |
| Flakes | A standard way to declare *inputs* and *outputs* (your config). A `flake.lock` pins exact revisions. |
| Module | A unit of config that declares *options* and sets values. `nix-darwin` and `home-manager` merge all modules into one system config. |
| Derivation | A build recipe: inputs, build steps and outputs. Building one produces a `/nix/store` path. |
| Generation | A snapshot of the system each time you run `darwin-rebuild switch`. Rolling back switches to an earlier one. |
| Homebrew | Used for GUI apps (casks) and anything poorly packaged in nixpkgs. |
| `nixpkgs` | The big repository of package definitions (~100k packages). |
| `nix-darwin` | Brings NixOS-style declarative config to macOS: system packages, `defaults write` settings, and a Homebrew module. |
| `nix-homebrew` | Installs Homebrew itself and pins it, along with its taps, through `flake.lock`. |
| `home-manager` | Declaratively manages your user environment: *CLI tools*, *shell*, *dotfiles*, *git*, etc. |
| `darwin-rebuild` | The CLI that builds the flake's `darwinConfigurations.<hostname>` and activates it. |

## Files

```
flake.nix                Entry point: declares inputs (dependencies) and outputs (configs)
flake.lock               Auto-generated lockfile pinning exact input revisions; commit it to git
hosts/<hostname>/        One directory per machine; the name must match `scutil --get LocalHostName`
  default.nix            System config (nix-darwin): imports modules/darwin, adds host-specific keys and apps
  home.nix               User config (home-manager): imports modules/home, adds host-specific packages
  settings.nix           Per-host values: platform, username, git identity, sleep timeouts, etc.
modules/darwin/          Shared nix-darwin modules, reusable across hosts
modules/home/            Shared home-manager modules, reusable across hosts
scripts/                 Bash scripts behind the Makefile targets and their shared helpers
Makefile                 Shortcuts for common operations; run `make` to list them all
```

A module under `modules/` holds config that every host shares.
A host's `default.nix` and `home.nix` import them and add only what is specific to that machine.

`nix-darwin` and `home-manager` merge lists and attribute sets across modules,
so a host can extend shared values without repeating them (e.g., add `homebrew.casks` or `home.packages`).

## Make Targets

The `Makefile` provides the most common operations; run `make` to list them all.

```bash
make                       # List all targets and variables (same as make help)
make diff                  # Build and show what would change, without activating
make switch                # Build and activate this machine's config (also the first time)
make switch HOST=other     # Pick a host other than this machine
make update                # Update all inputs
make update INPUT=nixpkgs  # Update one input
make ci                    # Run the same validation checks as CI
make gc                    # Delete old generations and collect garbage
```

## Commands

| Command | Description |
| ------- | ----------- |
| `darwin-rebuild build --flake .` | Build the config without activating it (result in `./result`). |
| `darwin-rebuild check --flake .` | Build and run *activation* checks without switching. |
| `darwin-rebuild switch` | Build and activate the config from the default flake location. |
| `darwin-rebuild switch --flake .` | Build and activate the config for the current host from this flake. |
| `darwin-rebuild switch --flake .#myhost` | Build and activate the config for a specific host. |
| `darwin-rebuild --list-generations` | List all system generations. |
| `darwin-rebuild switch --rollback` | Roll back to the previous generation. |
| `darwin-rebuild switch --switch-generation 88` | Switch to a specific generation. |
| `nix flake update` | Update all inputs and rewrite `flake.lock`. |
| `nix flake update nixpkgs` | Update only the `nixpkgs` input. |
| `nix flake metadata` | Show the flake's inputs and their locked revisions. |
| `nix flake show` | List the flake's outputs. |
| `nix flake check` | Evaluate the flake and run its checks. |
| `nix search nixpkgs ripgrep` | Search nixpkgs for a package. |
| `nix shell nixpkgs#ripgrep` | Open a shell with a package available, without installing it. |
| `nix run nixpkgs#cowsay -- hello` | Run a package's program once, without installing it. |
| `nix develop` | Enter the flake's development shell. |
| `nix repl` | Start an interactive Nix REPL (run `:lf .` inside to load this flake and its `flake.lock`). |
| `nix why-depends /run/current-system nixpkgs#git` | Explain why one store path depends on another. |
| `nix-collect-garbage -d` | Delete old generations and unreachable store paths. |
| `nix-collect-garbage --delete-older-than 30d` | Delete generations older than 30 days, then collect garbage. |
| `nix store optimise` | Deduplicate identical files in the store via hard links. |

## How Nix Achieves Reproducibility

Nix builds every package in an isolated environment and stores the result at a path derived from a cryptographic
hash of all of its inputs: *source code*, *dependencies*, *build scripts*, *compiler flags*, and the *build platform*.

    /nix/store/<hash of all inputs>

This guarantees:

  - **Same inputs, same output.**
      Any change to an input produces a new store path; unchanged inputs reuse the existing build.
  - **No hidden dependencies.**
      Builds run in a sandbox with no network access and no access to `/usr`, `/lib`,
      or other global state, so a package can only use what it explicitly declares.
  - **Immutability.**
      Store paths are read-only and never modified after they are built.
  - **Pinned inputs.**
      With [flakes](https://nixos.wiki/wiki/Flakes),
      the exact revision of `nixpkgs` and every other input is recorded in `flake.lock`.

Because each package is identified by the hash of its full dependency graph,
multiple versions of the same library can coexist without conflict.
This avoids *dependency hell* and the shared-library conflicts typical of traditional package managers.

Runtime dependencies are found by scanning build outputs for references to other store paths.
They are baked into binaries (via *RPATH*, *shebangs*, and so on), so nothing is resolved from system state at runtime.

Other consequences:

  - **Atomic upgrades and rollbacks.**
      A profile is a *symlink tree* pointing into the store,
      so switching generations is a single atomic symlink swap, and rolling back means pointing at the previous one.
  - **Garbage collection.**
      Store paths not reachable from any profile or GC root can be safely deleted with `nix-collect-garbage`.
  - **Binary caches.**
      Since a hash uniquely identifies a build, a prebuilt result can be fetched from a cache instead.

### Config Management as Functional Programming

Nix is built on the Nix language, a pure, lazy, functional language.
Package builds and configurations are expressed as functions and values rather than as imperative scripts that mutate state:

  - **Packages are Functions.**
      - A package definition is a function from its dependencies to a derivation (a build recipe).
  - **Purity.**
      - Like a pure function, a build's output depends only on its arguments, with no side effects on the host system.
  - **Declarative Configuration.**
      - The configuration file is the single source of truth.
      - The entire system is described as a value, and the tooling computes the new state from that description.
  - **Composition and Reusability.**
      - Modules, overlays, and overrides are ordinary function composition,
        so a configuration can be split into reusable parts, parameterized per host, and merged with other configurations.
  - **Laziness.**
      - Only what is actually needed is evaluated, so huge package sets like `nixpkgs` stay practical to work with.

## Resources

  - https://nixos.org
  - https://nix.dev
  - https://nix-community.github.io/home-manager
  - https://search.nixos.org/packages
