{ config, nix-strays, layout, ... }:

# Collects the counts every host's nix-strays agent sends (core-common) and
# shows which ad-hoc packages are worth adding, and where. Served as
# http://nix-strays.ronove by ./web. It only records choices: adding
# the packages is a normal commit to this repo.

{
  imports = [ nix-strays.nixosModules.collector ];

  services.nix-strays-collector = {
    enable = true;
    # Who gets what is put where. vps and foreign-agent have no home-manager.
    places = [
      { name = "hosts/mingapred/home.nix"; hosts = [ "mingapred" ]; }
      { name = "hosts/mingamini/home.nix"; hosts = [ "mingamini" ]; }
      { name = "hosts/ronove"; hosts = [ "ronove" ]; }
      { name = "hosts/vps"; hosts = [ "vps" ]; }
      { name = "hosts/foreign-agent"; hosts = [ "foreign-agent" ]; }
      { name = "home/desktop.nix"; hosts = [ "mingapred" "mingamini" ]; }
      { name = "home/common.nix"; hosts = [ "mingapred" "mingamini" "ronove" ]; }
      { name = "modules/core-server"; hosts = [ "ronove" "vps" "foreign-agent" ]; }
      { name = "modules/core-common"; hosts = [ "mingapred" "mingamini" "ronove" "vps" "foreign-agent" ]; }
    ];
  };

  # No login. Every host reports here, vps from its end of the tunnel.
  webSites.nix-strays = {
    title = "Nix strays";
    about = "Packages used but not configured";
    position = 30;
    proxyTo = config.services.nix-strays-collector.listen;
    alsoAllow.vps = layout.vpn.tunnel.vps;
    # Each push is a host's whole history.
    proxyConfig = ''
      client_max_body_size 20m;
    '';
  };
}
