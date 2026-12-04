{ config, lib, pkgs, inputs, settings, ... }:
let
  username       = settings.username;
  home           = "/Users/${username}";
  screenshotPath = "${home}/Pictures/Screenshots";
in {
  # https://nix-darwin.github.io/nix-darwin/manual

  # Evaluation-time checks; a failing assertion aborts the build with its message.
  assertions = [
    # Battery
    {
      assertion = builtins.isInt settings.sleep.battery.display && builtins.isInt settings.sleep.battery.computer
        && settings.sleep.battery.display >= 0 && settings.sleep.battery.computer >= 0;
      message = "settings.sleep.battery: display and computer must be non-negative integers (minutes).";
    }
    {
      # Skipped when the values are not integers, so the check above reports that instead of a type error.
      assertion = !builtins.isInt settings.sleep.battery.display || !builtins.isInt settings.sleep.battery.computer
        || settings.sleep.battery.computer == 0
        || (settings.sleep.battery.display != 0 && settings.sleep.battery.display <= settings.sleep.battery.computer);
      message = "settings.sleep.battery: display sleep must not be longer than computer sleep.";
    }

    # Charger
    {
      assertion = builtins.isInt settings.sleep.charger.display && builtins.isInt settings.sleep.charger.computer
        && settings.sleep.charger.display >= 0 && settings.sleep.charger.computer >= 0;
      message = "settings.sleep.charger: display and computer must be non-negative integers (minutes).";
    }
    {
      # Skipped when the values are not integers, so the check above reports that instead of a type error.
      assertion = !builtins.isInt settings.sleep.charger.display || !builtins.isInt settings.sleep.charger.computer
        || settings.sleep.charger.computer == 0
        || (settings.sleep.charger.display != 0 && settings.sleep.charger.display <= settings.sleep.charger.computer);
      message = "settings.sleep.charger: display sleep must not be longer than computer sleep.";
    }
  ];

  # Evaluation-time checks; printed during the build without failing it.
  warnings = map (w: w.message) (builtins.filter (w: w.condition) [
    {
      condition = config.services.openssh.enable && config.users.users.${username}.openssh.authorizedKeys.keys == [];
      message = "services.openssh is enabled with password auth off, but no authorized keys are declared for ${username}.";
    }
  ]);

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
      experimental-features = [ "nix-command" "flakes" ];  # Enable the `nix` CLI and flakes
      trusted-users         = [ "root" username ];         # Users allowed to set substituters and other privileged options
      keep-outputs          = true;                        # GC keeps build outputs of live derivations (keeps dev shells cached)
      keep-derivations      = true;                        # GC keeps .drv files of live outputs (needed for nix-direnv and rebuilds)
      warn-dirty            = false;                       # Do not warn when the flake's Git tree has uncommitted changes
      max-jobs              = "auto";                      # Run as many parallel builds as there are CPU cores
    };

    gc = {
      automatic = true;                                    # Run garbage collection on a launchd schedule
      interval  = { Weekday = 0; Hour = 4; Minute = 0; };  # Every Sunday at 04:00
      options   = "--delete-older-than 30d";               # Delete generations older than 30 days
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
    config.allowUnfree = true;  # Allow packages with non-free licenses (some fonts, VS Code, etc.)
  };

  users.users.${username} = {
    name  = username;
    home  = home;
    shell = pkgs.fish;

    # Authorized keys belong in the system config, not Home Manager.
    # nix-darwin writes them to /etc/ssh/nix_authorized_keys.d/%u, which sshd reads alongside ~/.ssh/authorized_keys.
    #
    # Home Manager's programs.ssh only manages the client: ~/.ssh/config, host aliases, identity files and the agent.
    openssh.authorizedKeys.keys = [];
  };

  # User-scoped options (system.defaults, etc.) are applied to this user.
  # nix-darwin activation runs as root, so it cannot assume who "you" are.
  #
  # This is a transition mechanism and will be removed in the future.
  #
  # See https://nix-darwin.github.io/nix-darwin/manual/#opt-system.primaryUser
  system.primaryUser = username;

  # Required. The nix-darwin version this config was first written for.
  # Modules use it to keep old defaults that would otherwise break existing state on upgrade.
  #
  # Set it once at first install and leave it alone on upgrades.
  # Raise it only on purpose, after reading the changelogs, since it may need manual steps.
  #
  # See https://nix-darwin.github.io/nix-darwin/manual/#opt-system.stateVersion
  system.stateVersion = 7;

  # Records the Git commit of this repo that the running system was built from.
  # Run `darwin-version --configuration-revision` to see which commit is deployed.
  system.configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

  system.defaults = {
    NSGlobalDomain = {
      # Files
      AppleShowAllExtensions = true;   # Applies everywhere
      AppleShowAllFiles      = false;  # Applies everywhere

      # Appearance
      AppleInterfaceStyle = "Dark";
      AppleShowScrollBars = "WhenScrolling";

      # Windows
      AppleWindowTabbingMode = "fullscreen";

      # Locale
      AppleICUForce24HourTime = false;
      AppleMetricUnits        = 1;
      AppleTemperatureUnit    = "Celsius";
      AppleMeasurementUnits   = "Centimeters";

      # Keyboard
      ApplePressAndHoldEnabled = false;  # Holding a key repeats it instead of showing the accent menu
      InitialKeyRepeat         = 15;
      KeyRepeat                = 2;

      # Typing
      NSAutomaticSpellingCorrectionEnabled = false;
      NSAutomaticInlinePredictionEnabled   = false;
      NSAutomaticCapitalizationEnabled     = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled  = false;
      NSAutomaticDashSubstitutionEnabled   = false;

      # Trackpad/Mouse
      "com.apple.mouse.tapBehavior"    = 1;     # Tap to click
      "com.apple.swipescrolldirection" = true;  # Natural scrolling
      "com.apple.trackpad.scaling"     = 3.0;   # Tracking speed: maximum

      # Sound
      "com.apple.sound.beep.feedback" = 0;  # Do not play feedback when volume is changed
    };

    loginwindow = {
      GuestEnabled         = false;
      DisableConsoleAccess = false;
    };

    finder = {
      NewWindowTarget                 = "Home";
      AppleShowAllExtensions          = true;   # Applies only to Finder
      AppleShowAllFiles               = false;  # Applies only to Finder
      ShowPathbar                     = false;
      ShowStatusBar                   = false;
      ShowHardDrivesOnDesktop         = false;
      ShowExternalHardDrivesOnDesktop = true;
      ShowRemovableMediaOnDesktop     = true;
      ShowMountedServersOnDesktop     = false;
      FXPreferredViewStyle            = "Nlsv";
      FXRemoveOldTrashItems           = true;
      FXEnableExtensionChangeWarning  = true;
    };

    dock = {
      orientation             = "bottom";
      tilesize                = 40;
      magnification           = false;
      autohide                = false;
      launchanim              = true;
      mineffect               = "genie";
      minimize-to-application = false;
      mru-spaces              = false;
      show-process-indicators = true;
      show-recents            = false;
      showhidden              = true;
    };

    WindowManager = {
      EnableStandardClickToShowDesktop = true;  # Click wallpaper to show desktop
    };

    controlcenter = {
      BatteryShowPercentage = true;
      Bluetooth             = true;
      AirDrop               = true;
      Display               = true;
      Sound                 = true;
      FocusModes            = true;
      NowPlaying            = true;
    };

    trackpad = {
      ActuateDetents                    = true;   # Enable haptic feedback
      Clicking                          = true;   # Tap to click
      Dragging                          = false;  # Disable dragging with tap
      TrackpadRightClick                = true;   # Enable two-finger right click
      TrackpadRotate                    = true;   # Enable two-finger rotation
      TrackpadPinch                     = true;   # Enable two-finger pinch to zoom in and out
      TrackpadTwoFingerDoubleTapGesture = true;   # Enable two-finger double tap to zoom in and out
    };

    screensaver = {
      askForPassword      = true;
      askForPasswordDelay = 5;
    };

    screencapture = {
      target          = "file";               # Save screenshots to a file
      location        = "${screenshotPath}";  # Created by the postActivation script below
      type            = "png";                # Save screenshots as PNG files
      disable-shadow  = true;                 # Disable drop shadow border around screenshots
      save-selections = false;                # Do not remember the selection window of the last screenshot
      show-thumbnail  = true;                 # Show thumbnail after screencapture before writing to file
    };

    menuExtraClock = {
      Show24Hour    = false;
      ShowAMPM      = true;
      ShowSeconds   = false;
      ShowDate      = 1;
      ShowDayOfWeek = false;
    };

    # Free-form system-wide defaults for settings without a dedicated nix-darwin option.
    #
    # Stored in:            /Library/Preferences/<domain>.plist
    # List system domains:  ls /Library/Preferences/
    # Read a domain:        defaults read /Library/Preferences/<domain>
    CustomSystemPreferences = {
      "/Library/Preferences/com.apple.timezone.auto" = {
        Active = true;  # Set time zone automatically using current location
      };

      "/Library/Preferences/com.apple.SoftwareUpdate" = {
        AutomaticCheckEnabled            = true;
        AutomaticDownload                = true;  # Download new updates
        AutomaticallyInstallMacOSUpdates = true;  # Install macOS updates
        ConfigDataInstall                = true;  # Install system data files
        CriticalUpdateInstall            = true;  # Install security updates
      };
    };

    # Free-form user-scoped defaults for settings without a dedicated nix-darwin option.
    #
    # Stored in:          ~/Library/Preferences/<domain>.plist
    # List user domains:  defaults domains | tr ',' '\n'
    # Read a domain:      defaults read <domain>
    CustomUserPreferences = {
      "com.apple.desktopservices" = {
        DSDontWriteNetworkStores = true;  # Do not store .DS_Store on network volumes
        DSDontWriteUSBStores     = true;  # Do not store .DS_Store on USB volumes
      };

      "com.apple.AdLib" = {
        allowApplePersonalizedAdvertising = false;
        allowIdentifierForAdvertising     = false;
      };
    };
  };

  # Activation scripts are shell snippets that run as root on every `darwin-rebuild switch`.
  # nix-darwin runs only a fixed set of named scripts; any other name is silently ignored:
  #
  #   - preActivation:   runs first, before any changes (e.g., sanity checks).
  #   - extraActivation: runs early, before users, /etc, launchd, and Homebrew.
  #   - postActivation:  runs last, after everything is applied (e.g., post-setup tweaks).
  #
  # Snippets run on every rebuild, not just once, so they must be idempotent.
  system.activationScripts.postActivation.text = ''
    # Create the screenshots folder that system.defaults.screencapture.location points to.
    # Activation runs as root, so the folder is created as the user to keep it owned by them.
    /usr/bin/sudo -u ${username} /bin/mkdir -p "${screenshotPath}"

    # Separate sleep timeouts per power source (power.sleep cannot do this).
    /usr/bin/pmset -b displaysleep ${toString settings.sleep.battery.display} sleep ${toString settings.sleep.battery.computer}
    /usr/bin/pmset -c displaysleep ${toString settings.sleep.charger.display} sleep ${toString settings.sleep.charger.computer}
  '';

  networking = {
    hostName      = settings.hostname;     # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.hostName
    localHostName = settings.hostname;     # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.localHostName
    computerName  = settings.computerName; # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.computerName

    applicationFirewall = {
      enable            = true;
      enableStealthMode = true;   # Do not respond to pings and port scans
      allowSigned       = true;   # Allow built-in software to receive incoming connections
      allowSignedApp    = false;  # Allow downloaded signed software to receive incoming connections
      blockAllIncoming  = false;
    };
  };

  security = {
    # PAM rules controls how sudo authenticates.
    pam.services.sudo_local = {
      enable      = true;
      touchIdAuth = true;  # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.touchIdAuth
      watchIdAuth = true;  # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.watchIdAuth
      reattach    = true;  # https://nix-darwin.github.io/nix-darwin/manual/#opt-security.pam.services.sudo_local.reattach
    };

    # sudoers rules controls how sudo behaves.
    sudo.extraConfig = ''
      Defaults timestamp_timeout=10
      Defaults timestamp_type=tty
      Defaults passwd_tries=3
    '';
  };

  # Enable the built-in OpenSSH server (System Settings → Remote Login).
  services.openssh = {
    enable = true;

    # Block root login.
    # Turn off password and keyboard-interactive auth, so only SSH keys work.
    # Restrict remote login to the primary user only.
    extraConfig = ''
      PermitRootLogin no
      PasswordAuthentication no
      KbdInteractiveAuthentication no
      AllowUsers ${username}
    '';
  };

  fonts.packages = with pkgs; [
    nerd-fonts.hack
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono
  ];

  environment = {
    # Shells that are allowed as login shells.
    # nix-darwin adds their Nix store paths to /etc/shells.
    # macOS refuses a login shell that is not listed there.
    shells = with pkgs; [ zsh fish ];

    # Extra package directories to link into /run/current-system/sw.
    # Only a few directories are linked by default, so add one here
    # when an installed tool's completions or data files are missing.
    #
    # The zsh and fish modules already link their own,
    # but they are listed here too as a safeguard.
    pathsToLink = [
      "/share/zsh"   # zsh completions and functions (site-functions)
      "/share/fish"  # fish completions, functions, and conf.d snippets
    ];

    # https://search.nixos.org/packages
    systemPackages = with pkgs; [
      coreutils findutils gnugrep gnused gawk  # GNU utilities
      gnumake cmake                            # Build tools
      gnupg                                    # Security
      vim                                      # Editors
      curl wget rsync                          # Networking & file transfer
      htop                                     # Monitoring
      gnutar zip unzip                         # Archives
      fd ripgrep                               # Search
      eza tree                                 # Files
      jq yq-go                                 # Data processing
    ];

    # Extra directories on the system-wide PATH for every user and shell.
    # nix-darwin places these after the Nix profile paths and before /usr/bin and /bin,
    # so list only directories that Nix does not already add.
    systemPath = [
      "${config.homebrew.prefix}/bin"  # Homebrew binaries (Nix tools win when both provide the same command)
    ];

    # Exported from /etc/zshenv, /etc/bashrc, and fish's system config,
    # so every user, root under sudo, and SSH sessions get them.
    # Apps launched from the Dock or Finder do not see them.
    variables = {
      HOMEBREW_NO_ANALYTICS = "1";          # Do not send anonymous usage analytics to Homebrew
      HOMEBREW_NO_ENV_HINTS = "1";          # Do not print hints about Homebrew environment variables
      HOMEBREW_NO_INSECURE_REDIRECT = "1";  # Refuse downloads that redirect from HTTPS to HTTP
    };
  };

  # System-level shell setup.
  # User-level settings are configured in Home Manager.
  programs = {
    zsh.enable  = true;  # Set up /etc/zshrc
    fish.enable = true;  # Set up /etc/fish
  };

  # nix-homebrew installs Homebrew itself, so brew and its taps are pinned by flake.lock.
  # It only provides the `brew` binary and taps.
  # The `homebrew` module below installs formulae, casks, and App Store apps.
  #
  # See https://github.com/zhaofengli/nix-homebrew
  nix-homebrew = {
    enable        = true;
    user          = username;
    enableRosetta = true;      # Also install Intel brew under /usr/local
    autoMigrate   = true;      # Adopt an existing Homebrew installation
    mutableTaps   = false;     # Taps come only from flake inputs, so `brew tap` is disabled

    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
      "hashicorp/homebrew-tap" = inputs.homebrew-hashicorp;
    };
  };

  # nix-darwin's homebrew module decides what Homebrew installs.
  # It generates a Brewfile from the lists below and runs `brew bundle` against it.
  #
  # Prefer nixpkgs for CLI tools and use Homebrew only for GUI apps (casks),
  # App Store apps (mas), and formulae that are broken or missing in nixpkgs.
  homebrew = {
    enable = true;

    # Must match nix-homebrew's taps when mutableTaps = false.
    taps = builtins.attrNames config.nix-homebrew.taps;

    onActivation = {
      autoUpdate = false;  # Taps are pinned by flake.lock; run `nix flake update` to bump them
      upgrade    = false;  # Do not upgrade installed packages, so repeated switches are idempotent
      cleanup    = "zap";  # Uninstall anything not listed here, including casks' app data
    };

    global = {
      brewfile   = true;   # Make a plain `brew bundle` use the nix-generated Brewfile
      autoUpdate = false;  # Stop manual brew commands from auto-updating the pinned taps
    };

    caskArgs = {
      appdir = "/Applications";
    };

    brews = [
      "mas"  # Mac App Store CLI, which `brew bundle` uses to install Mac App Store apps
    ];

    casks = [
      # Security
      "1password"

      # Browsers
      "firefox"
      "thebrowsercompany-dia"

      # Files/Documents
      "google-drive"
      "adobe-acrobat-reader"

      # Productivity
      "obsidian"

      # Development
      "visual-studio-code"
      "claude-code"

      # Communication
      "slack"
      "discord"
      "telegram"
      "whatsapp"

      # Media
      "spotify"
    ];

    # Mac App Store apps, keyed by name with their App Store ID (find IDs with `mas search <name>`).
    # Sign in to the App Store app before switching, or these installs fail.
    # Cleanup never touches App Store apps, so removing an entry here does not uninstall the app.
    masApps = {
      "Apple Developer"                = 640199958;
      "iMovie"                         = 408981434;
      "GarageBand"                     = 682658836;
      "Microsoft To Do"                = 1274495053;
      "Fotor: AI Photo Editor, Design" = 503039729;
    };
  };
}
