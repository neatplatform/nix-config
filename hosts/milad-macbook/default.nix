## nix-darwin configuration for this host.
##
## The shared configuration comes from modules/darwin.
## Only what is specific to this machine belongs here.
##

{ settings, ... }:
{
  imports = [ ../../modules/darwin ];

  # The user environment (Home Manager) for this host.
  home-manager.users.${settings.username} = import ./home.nix;

  # Authorized keys for SSH into this machine (see modules/darwin/users.nix).
  users.users.${settings.username}.openssh.authorizedKeys.keys = [ ];

  # Homebrew packages for this host.
  # The shared Homebrew setup (taps, cleanup, etc.) is in modules/darwin/homebrew.nix.
  homebrew = {
    # Formulae for tools that cannot be installed with nixpkgs.
    brews = [
      # AI
      "hermes-agent" # Hermes CLI
    ];

    # Casks for apps that cannot be installed with nix.
    casks = [
      # Security
      "1password"

      # Browsers
      "firefox"
      "thebrowsercompany-dia"

      # Files/Documents
      "google-drive"
      "adobe-acrobat-reader"

      # Communication
      "slack"
      "discord"
      "telegram"
      "whatsapp"

      # Productivity
      "obsidian"

      # AI
      "hermes-desktop" # Hermes desktop app
      "claude" # Claude desktop app
      "claude-code" # Claude Code CLI

      # Media
      "spotify"

      # Virtualization
      "utm"
    ];

    # Mac App Store apps, keyed by name with their App Store ID (find IDs with `mas search <name>`).
    # Sign in to the App Store app before switching, or these installs fail.
    # Cleanup never touches App Store apps, so removing an entry here does not uninstall the app.
    masApps = {
      "Apple Developer" = 640199958;
      "iMovie" = 408981434;
      "GarageBand" = 682658836;
      "Microsoft To Do" = 1274495053;
      "Fotor: AI Photo Editor, Design" = 503039729;
    };
  };
}
