{ pkgs, ... }:

{
  imports = [
    ./common.nix
    ./i3.nix
    ./picom.nix
    ./vscode.nix
  ];

  githubKey = "mingaleg-1password";

  # set cursor size and dpi for 4k monitor
  xresources.properties = {
    "Xcursor.size" = 16;
    "Xft.dpi" = 172;
  };

  # Desktop/GUI-only packages.
  home.packages = with pkgs; [
    rofi
    alacritty
    feh
    vlc
    mpv
    wireshark
    telegram-desktop
    slack
    transmission_4-gtk
    ghostty
  ];

  programs.opam = {
    enable = true;
  };

  home.sessionVariables = {
    TERMINAL = "ghostty";
  };

  home.file.".config/ghostty/config.ghostty".text = ''
    theme = Broadcast
    window-decoration = none
  '';
}
