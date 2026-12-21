## System settings.
##
## Core nix-darwin system options and macOS preferences (user defaults).
## Most things you would set in System Settings or with `defaults write` belong here.
##

{
  lib,
  inputs,
  settings,
  ...
}:
let
  username = settings.username;
  screenshotPath = "${settings.homePath}/Pictures/Screenshots";
in
{
  # Evaluation-time checks; a failing assertion aborts the build with its message.
  assertions = [
    # Battery
    {
      assertion =
        builtins.isInt settings.sleep.battery.display
        && builtins.isInt settings.sleep.battery.computer
        && settings.sleep.battery.display >= 0
        && settings.sleep.battery.computer >= 0;
      message = "settings.sleep.battery: display and computer must be non-negative integers (minutes).";
    }
    {
      # Skipped when the values are not integers, so the check above reports that instead of a type error.
      assertion =
        !builtins.isInt settings.sleep.battery.display
        || !builtins.isInt settings.sleep.battery.computer
        || settings.sleep.battery.computer == 0
        || (
          settings.sleep.battery.display != 0
          && settings.sleep.battery.display <= settings.sleep.battery.computer
        );
      message = "settings.sleep.battery: display sleep must not be longer than computer sleep.";
    }

    # Charger
    {
      assertion =
        builtins.isInt settings.sleep.charger.display
        && builtins.isInt settings.sleep.charger.computer
        && settings.sleep.charger.display >= 0
        && settings.sleep.charger.computer >= 0;
      message = "settings.sleep.charger: display and computer must be non-negative integers (minutes).";
    }
    {
      # Skipped when the values are not integers, so the check above reports that instead of a type error.
      assertion =
        !builtins.isInt settings.sleep.charger.display
        || !builtins.isInt settings.sleep.charger.computer
        || settings.sleep.charger.computer == 0
        || (
          settings.sleep.charger.display != 0
          && settings.sleep.charger.display <= settings.sleep.charger.computer
        );
      message = "settings.sleep.charger: display sleep must not be longer than computer sleep.";
    }
  ];

  system = {
    # User-scoped options (system.defaults, etc.) are applied to this user.
    # nix-darwin activation runs as root, so it cannot assume who "you" are.
    #
    # This is a transition mechanism and will be removed in the future.
    #
    # See https://nix-darwin.github.io/nix-darwin/manual/#opt-system.primaryUser
    primaryUser = username;

    # Required. The nix-darwin version this config was first written for.
    # Modules use it to keep old defaults that would otherwise break existing state on upgrade.
    #
    # Set it once at first install and leave it alone on upgrades.
    # Raise it only on purpose, after reading the changelogs, since it may need manual steps.
    #
    # A host first installed with a newer nix-darwin can set its own value in its default.nix.
    #
    # mkDefault gives this value a lower priority,
    # so a plain assignment in a host overrides it without an error.
    #
    # See https://nix-darwin.github.io/nix-darwin/manual/#opt-system.stateVersion
    stateVersion = lib.mkDefault 7;

    # Records the Git commit of this repo that the running system was built from.
    # Run `darwin-version --configuration-revision` to see which commit is deployed.
    configurationRevision = inputs.self.rev or inputs.self.dirtyRev or null;

    defaults = {
      NSGlobalDomain = {
        # Files
        AppleShowAllExtensions = true; # Applies everywhere
        AppleShowAllFiles = false; # Applies everywhere

        # Appearance
        AppleInterfaceStyle = "Dark";
        AppleShowScrollBars = "WhenScrolling";

        # Windows
        AppleWindowTabbingMode = "fullscreen";

        # Locale
        AppleICUForce24HourTime = false;
        AppleMetricUnits = 1;
        AppleTemperatureUnit = "Celsius";
        AppleMeasurementUnits = "Centimeters";

        # Keyboard
        ApplePressAndHoldEnabled = false; # Holding a key repeats it instead of showing the accent menu
        InitialKeyRepeat = 15;
        KeyRepeat = 2;

        # Typing
        NSAutomaticSpellingCorrectionEnabled = false;
        NSAutomaticInlinePredictionEnabled = false;
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticQuoteSubstitutionEnabled = false;
        NSAutomaticDashSubstitutionEnabled = false;

        # Trackpad/Mouse
        "com.apple.swipescrolldirection" = true; # Natural scrolling
        "com.apple.trackpad.scaling" = 3.0; # Tracking speed: maximum

        # Sound
        "com.apple.sound.beep.feedback" = 0; # Do not play feedback when volume is changed
      };

      loginwindow = {
        GuestEnabled = false;
        DisableConsoleAccess = false;
      };

      finder = {
        NewWindowTarget = "Home";
        AppleShowAllExtensions = true; # Applies only to Finder
        AppleShowAllFiles = false; # Applies only to Finder
        ShowPathbar = false;
        ShowStatusBar = false;
        ShowHardDrivesOnDesktop = false;
        ShowExternalHardDrivesOnDesktop = true;
        ShowRemovableMediaOnDesktop = true;
        ShowMountedServersOnDesktop = false;
        FXPreferredViewStyle = "Nlsv";
        FXRemoveOldTrashItems = true;
        FXEnableExtensionChangeWarning = true;
      };

      dock = {
        orientation = "bottom";
        tilesize = 48;
        magnification = false;
        autohide = false;
        launchanim = true;
        mineffect = "genie";
        minimize-to-application = false;
        mru-spaces = false;
        show-process-indicators = true;
        show-recents = false;
        showhidden = true;
      };

      WindowManager = {
        EnableStandardClickToShowDesktop = true; # Click wallpaper to show desktop
      };

      controlcenter = {
        BatteryShowPercentage = true;
        Bluetooth = true;
        AirDrop = true;
        Display = true;
        Sound = true;
        FocusModes = true;
        NowPlaying = true;
      };

      trackpad = {
        ActuateDetents = true; # Enable haptic feedback
        Clicking = false; # Disable tap to click
        Dragging = false; # Disable dragging with tap
        TrackpadRightClick = true; # Enable two-finger right click
        TrackpadRotate = true; # Enable two-finger rotation
        TrackpadPinch = true; # Enable two-finger pinch to zoom in and out
        TrackpadTwoFingerDoubleTapGesture = true; # Enable two-finger double tap to zoom in and out
      };

      screensaver = {
        askForPassword = true;
        askForPasswordDelay = 5;
      };

      screencapture = {
        target = "file"; # Save screenshots to a file
        location = "${screenshotPath}"; # Created by the postActivation script below
        type = "png"; # Save screenshots as PNG files
        disable-shadow = true; # Disable drop shadow border around screenshots
        save-selections = false; # Do not remember the selection window of the last screenshot
        show-thumbnail = true; # Show thumbnail after screencapture before writing to file
      };

      menuExtraClock = {
        Show24Hour = false;
        ShowAMPM = true;
        ShowSeconds = false;
        ShowDate = 1;
        ShowDayOfWeek = false;
      };

      # Free-form system-wide defaults for settings without a dedicated nix-darwin option.
      #
      # Stored in:            /Library/Preferences/<domain>.plist
      # List system domains:  ls /Library/Preferences/
      # Read a domain:        defaults read /Library/Preferences/<domain>
      CustomSystemPreferences = {
        "/Library/Preferences/com.apple.timezone.auto" = {
          Active = true; # Set time zone automatically using current location
        };

        "/Library/Preferences/com.apple.SoftwareUpdate" = {
          AutomaticCheckEnabled = true;
          AutomaticDownload = true; # Download new updates
          AutomaticallyInstallMacOSUpdates = true; # Install macOS updates
          ConfigDataInstall = true; # Install system data files
          CriticalUpdateInstall = true; # Install security updates
        };
      };

      # Free-form user-scoped defaults for settings without a dedicated nix-darwin option.
      #
      # Stored in:          ~/Library/Preferences/<domain>.plist
      # List user domains:  defaults domains | tr ',' '\n'
      # Read a domain:      defaults read <domain>
      CustomUserPreferences = {
        "com.apple.desktopservices" = {
          DSDontWriteNetworkStores = true; # Do not store .DS_Store on network volumes
          DSDontWriteUSBStores = true; # Do not store .DS_Store on USB volumes
        };

        "com.apple.AdLib" = {
          allowApplePersonalizedAdvertising = false;
          allowIdentifierForAdvertising = false;
        };

        # Keyboard input sources (log out and back in to apply).
        # This replaces the whole list, so every layout must be listed here.
        "com.apple.HIToolbox" = {
          AppleEnabledInputSources = [
            {
              InputSourceKind = "Keyboard Layout";
              "KeyboardLayout ID" = 29;
              "KeyboardLayout Name" = "Canadian";
            }
            {
              InputSourceKind = "Keyboard Layout";
              "KeyboardLayout ID" = -2901;
              "KeyboardLayout Name" = "Persian-ISIRI 2901"; # Shown as "Persian – Standard"
            }
            {
              InputSourceKind = "Non Keyboard Input Method";
              "Bundle ID" = "com.apple.CharacterPaletteIM"; # Emoji & Symbols
            }
          ];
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
    # Each module can add its own lines; they are concatenated into one script.
    activationScripts.postActivation.text = ''
      # Create the screenshots folder that system.defaults.screencapture.location points to.
      # Activation runs as root, so the folder is created as the user to keep it owned by them.
      /usr/bin/sudo -u ${username} /bin/mkdir -p "${screenshotPath}"

      # Separate sleep timeouts per power source (power.sleep cannot do this).
      /usr/bin/pmset -b displaysleep ${toString settings.sleep.battery.display} sleep ${toString settings.sleep.battery.computer}
      /usr/bin/pmset -c displaysleep ${toString settings.sleep.charger.display} sleep ${toString settings.sleep.charger.computer}
    '';
  };
}
