# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running `nixos-help`).

{ config, pkgs, ... }:

let
  layout = import ../../home-network/layout.nix;
in

{
  imports =
    [
      ./hardware-configuration.nix
      ./wireguard.nix
      ./mumble.nix
      ../../modules/core-desktop
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Rotate the display 90° clockwise at the kernel level (framebuffer console + KMS/plymouth)
  # Note: systemd-boot itself (UEFI app) rotation depends on firmware support
  boot.kernelParams = [ "fbcon=rotate:1" "video=DSI-1:rotate=90" ];

  networking.hostName = "mingamini";

  # Enable Intel graphics drivers and hardware acceleration
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver  # LIBVA_DRIVER_NAME=iHD
      intel-vaapi-driver  # LIBVA_DRIVER_NAME=i965 (older but sometimes better)
      libva-vdpau-driver
      libvdpau-va-gl
      intel-compute-runtime # OpenCL support
    ];
  };

  # Use Intel driver with TearFree option. The panel is rotated in X (below),
  # and only the intel driver's TearFree keeps that rotation from tearing -
  # modesetting has no TearFree, and a compositor's vsync can't help with it.
  services.xserver.videoDrivers = [ "intel" ];

  # nixpkgs 26.05's meson-built xf86-video-intel doesn't work as shipped:
  # - it's linked with -z now, so it fails to load ("undefined symbol:
  #   vbeFree"): X drivers resolve symbols from X modules that are only
  #   loaded later (vbeFree lives in libint10), which needs lazy binding.
  #   Same bug and fix as xf86-video-amdgpu (NixOS/nixpkgs#483585).
  # - meson doesn't define NDEBUG unless told to, so SNA's debug assertions
  #   are compiled in, and one of them aborts X on this Gen12 GPU
  #   ("sna_option_accel_blt: assertion 'sna->kgem.gen < 0120' failed").
  #   The autotools build it replaced defined NDEBUG by default; so do we,
  #   and drop the valgrind debugging hooks with it.
  # - its configureFlags are autotools-only, so meson ignores them; pass the
  #   DRI default the meson way.
  # Drop this once nixpkgs builds it like that itself.
  nixpkgs.overlays = [
    (final: prev: {
      xf86-video-intel = prev.xf86-video-intel.overrideAttrs (old: {
        hardeningDisable = (old.hardeningDisable or [ ]) ++ [ "bindnow" ];
        mesonFlags = (old.mesonFlags or [ ]) ++ [
          "-Db_ndebug=true"
          "-Dvalgrind=false"
          "-Ddefault-dri=3"
        ];
      });
    })
  ];

  # Enable TearFree to prevent screen tearing at X server level
  services.xserver.deviceSection = ''
    Option "TearFree" "true"
    Option "DRI" "3"
  '';

  # Enable wifi support with iwd (provides iwctl)
  # Disable power saving to avoid throughput throttling (AX210 is capable of multi-gigabit)
  networking.wireless.iwd = {
    enable = true;
    settings.General.ManagePowerSave = false;
  };

  # Switch layout with Caps Lock here, instead of the default Alt+Alt
  services.xserver.xkb.options = "grp:caps_toggle";

  # Rotate display to the right at X server level ("DSI1" is the intel
  # driver's name for the panel; modesetting would call it "DSI-1").
  services.xserver.xrandrHeads = [
    {
      output = "DSI1";
      primary = true;
      monitorConfig = ''
        Option "Rotate" "right"
      '';
    }
  ];

  # Rotate touchscreen to match display rotation and configure touchpad scrolling
  services.xserver.displayManager.sessionCommands = ''
    # Rotate touchscreen to match display rotation
    ${pkgs.xinput}/bin/xinput set-prop "GXTP7380:00 27C6:0113" "Coordinate Transformation Matrix" 0 1 0 -1 0 1 0 0 1

    # Enable button scrolling on HAILUCK touchpad (middle button)
    ${pkgs.xinput}/bin/xinput set-prop "HAILUCK CO.,LTD USB KEYBOARD Mouse" "libinput Scroll Method Enabled" 0 0 1
    ${pkgs.xinput}/bin/xinput set-prop "HAILUCK CO.,LTD USB KEYBOARD Mouse" "libinput Button Scrolling Button" 2
    ${pkgs.xinput}/bin/xinput set-prop "HAILUCK CO.,LTD USB KEYBOARD Mouse" "libinput Middle Emulation Enabled" 0
  '';

  # Enable sound with pipewire.
  security.rtkit.enable = true;

  # Increase rttime limit for Mumble and other realtime audio apps
  # Default is 200000 (200ms), which is too low for VoIP applications
  # See: https://github.com/mumble-voip/mumble/issues/6780
  systemd.services.rtkit-daemon.serviceConfig.ExecStart = let
    realtimeLimitUS = 5000000;  # 5 seconds
  in [
    ""  # Clear the default ExecStart
    "${pkgs.rtkit}/libexec/rtkit-daemon --rttime-usec-max=${builtins.toString realtimeLimitUS}"
  ];

  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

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

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It's perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  # ronove's fleet-deployer deploys mingamini as root (deploy rights are root
  # anyway), so mingaleg keeps its sudo password. The key only works from
  # ronove: its LAN address, or its tunnel address when mingamini is away and
  # reached over the VPN.
  users.users.root.openssh.authorizedKeys.keys = [
    ''from="${layout.machines.ronove.interfaces.eth.ip},10.200.0.2" ${pkgs.lib.fileContents ../../ssh-keys/fleet-deployer.pub}''
  ];

  system.stateVersion = "25.11"; # Did you read the comment?
}
