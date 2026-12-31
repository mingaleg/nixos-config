{ config, pkgs, lib, layout, ... }:

let
  pegasusWww = {
    root = "/mnt/pegasus/www";
    extraConfig = ''
      autoindex on;
    '';
  };
in
{
  services.nginx = {
    enable = true;

    virtualHosts."ronove" = {
      listen = [
        {
          addr = "0.0.0.0";
          port = 6278;
        }
      ];

      locations."/" = pegasusWww;
    };
  };

  # Open port 6278 in the firewall
  networking.firewall.allowedTCPPorts = [ 6278 ];

  # The same files on port 80; :6278 stays for old links.
  webSites.pegasus = {
    title = "Pegasus files";
    about = "Public files on the big disk";
    position = 80;
    locations."/" = pegasusWww;
    lanAndVpnOnly = false; # meant to be public
  };
}
