## Shared Home Manager configuration, reusable across hosts.
##
## Each host imports this directory from hosts/<hostname>/home.nix
## and adds only what is specific to that machine (packages, etc.).
##
## https://nix-community.github.io/home-manager/options/home-manager/index.html
##

{ lib, settings, ... }:
{
  imports = [
    ./applications
    ./environment.nix
    ./shell
    ./cli.nix
    ./ssh.nix
    ./git.nix
  ];

  # https://nix-community.github.io/home-manager/options/home-manager/home.html
  home = {
    username = settings.username;
    homeDirectory = settings.homePath;

    # Required. The Home Manager release this configuration was first written against.
    # It is NOT the Home Manager version in use; that comes from flake.lock.
    #
    # When a release changes a default in a way that would break existing state,
    # modules check this value and keep the old behavior,
    # so upgrading Home Manager never breaks existing state.
    #
    # Set it once, to the latest release at first install, and do not bump it when you upgrade.
    # Raising it may need manual steps such as converting data or moving files,
    # so change it only on purpose, after reading the release notes for each version in between.
    #
    # A host first installed with a newer release can set its own value in its home.nix.
    #
    # mkDefault gives this value a lower priority,
    # so a plain assignment in a host overrides it without an error.
    #
    # See https://nix-community.github.io/home-manager/options/home-manager/home.html#opt-home.stateVersion
    stateVersion = lib.mkDefault "26.11";
  };
}
