## System services run by launchd.
##

{ config, settings, ... }:
let
  username = settings.username;
in
{
  # Evaluation-time checks; printed during the build without failing it.
  warnings = map (w: w.message) (
    builtins.filter (w: w.condition) [
      {
        condition =
          config.services.openssh.enable && config.users.users.${username}.openssh.authorizedKeys.keys == [ ];
        message = "services.openssh is enabled with password auth off, but no authorized keys are declared for ${username}.";
      }
    ]
  );

  # Enable the built-in OpenSSH server (System Settings → Remote Login).
  services.openssh = {
    enable = true;

    # Block root login.
    # Turn off password and keyboard-interactive auth, so only SSH keys work.
    # Restrict remote login to the primary user only.
    extraConfig = ''
      PermitRootLogin no
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      AllowUsers ${username}
    '';
  };
}
