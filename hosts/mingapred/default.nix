{ config, pkgs, lib, ... }:

{
  imports =
    [
      ./hardware-configuration.nix
      ./disko.nix
      ../../modules/core-desktop
    ];

  # Use the systemd-boot EFI boot loader. It lists Windows' boot manager from
  # the shared ESP by itself.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking.hostName = "mingapred";

  # Dual boot: Windows keeps the hardware clock in local time.
  time.hardwareClockInLocalTime = true;

  # Decrypts the secrets core-desktop pulls in (the pegasus mount). The key is
  # copied over by hand after the install; until then only that mount fails.
  age.identityPaths = [ "/root/.ssh/agenix-hosts" ];

  # Hybrid graphics. The laptop panel and the USB-C DisplayPort hang off the
  # Iris Xe, the HDMI port off the RTX 3060. The iGPU is primary and the 3060
  # sleeps until asked for (`nvidia-offload <cmd>`); the HDMI monitor is driven
  # with the 3060 as an output sink (reverse sync).
  #
  # PRIME sync (3060 primary, rendering everything) looks tempting but makes
  # the HDMI port dead: the connector reports permanently disconnected, with
  # no EDID, no hotplug event and monitor_present 0 on its audio codec. The
  # Arch install this replaced ran offload too, with the same open modules.
  # See the sync specialisation below if you want to retry it.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver  # LIBVA_DRIVER_NAME=iHD
      libvdpau-va-gl
    ];
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    # Save and restore VRAM across suspend and hibernate
    powerManagement.enable = true;
    powerManagement.finegrained = true;
    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      reverseSync.enable = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Second boot menu entry: the 3060 is primary and renders everything (PRIME
  # sync), so the laptop panel gets native dGPU performance and the card never
  # powers down. HDMI DOES NOT WORK in this mode - see above. Kept for when the
  # external monitor is unplugged anyway.
  specialisation.sync.configuration = {
    system.nixos.tags = [ "sync" ];
    hardware.nvidia = {
      powerManagement.finegrained = lib.mkForce false;
      prime = {
        offload.enable = lib.mkForce false;
        offload.enableOffloadCmd = lib.mkForce false;
        reverseSync.enable = lib.mkForce false;
        sync.enable = true;
      };
    };
  };

  # Enable wifi support with iwd (provides iwctl)
  networking.wireless.iwd.enable = true;

  # Enable sound with pipewire.
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  system.stateVersion = "26.05"; # Did you read the comment?
}
