{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/zsh.html
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = "bira";

      plugins = [
        "sudo"
        "git"
        "podman"
        "kubectl"
        "helm"
        "vault"
        "aws"
        "gcloud"
        "azure"
      ];

      extraConfig = ''
        # Disable automatic updates oh-my-zsh is now managed by Nix.
        zstyle ':omz:update' mode disabled
      '';
    };
  };
}
