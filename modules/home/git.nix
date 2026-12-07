## Git client configuration.
##
## The user identity and signing key are host-specific,
## and come from settings.git in hosts/<hostname>/settings.nix.
##

{ settings, ... }:
{
  home.shellAliases = {
    gs = "git s";
    gl = "git l";
    gd = "git d";
    gds = "git ds";
    gb = "git b";
    gbd = "git bd";
    gc = "git c";
    gcb = "git cb";
    gcm = "git cm";
    gll = "git ll";
    gp = "git p";
    gpf = "git pf";
  };

  programs = {
    # https://nix-community.github.io/home-manager/options/home-manager/programs/git.html
    git = {
      enable = true;
      lfs.enable = true;

      settings = {
        user = {
          name = settings.git.name;
          email = settings.git.email; # Must match the email on the signing key
        };

        core = {
          editor = "vim";
          autocrlf = "input"; # Convert CRLF to LF on commit, never the other way
          whitespace = "trailing-space,space-before-tab"; # Whitespace problems to flag in diffs
          fsmonitor = false; # Enable to use the built-in file watcher to speed up status in large repos
          untrackedCache = false; # Enable to cache untracked files to speed up status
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
          default = "simple"; # Push current branch only to its same-named upstream
          autoSetupRemote = false; # Enable to auto-set upstream on first push (no --set-upstream needed)
          followTags = false; # Enable to also push annotated tags reachable from pushed commits
        };

        pull = {
          rebase = true;
        };

        fetch = {
          all = true; # Fetch from all remotes
          prune = false; # Enable to delete remote-tracking branches that no longer exist on the remote
          pruneTags = false; # Enable to delete local tags that no longer exist on the remote
        };

        rebase = {
          autoStash = true; # Stash uncommitted changes before rebase and restore them after
          autoSquash = false; # Enable to auto-apply fixup!/squash! commits in interactive rebase
          updateRefs = false; # Enable to auto-update stacked branches pointing to rebased commits
        };

        merge = {
          conflictStyle = "zdiff3";
        };

        diff = {
          renames = true; # Detect renamed files
          mnemonicPrefix = true; # Use i/ w/ c/ prefixes instead of a/ b/
          algorithm = "histogram"; # Produce cleaner diffs for reordered or refactored code
          colorMoved = "default"; # Color moved lines differently from added/removed lines
        };

        commit.verbose = true; # Show the diff in the editor when writing the commit message
        branch.sort = "-committerdate"; # List most recently updated branches first
        tag.sort = "version:refname"; # Sort tags as versions (v1.10 after v1.9)
        help.autocorrect = "prompt"; # Suggest and confirm the intended command on typos

        alias = {
          s = "status --short --branch";
          l = "log --oneline --graph --decorate";
          d = "diff";
          ds = "diff --staged";
          b = "branch";
          bd = "branch -D";
          c = "checkout";
          cb = "checkout -b";
          cm = "commit -m";
          ll = "pull";
          p = "push";
          pf = "push -f";
          main = "checkout main"; # Switch to the main branch
          undo = "reset HEAD~1"; # Drop the last commit, keep its changes unstaged
          uncommit = "reset --soft HEAD~1"; # Drop the last commit, keep its changes staged
          unstage = "reset"; # Unstage everything, or only the paths given
          fold = "commit --amend --no-edit"; # Add staged changes to the last commit, keep its message
          sync = "!git fetch origin main && git rebase origin/main"; # Fetch the latest main and rebase the current branch onto it
        };
      };

      signing = {
        format = "openpgp";
        key = settings.git.signingKey; # gpg --list-secret-keys --keyid-format long
        signByDefault = true; # Sign commits and tags
      };

      ignores = [
        ".DS_Store"
        "Thumbs.db"
        ".direnv/"
        ".idea/"
        ".vscode/"
      ];
    };
  };
}
