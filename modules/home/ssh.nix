## SSH client configuration (~/.ssh/config).
##
## The SSH server is set up in modules/darwin/services.nix,
## and its authorized keys in hosts/<hostname>/default.nix.
##

{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/ssh.html
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false; # Do not add Home Manager's built-in defaults.

    settings = {
      "*" = {
        AddKeysToAgent = "yes"; # Keep key unlocked in ssh-agent after first use, so passphrase is asked once
        UseKeychain = "yes"; # Save passphrase in macOS Keychain, so key unlocks without prompt after reboot
        IdentitiesOnly = true; # Offer only IdentityFile to servers (avoids auth-failure limits, wrong account, leaking keys)
        IdentityFile = "~/.ssh/id_ed25519"; # Single key per device
        ServerAliveInterval = 60; # Send keepalive every 60s to prevent idle drops
        ServerAliveCountMax = 3; # Disconnect after 3 missed keepalives (~3 min)
        HashKnownHosts = true; # Hash hostnames in known_hosts for privacy
        StrictHostKeyChecking = "accept-new"; # Trust new hosts automatically, refuse changed keys
        UpdateHostKeys = true; # Pick up rotated host keys from servers
        ForwardAgent = false; # Never expose local agent to remote hosts
        ControlMaster = "auto"; # Reuse one connection for repeated sessions
        ControlPath = "~/.ssh/control-%C"; # Socket path for shared connections
        ControlPersist = "10m"; # Keep shared connection open 10m after last use
        IgnoreUnknown = "UseKeychain"; # Let non-Apple OpenSSH builds skip the Apple-only UseKeychain
      };

      # SSH over HTTPS (port 443) for GitHub, for networks that block port 22.
      # https://docs.github.com/en/authentication/troubleshooting-ssh/using-ssh-over-the-https-port
      "github.com" = {
        "Hostname" = "ssh.github.com";
        "Port" = 443;
        "User" = "git";
        IdentitiesOnly = true;
      };
    };
  };
}
