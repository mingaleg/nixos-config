{ lib, pkgs, ... }:

{
  services.displayManager.defaultSession = "none+i3";

  services.xserver = {
    enable = true;
    xkb.layout = "us,ru";
    # Switch layout with both Alts together; hosts can override this.
    xkb.options = lib.mkDefault "grp:alts_toggle";

    desktopManager = {
      xterm.enable = false;
      xfce = {
        enable = true;
        noDesktop = true;
        enableXfwm = false;
      };
    };

    windowManager.i3 = {
      enable = true;
      extraPackages = with pkgs; [
        dmenu
        i3status
        i3lock
        i3blocks
      ];
    };
  };

  # Enable libinput for input device management
  services.libinput.enable = true;

  # Dunst notification daemon as a user service
  systemd.user.services.dunst = {
    description = "Dunst notification daemon";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.dunst}/bin/dunst";
      Restart = "on-failure";
    };
  };
}
