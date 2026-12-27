{ config, pkgs, lib, nix-strays, ... }:

let
  layout = import ../../home-network/layout.nix;
in
{
  imports =
    [
      ./hardware-configuration.nix
      ./disko.nix
      ../../modules/core-desktop
      nix-strays.nixosModules.default
    ];

  # Count packages used ad hoc; see them with `nix-strays report`.
  services.nix-strays.enable = true;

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
  # Iris Xe, the HDMI port off the RTX 3060. The 3060 is primary and renders
  # everything (PRIME sync): the HDMI monitor is driven natively, and the
  # iGPU only scans out to the laptop panel. Costs battery life, as the 3060
  # never powers down.
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver  # LIBVA_DRIVER_NAME=iHD
      libvdpau-va-gl
    ];
  };

  # Screen layout: the laptop panel sits to the left of the 4K monitor and
  # lower, so their bottom edges roughly line up (1080 + 737 ~ 2160 - 340).
  # Positions came out of arandr; xrandrHeads can't express this because
  # eDP-1-1 is a PRIME sink output rather than an nvidia one.
  # mkAfter: the PRIME module appends its own `xrandr --auto` to this script,
  # which would otherwise undo the positioning below.
  services.xserver.displayManager.setupCommands = lib.mkAfter ''
    ${pkgs.xorg.xrandr}/bin/xrandr \
      --output HDMI-0  --primary --mode 3840x2160 --pos 1920x0 \
      --output eDP-1-1           --mode 1920x1080 --pos 0x737
  '';

  # If the HDMI monitor stays dark in this mode, suspect the KVM, not PRIME.
  # The nvidia connector only latches a display that is asserting hotplug when
  # X starts: a KVM parked on another input leaves card1-HDMI-A-1 reading
  # disconnected, with 0 bytes of EDID and monitor_present 0 on its audio
  # codec, which looks exactly like a dead port. Power-cycle the KVM onto this
  # input and reboot. If a KVM turns out to drop the pin for good, pin the
  # output instead, with Option "ConnectedMonitor" "DFP-0" and a "CustomEDID"
  # dump in the nvidia device section rather than switching off sync.
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true;
    modesetting.enable = true;
    # Save and restore VRAM across suspend and hibernate
    powerManagement.enable = true;
    prime = {
      sync.enable = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Second boot menu entry for running on battery: the iGPU is primary and the
  # 3060 sleeps until asked for (`nvidia-offload <cmd>`). HDMI still works,
  # with the 3060 as an output sink (reverse sync).
  specialisation.battery.configuration = {
    system.nixos.tags = [ "battery" ];
    hardware.nvidia = {
      powerManagement.finegrained = true;
      prime = {
        sync.enable = lib.mkForce false;
        offload.enable = true;
        offload.enableOffloadCmd = true;
        reverseSync.enable = true;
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
  # ronove's fleet-deployer deploys this host as root (deploy rights are root
  # anyway), so mingaleg keeps its sudo password. Same restriction mingamini
  # uses: the key only works from ronove's LAN address, or its tunnel address
  # when the laptop is away and reached over the VPN.
  users.users.root.openssh.authorizedKeys.keys = [
    ''from="${layout.machines.ronove.interfaces.eth.ip},10.200.0.2" ${pkgs.lib.fileContents ../../ssh-keys/fleet-deployer.pub}''
  ];

  system.stateVersion = "26.05"; # Did you read the comment?
}
