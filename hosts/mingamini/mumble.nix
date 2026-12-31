{ pkgs, layout, ... }:

let
  inherit (layout.vpn.server) host;
in
{
  # Create a launcher script that opens Mumble with the VPS server
  environment.systemPackages = [
    (pkgs.writeScriptBin "mumble-vps" ''
      #!${pkgs.bash}/bin/bash
      # Connect to Mumble server on VPS
      # Server: ${host}:64738
      exec ${pkgs.mumble}/bin/mumble mumble://${host}:64738
    '')
  ];
}
