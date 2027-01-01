{ ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./graphics.nix
    ./disko.nix
    ../../modules/core-desktop
    ../../modules/fleet-deploy-as-root.nix
    ../../modules/laptop.nix
  ];

  networking.hostName = "mingapred";

  # Dual boot: Windows keeps the hardware clock in local time.
  time.hardwareClockInLocalTime = true;

  system.stateVersion = "26.05";
}
