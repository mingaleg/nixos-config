{ pkgs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    ../../modules/core-server
    ../../modules/hosts-file.nix

    ./lan.nix
    ./modem
    ./ntp.nix
    ./pihole.nix
    ./wireguard-vpn.nix
    ./linksys-watchdog

    ./web
    ./dlight
    ./fleet-deployer.nix
    ./mingadocs.nix
    ./nix-strays.nix
    ./pegasus
    ./tg-replay.nix
  ];

  networking.hostName = "ronove";

  boot.loader.grub.enable = true;
  # Stable by-id path, not /dev/sda: plain /dev/sdX shifts around based on USB
  # enumeration order - the HiLink modem's TF-card reader has claimed /dev/sda
  # before, bumping the real boot disk to /dev/sdb.
  boot.loader.grub.device = "/dev/disk/by-id/ata-WDC_WD3200LPLX-75ZNTT0_WXD1A65D9SF8";
  boot.loader.grub.useOSProber = true;

  environment.systemPackages = with pkgs; [
    vim
    git
    htop
    btop
    speedtest-cli
    tmux
    usb-modeswitch
    jq # reading fleet-deployer's API: curl -s localhost:8090/api/hosts | jq
  ];

  system.stateVersion = "25.11";
}
