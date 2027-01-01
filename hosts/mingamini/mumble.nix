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

  # Increase rttime limit for Mumble and other realtime audio apps
  # Default is 200000 (200ms), which is too low for VoIP applications
  # See: https://github.com/mumble-voip/mumble/issues/6780
  systemd.services.rtkit-daemon.serviceConfig.ExecStart = let
    realtimeLimitUS = 5000000;  # 5 seconds
  in [
    ""  # Clear the default ExecStart
    "${pkgs.rtkit}/libexec/rtkit-daemon --rttime-usec-max=${builtins.toString realtimeLimitUS}"
  ];
}
