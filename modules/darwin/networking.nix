## Network names, firewall, and other networking settings.
##

{ settings, ... }:
{
  networking = {
    hostName = settings.hostname; # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.hostName
    localHostName = settings.hostname; # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.localHostName
    computerName = settings.computerName; # https://nix-darwin.github.io/nix-darwin/manual/#opt-networking.computerName

    applicationFirewall = {
      enable = true;
      enableStealthMode = true; # Do not respond to pings and port scans
      allowSigned = true; # Allow built-in software to receive incoming connections
      allowSignedApp = false; # Allow downloaded signed software to receive incoming connections
      blockAllIncoming = false;
    };
  };
}
