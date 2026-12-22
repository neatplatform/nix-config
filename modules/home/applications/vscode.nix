## Visual Studio Code installation, extensions, and user settings.
##

{ lib, pkgs, ... }:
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
        # AI
        anthropic.claude-code

        # Languages
        golang.go
        ms-python.python
        rust-lang.rust-analyzer
        drblury.protobuf-vsc
        jnoortheen.nix-ide

        # Infrastructure and CI
        hashicorp.hcl
        hashicorp.terraform
        github.vscode-github-actions
      ];

      # Written to ~/Library/Application Support/Code/User/settings.json
      userSettings = {
        "editor.tabSize" = 2;
        "editor.formatOnSave" = true;
        "explorer.confirmDelete" = false;
        "explorer.confirmDragAndDrop" = false;
        "terminal.integrated.defaultProfile.osx" = "zsh";
        "terminal.integrated.shellIntegration.history" = 10000;

        # Claude Code extension
        "claudeCode.newLook" = true;
        "claudeCode.hideOnboarding" = true;

        # Go extension
        "go.toolsManagement.autoUpdate" = true;

        # Nix IDE extension
        "nix.enableLanguageServer" = true;
        "nix.serverPath" = lib.getExe pkgs.nixd;
        "nix.serverSettings".nixd.formatting.command = [ (lib.getExe pkgs.nixfmt) ];
      };
    };
  };
}
