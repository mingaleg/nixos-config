{ pkgs, ... }:

{
  imports = [
    ./ad-hoc-packages.nix
    ./mingaleg.nix
    ./nix.nix
  ];

  environment.systemPackages = with pkgs; [
    dust
    dysk
    usbutils
  ];

  time.timeZone = "Europe/London";

  services.openssh.enable = true;
}
