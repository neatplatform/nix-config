## Every configurable parameter for this machine.
##
## flake.nix imports this file and passes it to all modules as `settings`.
## `hostname` is added automatically from the directory name (hosts/<hostname>).
##

{
  platform = "aarch64-darwin"; # Apple Silicon
  username = "milad"; # Run `whoami` to get the username
  computerName = "Milad's MacBook"; # Name shown in Finder, AirDrop, and Sharing (defaults to hostname)

  # Minutes of inactivity before sleep for each power source (0 = never).
  sleep = {
    battery = {
      display = 2;
      computer = 5;
    };
    charger = {
      display = 5;
      computer = 10;
    };
  };

  git = {
    name = "Milad Irannejad";
    email = "moorara@users.noreply.github.com"; # Must match the GPG key UID below
    signingKey = "83D922682700B3AC";
  };
}
