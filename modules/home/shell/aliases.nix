{ config, ... }:
{
  # Command shortcuts added to every shell Home Manager manages.
  # A shell not managed by Home Manager will not see them.
  # Tool-specific aliases live next to the tool's config (e.g., git.nix, cli.nix).
  home.shellAliases =
    let
      # Absolute path to the flake, so the Nix aliases work from any directory.
      # It must match where the repo is cloned; update it if the repo moves.
      flake = "${config.home.homeDirectory}/src/github.com/neatplatform/nix-config";
    in
    {
      # macOS
      lock = "pmset displaysleepnow";
      cleands = "find . -type f -name .DS_Store -delete";
      showfiles = "defaults write com.apple.finder AppleShowAllFiles -bool true";
      hidefiles = "defaults write com.apple.finder AppleShowAllFiles -bool false";

      # Nix
      nfc = "nix flake check ${flake}"; # Evaluate and check the flake
      nfu = "nix flake update --flake ${flake}"; # Update all inputs in flake.lock
      drg = "darwin-rebuild --list-generations"; # List system generations
      drb = "darwin-rebuild build --flake ${flake}"; # Build without switching
      drs = "sudo darwin-rebuild switch --flake ${flake}"; # Build and switch
      drr = "sudo darwin-rebuild switch --rollback"; # Go back to the previous generation
      ngc = "sudo nix-collect-garbage --delete-older-than 30d"; # Delete old generations and unused store paths
    };
}
