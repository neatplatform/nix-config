{
  description = "My personal MacBook, managed declaratively with Nix";

  inputs = {
    # The Nix package collection.
    #
    # We track the rolling `nixpkgs-unstable` branch for the newest package versions.
    # The alternative is a release branch like `nixpkgs-<x.x>-darwin`,
    # which is more conservative (mostly security and bug fixes) but has older packages.
    #
    # If you switch, use the matching release branches for nix-darwin and home-manager too.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Manages macOS itself (system settings, Homebrew, launchd...) declaratively.
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Manages the user environment (dotfiles, CLI tools, etc.) declaratively.
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Installs Homebrew itself and pins it.
    #
    # nix-darwin's built-in `homebrew` module only manages what Homebrew installs.
    # It expects Homebrew to be installed already. nix-homebrew fills that gap.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    # Declaring taps as inputs means:
    #
    #   - flake.lock pins each tap to an exact commit, like every other dependency.
    #   - nix-homebrew links them into Homebrew's Taps directory.
    #     With `mutableTaps = false`, no one can add taps by hand with `brew tap`.
    #
    # Nix expects every input to be a flake, so it looks for a `flake.nix` and evaluates its outputs.
    # `flake = false` tells Nix to fetch the repo and pin it in flake.lock without evaluating it.
    # The input is then just a path, and nix-homebrew can link it into place.

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    homebrew-hashicorp = {
      url = "github:hashicorp/homebrew-tap";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }:
    let
      lib = nixpkgs.lib;

      # One entry per machine, discovered from the directories under hosts/.
      # Each directory name must equal the machine's hostname.
      #
      # Run `scutil --get LocalHostName` to get the hostname.
      hosts = lib.attrNames (lib.filterAttrs (_: type: type == "directory") (builtins.readDir ./hosts));

      # Every configurable parameter of a host lives in hosts/<hostname>/settings.nix.
      # Defaults are applied first, so settings.nix only needs what differs.
      #
      # `hostname` always comes from the directory name, so the two can never drift apart.
      loadSettings =
        hostname:
        {
          computerName = hostname;
        }
        // import ./hosts/${hostname}/settings.nix
        // {
          inherit hostname;
        };

      # Builds the nix-darwin system for one host from its settings.
      mkHost =
        hostname: settings:
        let
          specialArgs = {
            inherit inputs settings;
          };
        in
        nix-darwin.lib.darwinSystem {
          # specialArgs makes these values available to every module below.
          inherit specialArgs;

          # nix-darwin merges all of these modules into one system configuration,
          # so each module can set or extend options declared by any of the others.
          modules = [
            ./hosts/${hostname}

            # Adds nix-homebrew options to the system.
            # Without it, nix-darwin cannot install Homebrew or wire up the tap inputs above.
            inputs.nix-homebrew.darwinModules.nix-homebrew

            # Runs Home Manager as part of nix-darwin, not as a separate home-manager command.
            # It adds the `home-manager.users.<name>` option, so the system and
            # your user environment configurations are applied together, from the same pinned nixpkgs.
            inputs.home-manager.darwinModules.home-manager

            {
              # https://nix-community.github.io/home-manager/installation/nix-darwin.html
              # https://nix-community.github.io/home-manager/options/nix-darwin/home-manager.html
              home-manager = {
                useGlobalPkgs = true; # Share nixpkgs with the system
                useUserPackages = true; # Install into /etc/profiles
                backupFileExtension = "nix-backup"; # The extension for existing dotfiles backups
                extraSpecialArgs = specialArgs;
                users.${settings.username} = import ./home;
              };
            }
          ];
        };

      # Platforms that get a formatter and a dev shell, independent of any host.
      platforms = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      eachPlatform = lib.genAttrs platforms;
    in
    {
      # One macOS system configuration per host.
      #
      # `darwin-rebuild switch --flake .` looks up `darwinConfigurations.<hostname>` using this Mac's LocalHostName.
      # Use `--flake .#<name>` to pick another one explicitly.
      darwinConfigurations = lib.mapAttrs mkHost (lib.genAttrs hosts loadSettings);

      # The formatter that `nix fmt` runs.
      #
      # nixfmt is the official Nix formatter, the one nixpkgs itself uses.
      # nixfmt-tree wraps it in treefmt, so a bare `nix fmt` formats every .nix file in the repo.
      # Plain nixfmt expects file arguments instead.
      formatter = eachPlatform (platform: nixpkgs.legacyPackages.${platform}.nixfmt-tree);

      # The shell that `nix develop` enters, with tools for working on this repo.
      # They are available only inside the shell, not installed system-wide.
      devShells = eachPlatform (
        platform:
        let
          pkgs = nixpkgs.legacyPackages.${platform};
        in
        {
          default = pkgs.mkShellNoCC {
            packages = with pkgs; [
              nixd # Nix language server, for editor completion and diagnostics
              nixfmt # The formatter nixd runs when the editor formats a file
              nvd # Shows package changes between two system generations
              nix-output-monitor # `nom`, a readable progress view for builds
            ];
          };
        }
      );
    };
}
