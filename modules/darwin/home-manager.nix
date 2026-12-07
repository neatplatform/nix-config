## Runs Home Manager as part of nix-darwin, not as a separate home-manager command.
##
## It adds the `home-manager.users.<name>` option, so the system and user environment
## configurations are applied together, from the same pinned nixpkgs.
##
## Each hosts/<hostname>/default.nix sets `home-manager.users.<username>` to its own home.nix,
## which imports the shared user modules from modules/home.
##
## https://nix-community.github.io/home-manager/installation/nix-darwin.html
## https://nix-community.github.io/home-manager/options/nix-darwin/home-manager.html
##

{ inputs, settings, ... }:
{
  imports = [ inputs.home-manager.darwinModules.home-manager ];

  home-manager = {
    useGlobalPkgs = true; # Share nixpkgs with the system
    useUserPackages = true; # Install into /etc/profiles
    backupFileExtension = "nix-backup"; # The extension for existing dotfiles backups

    # Makes these values available to every Home Manager module, as specialArgs does for nix-darwin.
    extraSpecialArgs = {
      inherit inputs settings;
    };
  };
}
