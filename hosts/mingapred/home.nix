{ config, pkgs, lib, nix-vscode-extensions, ... }:

{
  imports = [ ../../home/desktop.nix ../../home/cfoods-drive.nix ];

  home.packages = with pkgs; [
    google-chrome
  ];
}
