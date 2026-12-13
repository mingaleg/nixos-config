{ config, pkgs, lib, nix-vscode-extensions, ... }:

{
  imports = [
    ../../home/desktop.nix
    ../../home/rclone/cfoods-gdrive.nix
    ../../home/rclone/mingalev-gdrive.nix
  ];

  # X here runs the nvidia driver (PRIME sync), which has no accelerated
  # xrender path - that backend composites on the CPU and costs ~140 fps.
  picomBackend = "glx";

  home.packages = with pkgs; [
    google-chrome
  ];
}
