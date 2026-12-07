{ pkgs, ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/tmux.html
  programs.tmux = {
    enable = true;
    mouse = true;
    clock24 = true;
    keyMode = "vi"; # Use vi keybindings in copy mode
    terminal = "tmux-256color"; # Set $TERM inside tmux for 256-color support
    escapeTime = 0; # No delay after Esc (snappy Vim mode switching)
    historyLimit = 10000; # Scrollback lines kept per pane

    # https://search.nixos.org/packages?query=tmuxPlugins
    plugins = with pkgs.tmuxPlugins; [
      yank # Copy to system clipboard from copy mode
      resurrect # Save/restore sessions across restarts

      {
        plugin = continuum; # Auto-save sessions and restore on tmux start
        extraConfig = ''
          set -g @continuum-restore 'on'
          set -g @continuum-save-interval '20'
        '';
      }
    ];

    extraConfig = ''
      set -ag terminal-overrides ",*:RGB"  # Enable 24-bit true color in the outer terminal
      set -g renumber-windows on           # Renumber windows when one is closed so there are no gaps
    '';
  };
}
