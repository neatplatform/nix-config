## The user environment: session variables, PATH, dotfiles, activation scripts, and XDG directories.
##

{ lib, ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/home.html
  home = {
    # Environment variables exported in every login session.
    # A shell not managed by Home Manager will not see them.
    sessionVariables = {
      PAGER = "less"; # Pager used by man, git, and other tools
      EDITOR = "vim"; # Editor opened by git commit and other tools
      LANG = "en_US.UTF-8"; # Locale for tools, so non-ASCII text shows correctly
    };

    # Directories added to PATH in every login session.
    # A shell not managed by Home Manager will not see them.
    sessionPath = [
      "$HOME/.local/bin" # User-installed scripts and tools (pipx, uv, etc.)
      "$HOME/.cargo/bin" # Binaries installed by cargo install
      "$HOME/go/bin" # Binaries installed by go install
    ];

    # Files to link into the home directory (dotfiles).
    # Use it only for tools that have no programs.<name> module.
    file = { };

    # Shell scripts run on every switch, keyed by any name.
    # Scripts must be idempotent and must respect dry runs:
    # prefix commands with `run`, which skips them under --dry-run.
    # Pass $VERBOSE_ARG to commands that take --verbose.
    #
    # Scripts are ordered as a DAG (dependency graph), not by position:
    #
    #   - entryAfter  [ "x" ]  runs this script after step x
    #   - entryBefore [ "x" ]  runs this script before step x
    #
    # Built-in steps to order against:
    #
    #   - checkLinkTargets   Checks that linking will not overwrite unmanaged files
    #   - writeBoundary      Marker: nothing before it may change $HOME; anything after it may
    #   - linkGeneration     Links home.file and xdg.configFile into place
    #   - onFilesChange      Runs onChange hooks for files that changed
    #   - installPackages    Installs home.packages into the profile
    #   - setupLaunchAgents  macOS only: loads launchd.agents
    #
    # Scripts that change $HOME usually go after "writeBoundary".
    activation = {
      createDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        run mkdir -p $VERBOSE_ARG "$HOME/src/github.com"
      '';
    };
  };

  # XDG Base Directory spec: standard per-user locations for config (~/.config),
  # data (~/.local/share), state (~/.local/state), and cache (~/.cache) files.
  #
  # https://nix-community.github.io/home-manager/options/home-manager/xdg.html
  xdg = {
    enable = true;

    # Files to link into ~/.config, keyed by path relative to it.
    # Use it only for tools that have no programs.<name> module.
    configFile = {
      # Terminal.app profiles. They are only linked, not imported.
      # To import one: open ~/.config/terminal/<name>.terminal
      "terminal".source = ./terminal;
    };
  };
}
