{ config, pkgs, layout, ... }:

let
  inherit (layout.vpn) tunnel;
  lan = config.lanInterface;
in
{
  imports = [ ../../modules/wireguard-key.nix ];

  wireguardKey.secret = "wireguard-ronove-private";

  networking.wireguard.interfaces = {
    wg0 = {
      ips = [ "${tunnel.ronove}/${toString tunnel.prefixLength}" ];
      listenPort = tunnel.port;
      privateKeyFile = config.wireguardKey.path;
      mtu = layout.vpn.mtu;

      peers = [
        {
          inherit (layout.vpn.server) publicKey;
          allowedIPs = [
            "${tunnel.vps}/32" # VPS tunnel IP
            layout.vpn.cidr    # VPN clients
          ];
          endpoint = "${layout.vpn.server.host}:${toString tunnel.port}";
          persistentKeepalive = 25;
        }
      ];

      # NAT for VPN clients accessing the home network. For the modem, see
      # ./modem.
      postSetup = ''
        ${pkgs.iptables}/bin/iptables -t nat -A POSTROUTING -s ${layout.vpn.cidr} -o ${lan} -j MASQUERADE
        ${pkgs.iptables}/bin/iptables -A FORWARD -i wg0 -o ${lan} -j ACCEPT
        ${pkgs.iptables}/bin/iptables -A FORWARD -i ${lan} -o wg0 -m state --state RELATED,ESTABLISHED -j ACCEPT
      '';

      postShutdown = ''
        ${pkgs.iptables}/bin/iptables -t nat -D POSTROUTING -s ${layout.vpn.cidr} -o ${lan} -j MASQUERADE || true
        ${pkgs.iptables}/bin/iptables -D FORWARD -i wg0 -o ${lan} -j ACCEPT || true
        ${pkgs.iptables}/bin/iptables -D FORWARD -i ${lan} -o wg0 -m state --state RELATED,ESTABLISHED -j ACCEPT || true
      '';
    };
  };

  # Open WireGuard port
  networking.firewall.allowedUDPPorts = [ tunnel.port ];

  # Trust VPN clients coming through wg0 (allows DNS and other services)
  networking.firewall.trustedInterfaces = [ "wg0" ];

  # net.ipv4.ip_forward is enabled by modules/network-tuning.nix
}
