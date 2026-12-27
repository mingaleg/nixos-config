{ nix-strays, ... }:

# Collects the counts every host's nix-strays agent sends (core-common) and
# shows which ad-hoc packages are worth adding, and where. Served as
# http://nix-strays.ronove by web-proxy.nix. It only records choices: adding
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
}
