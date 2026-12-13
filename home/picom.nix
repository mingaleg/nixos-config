# picom, the i3 compositor. The backend has to be chosen per host: it must
# match the X driver, or compositing falls back to a path that redraws every
# frame on the CPU and the whole desktop drops to single-digit fps.
{ config, lib, ... }:

{
  options.picomBackend = lib.mkOption {
    type = lib.types.enum [ "glx" "xrender" ];
    example = "glx";
    description = ''
      picom's rendering backend.

      "xrender" for the intel X driver (mingamini), which is steadier there
      than glx and leaves tear-free to the driver's own TearFree.

      "glx" for the nvidia driver (mingapred). nvidia has no accelerated
      xrender compositing path, so "xrender" there costs a full software
      copy per frame - measured at 3 fps against 145 fps on glx.

      Deliberately has no default: a new desktop host has to look at which
      driver services.xserver.videoDrivers gives it and say which it wants.
    '';
  };

  config.home.file.".config/picom/picom.conf".text = ''
    # Backend - chosen per host, see home/picom.nix.
    backend = "${config.picomBackend}";

  '' + builtins.readFile ../etc/picom/picom.conf;
}
