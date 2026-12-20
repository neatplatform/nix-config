## Home Manager configuration for the primary user on this host.
##
## The shared configuration comes from modules/home.
## Only what is specific to this machine belongs here.
##

{ lib, pkgs, ... }:
{
  imports = [ ../../modules/home ];

  # https://search.nixos.org/packages
  home.packages = with pkgs; [
    # Security
    age
    sops

    # Programming languages
    go
    rustup
    python3
    nodejs

    # Shell
    shellcheck
    shfmt

    # YAML
    yamllint

    # Infrastructure
    opentofu

    # Database
    postgresql
    sqlite
    usql

    # Cloud
    awscli2
    google-cloud-sdk
    azure-cli

    # Container
    podman
    podman-compose

    # Kubernetes
    kubectl
    kubernetes-helm
    k9s
    kind

    # HashiCorp
    terraform
    packer
    consul
    nomad
    vault
    boundary

    # AI
    opencode
  ];
}
