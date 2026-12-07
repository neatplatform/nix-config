{ pkgs, ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/fish.html
  programs.fish = {
    enable = true;

    # Home Manager has no oh-my-fish module, since OMF installs and updates packages at runtime.
    # Instead, the standard Nix approach is to declaratively load individual OMF plugins and themes.
    # Home Manager links each one's functions, conf.d, and completions.

    # https://search.nixos.org/packages?query=fishPlugins
    plugins = [
      {
        name = "bobthefish";
        src = pkgs.fishPlugins.bobthefish.src;
      }
    ];

    # Commands run at the start of every interactive fish session.
    # To list the theme settings in your current shell: run: set -g
    interactiveShellInit = ''
      set -g theme_color_scheme dark
      set -g theme_nerd_fonts yes
      set -g theme_powerline_fonts no
      set -g theme_display_date no
      set -g theme_display_cmd_duration no
      set -g theme_display_user no
      set -g theme_display_k8s_context yes
      set -g theme_display_k8s_namespace yes
      set -g theme_show_exit_status yes
    '';
  };
}
