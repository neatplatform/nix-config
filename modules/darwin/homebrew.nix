## Homebrew, managed in two layers:
##
##   - nix-homebrew installs brew itself and pins its taps.
##   - nix-darwin's homebrew module decides which formulae, casks, and App Store apps brew installs.
##
## Only the shared setup lives here.
## The apps each host installs (homebrew.casks, homebrew.masApps, etc.) go in hosts/<hostname>/default.nix.
##

{
  config,
  inputs,
  settings,
  ...
}:
{
  # Adds nix-homebrew options to the system.
  # Without it, nix-darwin cannot install Homebrew or wire up the tap inputs.
  imports = [ inputs.nix-homebrew.darwinModules.nix-homebrew ];

  # nix-homebrew installs Homebrew itself, so brew and its taps are pinned by flake.lock.
  # It only provides the `brew` binary and taps.
  # The `homebrew` module below installs formulae, casks, and App Store apps.
  #
  # See https://github.com/zhaofengli/nix-homebrew
  nix-homebrew = {
    enable = true;
    user = settings.username;
    enableRosetta = true; # Also install Intel brew under /usr/local
    autoMigrate = true; # Adopt an existing Homebrew installation
    mutableTaps = false; # Taps come only from flake inputs, so `brew tap` is disabled

    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
      "hashicorp/homebrew-tap" = inputs.homebrew-hashicorp;
    };
  };

  # nix-darwin's homebrew module decides what Homebrew installs.
  # It generates a Brewfile from the lists below and runs `brew bundle` against it.
  #
  # Prefer nixpkgs for CLI tools and use Homebrew only for GUI apps (casks),
  # App Store apps (mas), and formulae that are broken or missing in nixpkgs.
  homebrew = {
    enable = true;

    # Must match nix-homebrew's taps when mutableTaps = false.
    taps = builtins.attrNames config.nix-homebrew.taps;

    onActivation = {
      autoUpdate = false; # Taps are pinned by flake.lock; run `nix flake update` to bump them
      upgrade = false; # Do not upgrade installed packages, so repeated switches are idempotent
      cleanup = "zap"; # Uninstall anything not listed here, including casks' app data
    };

    global = {
      brewfile = true; # Make a plain `brew bundle` use the nix-generated Brewfile
      autoUpdate = false; # Stop manual brew commands from auto-updating the pinned taps
    };

    caskArgs = {
      appdir = "/Applications";
    };

    brews = [
      "mas" # Mac App Store CLI, which `brew bundle` uses to install Mac App Store apps
    ];
  };

  environment = {
    systemPath = [
      "${config.homebrew.prefix}/bin" # Homebrew binaries (Nix tools win when both provide the same command)
    ];

    variables = {
      HOMEBREW_NO_ANALYTICS = "1"; # Do not send anonymous usage analytics to Homebrew
      HOMEBREW_NO_ENV_HINTS = "1"; # Do not print hints about Homebrew environment variables
      HOMEBREW_NO_INSECURE_REDIRECT = "1"; # Refuse downloads that redirect from HTTPS to HTTP
    };
  };
}
