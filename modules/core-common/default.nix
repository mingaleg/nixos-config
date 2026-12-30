{ config, pkgs, lib, nix-index-database, nix-strays, ... }:

let
  layout = import ../../home-network/layout.nix;
in
{
  imports = [
    nix-index-database.nixosModules.default
    nix-strays.nixosModules.default
  ];

  # `, foo` runs foo without installing it, whatever package it is in, and an
  # unknown command says which packages have it. The index is as old as
  # flake.lock: `nix flake update nix-index-database`.
  programs.nix-index-database.comma.enable = lib.mkDefault true;

  # Count packages used ad hoc; see them with `nix-strays report`, or for the
  # whole fleet at http://nix-strays.ronove (hosts/ronove/nix-strays.nix).
  services.nix-strays = {
    enable = lib.mkDefault true;
    collectorUrl = "http://nix-strays.ronove";
  };
  # Not every host uses Pi-hole, which is what knows ronove's service names.
  networking.hosts.${layout.machines.ronove.interfaces.eth.ip} =
    lib.mkAfter [ "nix-strays.ronove" ]; # after its own names (hosts-file.nix)

  environment.systemPackages = with pkgs; [
    dust
    dysk
    usbutils
  ];

  nixpkgs.config.allowUnfree = true;

  nix.settings.experimental-features = [ "nix-command" "flakes" ];
  nix.settings.trusted-users = [ "root" "mingaleg" ];

  time.timeZone = "Europe/London";

  services.openssh.enable = true;

  users.users.mingaleg = {
    isNormalUser = true;
    extraGroups = [ "wheel" ];
    openssh.authorizedKeys.keys = [
      (builtins.readFile ../../ssh-keys/mingaleg-masterkey.pub)
    ];
  };
}
