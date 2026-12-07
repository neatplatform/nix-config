## Shared nix-darwin configuration, reusable across hosts.
##
## Each host imports this directory from hosts/<hostname>/default.nix
## and adds only what is specific to that machine (SSH keys, apps, etc.).
##

{
  imports = [
    ./nix.nix
    ./system.nix
    ./security.nix
    ./networking.nix
    ./services.nix
    ./users.nix
    ./environment.nix
    ./homebrew.nix
    ./home-manager.nix
  ];
}
