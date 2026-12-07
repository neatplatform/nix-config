## The primary user account setup: home directory, login shell, and SSH keys.
##

{ pkgs, settings, ... }:
{
  users.users.${settings.username} = {
    name = settings.username;
    home = settings.homePath;
    shell = pkgs.fish;

    # Authorized keys belong in the system config, not Home Manager.
    # nix-darwin writes them to /etc/ssh/nix_authorized_keys.d/%u,
    # which sshd reads alongside ~/.ssh/authorized_keys.
    #
    # Home Manager's programs.ssh only manages the client:
    # ~/.ssh/config, host aliases, identity files and the agent.
    #
    # NOTE: Only list keys shared by every host here.
    # Add per-host keys in hosts/<hostname>/default.nix.
    # The module system merges both lists.
    openssh.authorizedKeys.keys = [ ];
  };
}
