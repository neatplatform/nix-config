## Common command-line tools that do not need a module of their own.
##

{
  home.shellAliases = {
    ls = "eza -lah --git --group-directories-first --icons=never";
    lt = "eza --tree --level=2 --group-directories-first --icons=never";
  };

  programs = {
    # https://nix-community.github.io/home-manager/options/home-manager/programs/direnv.html
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/fd.html
    fd = {
      enable = true;
      hidden = true;

      ignores = [
        ".git/"
        "node_modules/"
      ];
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/ripgrep.html
    ripgrep = {
      enable = true;

      arguments = [
        "--smart-case"
        "--hidden"
        "--glob=!.git"
        "--glob=!node_modules"
      ];
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/eza.html
    eza = {
      enable = true;
      git = true;
      colors = "auto";
      icons = "auto";
    };

    # GitHub CLI
    # https://nix-community.github.io/home-manager/options/home-manager/programs/gh.html
    gh = {
      enable = true;

      settings = {
        git_protocol = "ssh";
        editor = "vim";
        prompt = "enabled";
        spinner = "enabled";
      };
    };
  };
}
