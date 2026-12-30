{ config, lib, ... }:

# nginx owns port 80 on ronove and routes by name: pi.ronove (and pi.hole) to
# the Pi-hole web interface, which pihole.webProxied moves to port 8081,
# fleet-deployer.ronove to the deployer, docs.ronove to mingadocs,
# tg-replay.ronove to tg-replay, dlight.ronove to the lamp app,
# nix-strays.ronove to the nix-strays collector, modem.ronove to the modem's
# SMS. ronove itself is a page that
# links to them all (landing.nix); every new site must be added there.
# pegasus.ronove lives with the rest of the file share in nginx-www.nix.

let
  layout = import ../../home-network/layout.nix;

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

  # mingadocs has no login of its own, and serves personal documents.
  lanAndVpnOnly = ''
    allow ${layout.network.prefix}.0/${toString layout.network.prefixLength};
    allow 10.100.0.0/24; # WireGuard VPN clients (via vps)
    allow 127.0.0.1;
    deny all;
  '';
in
{
  services.nginx = {
    enable = true;

    virtualHosts."fleet-deployer.ronove" = {
      serverAliases = [ "fleet-deployer.ronove.${layout.domain}" ];
      locations."/" = {
        proxyPass = "http://127.0.0.1:${toString config.services.fleet-deployer.listen.port}";
        extraConfig = proxyHeaders;
      };
    };

    virtualHosts."docs.ronove" = {
      serverAliases = [ "docs.ronove.${layout.domain}" ];
      extraConfig = lanAndVpnOnly;
      locations."/" = {
        proxyPass = "http://${config.services.mingadocs.listen.address}:${toString config.services.mingadocs.listen.port}";
        # A scan request can wait on the scanner for a while.
        extraConfig = proxyHeaders + ''
          proxy_read_timeout 300s;
        '';
      };
      # With DEBUG off the app serves neither of these itself.
      locations."/static/".alias = "${config.services.mingadocs.staticDir}/";
      locations."/media/".alias = "${config.services.mingadocs.mediaDir}/";
    };

    virtualHosts."tg-replay.ronove" = {
      serverAliases = [ "tg-replay.ronove.${layout.domain}" ];
      # Has its own login, but holds a full Telegram login: no further than
      # the LAN and VPN.
      extraConfig = lanAndVpnOnly;
      locations."/" = {
        proxyPass = "http://${config.services.tg-replay.listen.address}:${toString config.services.tg-replay.listen.port}";
        # Pulls and their progress can run long.
        extraConfig = proxyHeaders + ''
          proxy_read_timeout 300s;
        '';
      };
    };

    # The dLight lamp's web UI and API (dlight.nix). The lamp itself is
    # dlight.home.mingalev.net; this is the app on ronove that drives it.
    # No login, like the lamp: LAN and VPN only.
    virtualHosts."dlight.ronove" = {
      serverAliases = [ "dlight.ronove.${layout.domain}" ];
      extraConfig = lanAndVpnOnly;
      locations."/" = {
        proxyPass = "http://${config.dlight-web.listen.address}:${toString config.dlight-web.listen.port}";
        extraConfig = proxyHeaders;
      };
    };

    # Has its own login, but shows login codes sent by SMS and can send from
    # that number: no further than the LAN and VPN.
    virtualHosts."modem.ronove" = {
      serverAliases = [ "modem.ronove.${layout.domain}" ];
      extraConfig = lanAndVpnOnly;
      locations."/" = {
        proxyPass = "http://${config.services.hilink-inbox.listen.address}:${toString config.services.hilink-inbox.listen.port}";
        extraConfig = proxyHeaders;
      };
    };

    # No login. Every host reports here, vps from its end of the tunnel.
    virtualHosts."nix-strays.ronove" = {
      serverAliases = [ "nix-strays.ronove.${layout.domain}" ];
      extraConfig = ''
        allow 10.200.0.1; # vps
      '' + lanAndVpnOnly;
      locations."/" = {
        proxyPass = "http://${config.services.nix-strays-collector.listen.address}:${toString config.services.nix-strays-collector.listen.port}";
        # Each push is a host's whole history.
        extraConfig = proxyHeaders + ''
          client_max_body_size 20m;
        '';
      };
    };

    virtualHosts."pi.ronove" = {
      serverAliases = [ "pi.ronove.${layout.domain}" config.services.pihole-web.hostName ];
      locations."/" = {
        proxyPass = "http://${config.pihole.webBackend}";
        extraConfig = proxyHeaders;
      };
    };
  };

  networking.firewall.allowedTCPPorts = [ 80 ];
}
