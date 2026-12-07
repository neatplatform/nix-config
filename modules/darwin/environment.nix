## The system-wide environment that every user on this machine shares.
##

{ pkgs, ... }:
{
  fonts.packages = with pkgs; [
    nerd-fonts.hack
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono
  ];

  environment = {
    # Shells that are allowed as login shells.
    # nix-darwin adds their Nix store paths to /etc/shells.
    # macOS refuses a login shell that is not listed there.
    shells = with pkgs; [
      zsh
      fish
    ];

    # Extra package directories to link into /run/current-system/sw.
    # Only a few directories are linked by default, so add one here
    # when an installed tool's completions or data files are missing.
    #
    # The zsh and fish modules already link their own,
    # but they are listed here too as a safeguard.
    pathsToLink = [
      "/share/zsh" # zsh completions and functions (site-functions)
      "/share/fish" # fish completions, functions, and conf.d snippets
    ];

    # https://search.nixos.org/packages
    systemPackages = with pkgs; [
      # GNU utilities
      coreutils
      findutils
      gnugrep
      gnused
      gawk

      # Build tools
      gnumake
      cmake

      # Security
      gnupg

      # Editors
      vim

      # Networking & file transfer
      curl
      wget
      rsync

      # Monitoring
      htop

      # Archives
      gnutar
      zip
      unzip

      # Search
      fd
      ripgrep

      # Files
      eza
      tree

      # Data processing
      jq
      yq-go
    ];

    # Extra directories on the system-wide PATH for every user and shell.
    # nix-darwin places these after the Nix profile paths and before /usr/bin and /bin,
    # so list only directories that Nix does not already add.
    systemPath = [ ];

    # Exported from /etc/zshenv, /etc/bashrc, and fish's system config,
    # so every user, root under sudo, and SSH sessions get them.
    # Apps launched from the Dock or Finder do not see them.
    variables = { };
  };

  # System-level shell setup.
  # User-level settings are configured in Home Manager.
  programs = {
    zsh.enable = true; # Set up /etc/zshrc
    fish.enable = true; # Set up /etc/fish
  };
}
