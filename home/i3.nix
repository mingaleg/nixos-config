{ ... }:

{
  # i3, i3blocks and rofi configuration managed via Nix (picom: home/picom.nix)
  home.file = {
    ".config/i3/config".source = ../etc/i3/config;
    ".config/i3blocks/config".source = ../etc/i3blocks/config;
    ".config/i3blocks/blocks" = {
      source = ../etc/i3blocks/blocks;
      recursive = true;
    };
    ".config/i3blocks/lib" = {
      source = ../etc/i3blocks/lib;
      recursive = true;
    };
    ".config/rofi" = {
      source = ../etc/rofi;
      recursive = true;
    };
  };
}
