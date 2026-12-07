## Security settings.
##

{
  security = {
    # PAM rules controls how sudo authenticates.
    pam.services.sudo_local = {
      enable = true;
      touchIdAuth = true; # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.touchIdAuth
      watchIdAuth = true; # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.watchIdAuth
      reattach = true; # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.reattach
    };

    # sudoers rules controls how sudo behaves.
    sudo.extraConfig = ''
      Defaults timestamp_timeout=10
      Defaults timestamp_type=tty
      Defaults passwd_tries=3
    '';
  };
}
