## Nix and nixpkgs settings.
##

{ inputs, settings, ... }:
{
  nix = {
    # Whether nix-darwin manages the Nix installation: the nix-daemon service,
    # /etc/nix/nix.conf, and every nix.* option (nix.settings, nix.gc, nix.optimise, etc.).
    #
    # true:  For Nix installed with the official (upstream) installer.
    #        nix-darwin owns the daemon and nix.conf, so all Nix settings live in this flake.
    #
    # false: For Nix installed with the Determinate Systems installer (Determinate Nix).
    #        Determinate runs its own daemon (determinate-nixd) and owns /etc/nix/nix.conf,
    #        so nix-darwin must not touch it and the nix.* options have no effect.
    #        Settings then go in /etc/nix/nix.custom.conf, managed via
    #        Determinate's nix-darwin module or environment.etc."nix/nix.custom.conf".
    #
    # We use true so that this flake is the single source of truth for Nix itself:
    #
    #   - Nix's configurations are declared, versioned, and reproducible seamlessly.
    #   - It is the same upstream Nix used on NixOS and Linux, configured the same way.
    #   - One tool manages Nix instead of two that have to stay out of each other's way.
    #
    # Surviving macOS upgrades used to be the main reason to choose Determinate instead.
    # An upgrade could reset /etc/zshrc and /etc/bashrc,
    # dropping the hook that puts Nix on PATH, and break the /nix volume mount.
    # Newer versions of the official installer survive macOS upgrades,
    # and nix-darwin rewrites the /etc files it owns on the next `darwin-rebuild switch`.
    #
    # See https://nix-darwin.github.io/nix-darwin/manual/#opt-nix.enable
    enable = true;

    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ]; # Enable the `nix` CLI and flakes
      trusted-users = [
        "root"
        settings.username
      ]; # Users allowed to set substituters and other privileged options
      keep-outputs = true; # GC keeps build outputs of live derivations (keeps dev shells cached)
      keep-derivations = true; # GC keeps .drv files of live outputs (needed for nix-direnv and rebuilds)
      warn-dirty = false; # Do not warn when the flake's Git tree has uncommitted changes
      max-jobs = "auto"; # Run as many parallel builds as there are CPU cores
    };

    gc = {
      automatic = true; # Run garbage collection on a launchd schedule
      interval = {
        Weekday = 0;
        Hour = 4;
        Minute = 0;
      }; # Every Sunday at 04:00
      options = "--delete-older-than 30d"; # Delete generations older than 30 days
    };

    # Hard-links identical files in the store on a schedule.
    # Use this instead of settings.auto-optimise-store, which can corrupt the store on macOS.
    optimise.automatic = true;

    # Point the `nixpkgs` flake registry entry at the nixpkgs revision pinned in flake.lock,
    # so ad-hoc commands like `nix shell nixpkgs#jq` or `nix run nixpkgs#hello` use the same commit.
    registry.nixpkgs.flake = inputs.nixpkgs;

    # Disables legacy nix-channel so flake.lock is the only source of nixpkgs.
    channel.enable = false;
  };

  nixpkgs = {
    hostPlatform = settings.platform;
    config.allowUnfree = true; # Allow packages with non-free licenses (some fonts, VS Code, etc.)
  };
}
