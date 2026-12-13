{ config, pkgs, lib, nix-vscode-extensions, ... }:

{
  imports = [ ./home.nix ./home-cfoods-drive.nix ];

  home.packages = with pkgs; [
    google-chrome
  ];
}
