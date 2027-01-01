{ lib, pkgs, ... }:

{
  # Rotate the display 90° clockwise at the kernel level (framebuffer console + KMS/plymouth)
  # Note: systemd-boot itself (UEFI app) rotation depends on firmware support
  boot.kernelParams = [ "fbcon=rotate:1" "video=DSI-1:rotate=90" ];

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
}
