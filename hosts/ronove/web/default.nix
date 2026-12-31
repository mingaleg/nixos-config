{ config, lib, layout, ... }:

# nginx owns port 80 on ronove and routes by name. A service gets its
# <name>.ronove, and its link on the landing page (landing.nix), by declaring
#   webSites.<name> = { title = ...; about = ...; proxyTo = ...; ... };
# next to the rest of its configuration.

let
  # Not services.nginx.recommendedProxySettings: that sets X-Forwarded-For to
  # $proxy_add_x_forwarded_for, which keeps whatever the client sent.
  # fleet-deployer decides who may deploy by client address, and uvicorn takes
  # it from this header when the request comes from 127.0.0.1 (its default
  # forwarded_allow_ips) - so it must be exactly the peer nginx saw.
  proxyHeaders = ''
    proxy_set_header Host $host;
    proxy_set_header X-Real-IP $remote_addr;
    proxy_set_header X-Forwarded-For $remote_addr;
    proxy_set_header X-Forwarded-Proto $scheme;
  '';

  lanAndVpnOnly = ''
    allow ${layout.network.cidr};
    allow ${layout.vpn.cidr}; # WireGuard VPN clients (via vps)
    allow 127.0.0.1;
    deny all;
  '';

  site = lib.types.submodule {
    options = {
      title = lib.mkOption {
        type = lib.types.str;
        description = "Its name on the landing page.";
      };
      about = lib.mkOption {
        type = lib.types.str;
        description = "What it is, in a few words, on the landing page.";
      };
      position = lib.mkOption {
        type = lib.types.int;
        description = "Order on the landing page.";
      };
      aliases = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Other names, besides <name>.ronove and <name>.ronove.<domain>.";
      };
      lanAndVpnOnly = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = "Refuse everyone else. Turn off only for what is safe to show.";
      };
      alsoAllow = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        example = { vps = "10.200.0.1"; };
        description = "Addresses let in besides the LAN and VPN, by whose they are.";
      };
      proxyTo = lib.mkOption {
        # A service's `listen` option will do.
        type = with lib.types; nullOr (coercedTo attrs (l: "${l.address}:${toString l.port}") str);
        default = null;
        description = "host:port that serves it.";
      };
      proxyConfig = lib.mkOption {
        type = lib.types.lines;
        default = "";
        description = "More nginx configuration for proxyTo.";
      };
      locations = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
        description = "Other nginx locations, or \"/\" without proxyTo.";
      };
    };
  };

  virtualHost = name: s: lib.nameValuePair "${name}.ronove" {
    serverAliases = [ "${name}.ronove.${layout.domain}" ] ++ s.aliases;
    extraConfig = lib.optionalString s.lanAndVpnOnly (
      lib.concatStrings (lib.mapAttrsToList (who: address: "allow ${address}; # ${who}\n") s.alsoAllow)
      + lanAndVpnOnly
    );
    locations = s.locations // lib.optionalAttrs (s.proxyTo != null) {
      "/" = {
        proxyPass = "http://${s.proxyTo}";
        extraConfig = proxyHeaders + s.proxyConfig;
      };
    };
  };
in
{
  imports = [ ./landing.nix ];

  options.webSites = lib.mkOption {
    type = lib.types.attrsOf site;
    default = { };
    description = "Sites on ronove, by the name in front of .ronove.";
  };

  config = {
    services.nginx = {
      enable = true;
      virtualHosts = lib.mapAttrs' virtualHost config.webSites;
    };

    networking.firewall.allowedTCPPorts = [ 80 ];
  };
}
