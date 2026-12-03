{ config, lib, pkgs, settings, ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/index.html

  # https://nix-community.github.io/home-manager/options/home-manager/home.html
  home = {
    username = settings.username;
    homeDirectory = "/Users/${settings.username}";

    # Required. The Home Manager release this configuration was first written against.
    # It is NOT the Home Manager version in use; that comes from flake.lock.
    #
    # When a release changes a default in a way that would break existing state,
    # modules check this value and keep the old behavior,
    # so upgrading Home Manager never breaks existing state.
    #
    # Set it once, to the latest release at first install, and do not bump it when you upgrade.
    # Raising it may need manual steps such as converting data or moving files,
    # so change it only on purpose, after reading the release notes for each version in between.
    stateVersion = "26.11";

    # https://search.nixos.org/packages
    packages = with pkgs; [
      age sops                                      # Security
      go rustup python3 nodejs                      # Programming languages
      shellcheck shfmt                              # Shell
      opentofu                                      # Infrastructure
      postgresql sqlite usql                        # Database
      awscli2 google-cloud-sdk azure-cli            # Cloud
      podman podman-compose                         # Container
      kubectl kubernetes-helm k9s kind              # Kubernetes
      terraform packer consul nomad vault boundary  # HashiCorp
      opencode                                      # AI
    ];

    # Environment variables exported in every login session.
    # A shell not managed by Home Manager will not see them.
    sessionVariables = {
      PAGER  = "less";         # Pager used by man, git, and other tools
      EDITOR = "vim";          # Editor opened by git commit and other tools
      LANG   = "en_US.UTF-8";  # Locale for tools, so non-ASCII text shows correctly
    };

    # Directories added to PATH in every login session.
    # A shell not managed by Home Manager will not see them.
    sessionPath = [
      "$HOME/.local/bin"  # User-installed scripts and tools (pipx, uv, etc.)
      "$HOME/.cargo/bin"  # Binaries installed by cargo install
      "$HOME/go/bin"      # Binaries installed by go install
    ];

    # Command shortcuts added to every shell Home Manager manages.
    # A shell not managed by Home Manager will not see them.
    shellAliases =
      let
        flake = "${config.home.homeDirectory}/src/github.com/neatplatform/nix-config";
      in {
        # macOS
        lock      = "pmset displaysleepnow";
        cleands   = "find . -type f -name .DS_Store -delete";
        showfiles = "defaults write com.apple.finder AppleShowAllFiles -bool true";
        hidefiles = "defaults write com.apple.finder AppleShowAllFiles -bool false";

        # File listing
        ls = "eza -lah --git --group-directories-first";
        lt = "eza --tree --level=2";

        # Nix
        nfc = "nix flake check ${flake}";                          # Evaluate and check the flake
        nfu = "nix flake update --flake ${flake}";                 # Update all inputs in flake.lock
        drg = "darwin-rebuild --list-generations";                 # List system generations
        drb = "darwin-rebuild build --flake ${flake}";             # Build without switching
        drs = "sudo darwin-rebuild switch --flake ${flake}";       # Build and switch
        drr = "sudo darwin-rebuild switch --rollback";             # Go back to the previous generation
        ngc = "sudo nix-collect-garbage --delete-older-than 30d";  # Delete old generations and unused store paths

        # Git
        # Shortcuts for the git aliases declared in programs.git.settings.alias
        gs  = "git s";
        gl  = "git l";
        gd  = "git d";
        gds = "git ds";
        gb  = "git b";
        gbd = "git bd";
        gc  = "git c";
        gcb = "git cb";
        gcm = "git cm";
        gll = "git ll";
        gp  = "git p";
        gpf = "git pf";
      };

    # Files to link into the home directory (dotfiles).
    # Use it only for tools that have no programs.<name> module.
    file = {};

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
    configFile = {};
  };

  # https://nix-community.github.io/home-manager/options/home-manager/programs/index.html
  programs = {
    # https://nix-community.github.io/home-manager/options/home-manager/programs/ssh.html
    ssh = {
      enable              = true;
      enableDefaultConfig = false;  # Do not add Home Manager's built-in defaults.

      settings = {
        "*" = {
          AddKeysToAgent        = "yes";                # Keep key unlocked in ssh-agent after first use, so passphrase is asked once
          UseKeychain           = "yes";                # Save passphrase in macOS Keychain, so key unlocks without prompt after reboot
          IdentitiesOnly        = true;                 # Offer only IdentityFile to servers (avoids auth-failure limits, wrong account, leaking keys)
          IdentityFile          = "~/.ssh/id_ed25519";  # Single key per device
          ServerAliveInterval   = 60;                   # Send keepalive every 60s to prevent idle drops
          ServerAliveCountMax   = 3;                    # Disconnect after 3 missed keepalives (~3 min)
          HashKnownHosts        = true;                 # Hash hostnames in known_hosts for privacy
          StrictHostKeyChecking = "accept-new";         # Trust new hosts automatically, refuse changed keys
          UpdateHostKeys        = true;                 # Pick up rotated host keys from servers
          ForwardAgent          = false;                # Never expose local agent to remote hosts
          ControlMaster         = "auto";               # Reuse one connection for repeated sessions
          ControlPath           = "~/.ssh/control-%C";  # Socket path for shared connections
          ControlPersist        = "10m";                # Keep shared connection open 10m after last use
          IgnoreUnknown         = "UseKeychain";        # Let non-Apple OpenSSH builds skip the Apple-only UseKeychain
        };

        # SSH over HTTPS (port 443) for GitHub, for networks that block port 22.
        # https://docs.github.com/en/authentication/troubleshooting-ssh/using-ssh-over-the-https-port
        "github.com" = {
          "Hostname"     = "ssh.github.com";
          "Port"         = 443;
          "User"         = "git";
          IdentitiesOnly = true;
        };
      };
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/zsh.html
    zsh = {
      enable                    = true;
      enableCompletion          = true;
      autosuggestion.enable     = true;
      syntaxHighlighting.enable = true;

      oh-my-zsh = {
        enable = true;
        theme  = "bira";

        plugins = [
          "sudo" "git"
          "podman" "kubectl" "helm" "vault"
          "aws" "gcloud" "azure"
        ];

        extraConfig = ''
          # Disable automatic updates oh-my-zsh is now managed by Nix.
          zstyle ':omz:update' mode disabled
        '';
      };
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/fish.html
    fish = {
      enable = true;

      # Home Manager has no oh-my-fish module, since OMF installs and updates packages at runtime.
      # Instead, the standard Nix approach is to declaratively load individual OMF plugins and themes.
      # Home Manager links each one's functions, conf.d, and completions.

      # https://search.nixos.org/packages?query=fishPlugins
      plugins = [
        { name = "bobthefish"; src = pkgs.fishPlugins.bobthefish.src; }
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

    # https://nix-community.github.io/home-manager/options/home-manager/programs/tmux.html
    tmux = {
      enable       = true;
      mouse        = true;
      clock24      = true;
      keyMode      = "vi";             # Use vi keybindings in copy mode
      terminal     = "tmux-256color";  # Set $TERM inside tmux for 256-color support
      escapeTime   = 0;                # No delay after Esc (snappy Vim mode switching)
      historyLimit = 10000;            # Scrollback lines kept per pane

      # https://search.nixos.org/packages?query=tmuxPlugins
      plugins = with pkgs.tmuxPlugins; [
        yank       # Copy to system clipboard from copy mode
        resurrect  # Save/restore sessions across restarts

        {
          plugin = continuum;  # Auto-save sessions and restore on tmux start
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

    # https://nix-community.github.io/home-manager/options/home-manager/programs/direnv.html
    direnv = {
      enable            = true;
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
      git    = true;
      colors = "auto";
      icons  = "auto";
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/git.html
    git = {
      enable     = true;
      lfs.enable = true;

      settings = {
        user = {
          name  = settings.git.name;
          email = settings.git.email;  # Must match the email on the signing key
        };

        core = {
          editor         = "vim";
          autocrlf       = "input";                            # Convert CRLF to LF on commit, never the other way
          whitespace     = "trailing-space,space-before-tab";  # Whitespace problems to flag in diffs
          fsmonitor      = false;                              # Enable to use the built-in file watcher to speed up status in large repos
          untrackedCache = false;                              # Enable to cache untracked files to speed up status
        };

        color = {
          ui = "auto";
        };

        # Control the terminal program Git uses to display long command outputs.
        pager = {
          branch = false;
        };

        init.defaultBranch = "main";

        push = {
          default         = "simple";  # Push current branch only to its same-named upstream
          autoSetupRemote = false;     # Enable to auto-set upstream on first push (no --set-upstream needed)
          followTags      = false;     # Enable to also push annotated tags reachable from pushed commits
        };

        pull = {
          rebase = true;
        };

        fetch = {
          all       = true;   # Fetch from all remotes
          prune     = false;  # Enable to delete remote-tracking branches that no longer exist on the remote
          pruneTags = false;  # Enable to delete local tags that no longer exist on the remote
        };

        rebase = {
          autoStash  = true;   # Stash uncommitted changes before rebase and restore them after
          autoSquash = false;  # Enable to auto-apply fixup!/squash! commits in interactive rebase
          updateRefs = false;  # Enable to auto-update stacked branches pointing to rebased commits
        };

        merge = {
          conflictStyle = "zdiff3";
        };

        diff = {
          renames        = true;         # Detect renamed files
          mnemonicPrefix = true;         # Use i/ w/ c/ prefixes instead of a/ b/
          algorithm      = "histogram";  # Produce cleaner diffs for reordered or refactored code
          colorMoved     = "default";    # Color moved lines differently from added/removed lines
        };

        commit.verbose   = true;               # Show the diff in the editor when writing the commit message
        branch.sort      = "-committerdate";   # List most recently updated branches first
        tag.sort         = "version:refname";  # Sort tags as versions (v1.10 after v1.9)
        help.autocorrect = "prompt";           # Suggest and confirm the intended command on typos

        alias = {
          s        = "status --short --branch";
          l        = "log --oneline --graph --decorate";
          d        = "diff";
          ds       = "diff --staged";
          b        = "branch";
          bd       = "branch -D";
          c        = "checkout";
          cb       = "checkout -b";
          cm       = "commit -m";
          ll       = "pull";
          p        = "push";
          pf       = "push -f";
          main     = "checkout main";                                     # Switch to the main branch
          undo     = "reset HEAD~1";                                      # Drop the last commit, keep its changes unstaged
          uncommit = "reset --soft HEAD~1";                               # Drop the last commit, keep its changes staged
          unstage  = "reset";                                             # Unstage everything, or only the paths given
          fold     = "commit --amend --no-edit";                          # Add staged changes to the last commit, keep its message
          sync     = "!git fetch origin main && git rebase origin/main";  # Fetch the latest main and rebase the current branch onto it
        };
      };

      signing = {
        format        = "openpgp";
        key           = settings.git.signingKey;  # gpg --list-secret-keys --keyid-format long
        signByDefault = true;                     # Sign commits and tags
      };

      ignores = [
        ".DS_Store"
        "Thumbs.db"
        ".direnv/"
        ".idea/"
        ".vscode/"
      ];
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/gh.html
    gh = {
      enable = true;

      settings = {
        git_protocol = "ssh";
        editor       = "vim";
        prompt       = "enabled";
        spinner      = "enabled";
      };
    };

    # https://nix-community.github.io/home-manager/options/home-manager/programs/vscode.html
    vscode = {
      enable = true;

      # Keep ~/.vscode/extensions writable, so extensions not packaged in nixpkgs
      # can still be installed from the Marketplace in the VS Code UI.
      mutableExtensionsDir = true;

      profiles.default = {
        # Let Nix own updates (via `nix flake update`) instead of VS Code.
        enableUpdateCheck          = false;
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
          "editor.tabSize"                                = 2;
          "editor.formatOnSave"                           = true;
          "explorer.confirmDelete"                        = false;
          "explorer.confirmDragAndDrop"                   = false;
          "terminal.integrated.defaultProfile.osx"        = "zsh";
          "terminal.integrated.shellIntegration.history"  = 10000;
          "go.toolsManagement.autoUpdate"                 = true;
          "yaml.disableSchemaDetection" = [
            "**/.github/workflows/*.yml"
            "**/.github/workflows/*.yaml"
          ];
        };
      };
    };
  };
}
