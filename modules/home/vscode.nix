## Visual Studio Code installation, extensions, and user settings.
##

{ pkgs, ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/vscode.html
  programs.vscode = {
    enable = true;

    # Keep ~/.vscode/extensions writable, so extensions not packaged in nixpkgs
    # can still be installed from the Marketplace in the VS Code UI.
    mutableExtensionsDir = true;

    profiles.default = {
      # Let Nix own updates (via `nix flake update`) instead of VS Code.
      enableUpdateCheck = false;
      enableExtensionUpdateCheck = false;

      # https://search.nixos.org/packages?query=vscode-extensions
      extensions = with pkgs.vscode-extensions; [
        golang.go
        rust-lang.rust-analyzer
        ms-python.python
        hashicorp.hcl
        redhat.vscode-yaml
        github.vscode-github-actions
        anthropic.claude-code
      ];

      # Written to ~/Library/Application Support/Code/User/settings.json
      userSettings = {
        "editor.tabSize" = 2;
        "editor.formatOnSave" = true;
        "explorer.confirmDelete" = false;
        "explorer.confirmDragAndDrop" = false;
        "terminal.integrated.defaultProfile.osx" = "zsh";
        "terminal.integrated.shellIntegration.history" = 10000;

        "yaml.disableSchemaDetection" = [
          "**/.github/workflows/*.yml"
          "**/.github/workflows/*.yaml"
        ];

        "go.toolsManagement.autoUpdate" = true;

        "claudeCode.newLook" = true;
        "claudeCode.hideOnboarding" = true;
      };
    };
  };
}
