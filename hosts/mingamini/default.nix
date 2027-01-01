{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ./graphics.nix
    ./wireguard.nix
    ./mumble.nix
    ../../modules/core-desktop
    ../../modules/fleet-deploy-as-root.nix
    ../../modules/laptop.nix
  ];

  networking.hostName = "mingamini";

  # Disable wifi power saving to avoid throughput throttling (AX210 is capable of multi-gigabit)
  networking.wireless.iwd.settings.General.ManagePowerSave = false;

  # Switch layout with Caps Lock here, instead of the default Alt+Alt
  services.xserver.xkb.options = "grp:caps_toggle";

  networking.firewall.enable = false;

  # Allow user-space FUSE mounts (needed for rclone)
  programs.fuse.userAllowOther = true;

  # Setuid wrapper so unprivileged users can mount FUSE filesystems
  security.wrappers.fusermount3 = {
    source = "${pkgs.fuse3}/bin/fusermount3";
    setuid = true;
    owner = "root";
    group = "root";
  };

  system.stateVersion = "25.11";
}
