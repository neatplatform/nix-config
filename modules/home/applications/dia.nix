## Dia extensions.
##
## Homebrew installs the app (see homebrew.casks in hosts/<hostname>/default.nix).
##
## Chromium browsers look for an "External Extensions" folder in their user data directory.
## Each <extension-id>.json there makes browsers install that extension from the Chrome Web Store.
##

{ lib, ... }:
let
  # Each ID is the last part of the extension's Chrome Web Store URL.
  # Dia downloads the latest version and keeps it updated, so flake.lock does not pin extensions.
  extensions = [
    "aeblfdkhhhdcdjpifhhbdiojplfjncoa" # 1Password
  ];
in
{
  # Restart Dia after switching, then approve the new extensions when asked.
  # The folder is shared by all Dia profiles, so each profile may ask separately.
  #
  # https://developer.chrome.com/docs/extensions/how-to/distribute/install-extensions
  home.file = lib.listToAttrs (
    map (id: {
      name = "Library/Application Support/Dia/User Data/External Extensions/${id}.json";
      value.text = builtins.toJSON {
        # Chrome Web Store's update server.
        # Chromium-based browsers use it to install and update extensions in the background.
        external_update_url = "https://clients2.google.com/service/update2/crx";
      };
    }) extensions
  );
}
