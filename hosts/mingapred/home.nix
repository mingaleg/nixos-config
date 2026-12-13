{ config, pkgs, lib, nix-vscode-extensions, ... }:

{
  imports = [
    ../../home/desktop.nix
    ../../home/rclone/cfoods-gdrive.nix
    ../../home/rclone/mingalev-gdrive.nix
  ];

  home.packages = with pkgs; [
    google-chrome
  ];
}
