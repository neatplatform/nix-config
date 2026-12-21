## Firefox extensions and settings.
##
## Homebrew installs the app (see homebrew.casks in hosts/<hostname>/default.nix),
## because the cask is signed by Mozilla and updates itself.
## The nixpkgs build is unsigned on macOS and only updates with flake.lock.
##
## Extensions and user settings belong to the user, so they are managed here with Home Manager.
## Firefox reads them as enterprise policies, which work no matter how the app was installed.
##

{ ... }:
{
  # https://nix-community.github.io/home-manager/options/home-manager/programs/firefox.html
  programs.firefox = {
    enable = true;
    package = null; # Disable installing Firefox from nixpkgs (Homebrew installs it)

    # Written to the org.mozilla.firefox macOS defaults.
    # Check about:policies in Firefox to see what is active.
    #
    # Each key is the extension's ID, listed in about:support once the extension is installed.
    # Firefox downloads the latest version and keeps it updated, so flake.lock does not pin extensions.
    #
    # https://firefox-admin-docs.mozilla.org/reference/policies/extensionsettings
    policies.ExtensionSettings = {
      # 1Password
      "{d634138d-c276-4fc8-924b-40a0ea21d284}" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/1password-x-password-manager/latest.xpi";
      };

      # uBlock Origin
      "uBlock0@raymondhill.net" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
      };

      # Video Download Helper
      "{b9db16a4-6edc-47ec-a1f4-b86292ed211d}" = {
        installation_mode = "normal_installed";
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/video-downloadhelper/latest.xpi";
      };
    };
  };
}
