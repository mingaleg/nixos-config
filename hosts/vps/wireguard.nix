{ config, pkgs, lib, layout, ... }:

let
  inherit (layout.vpn) tunnel;
  modem = "${layout.machines.modem.interfaces.usb.ip}/32";

  # Road-warrior WireGuard peers are auto-derived from any machine in
  # layout.nix that has a `vpn = { ip; publicKey; }` block.
  vpnPeers = lib.filterAttrs (_: m: m ? vpn) layout.machines;
  clientPeers = lib.mapAttrsToList (_: m: {
    publicKey = m.vpn.publicKey;
    allowedIPs = [ "${m.vpn.ip}/32" ];
  }) vpnPeers;
in
{
  imports = [ ../../modules/wireguard-key.nix ];

  wireguardKey.secret = "wireguard-vps-private";

  networking.wireguard.interfaces = {
    # Tunnel to ronove (home network gateway)
    wg-pi = {
      ips = [ "${tunnel.vps}/${toString tunnel.prefixLength}" ];
      listenPort = tunnel.port;
      privateKeyFile = config.wireguardKey.path;
      mtu = layout.vpn.mtu;

      peers = [
        {
          # ronove
          publicKey = "CPD60Ky/T0u5LAOlE3ceTbJGHDNQV1jhJEGZcIlRYAE=";
          allowedIPs = [
            "${tunnel.ronove}/32"
            layout.network.cidr
            modem # routed via ronove
          ];
          persistentKeepalive = 25;
        }
      ];

      # Fix the route to use ronove as gateway
      postSetup = ''
        ${pkgs.iproute2}/bin/ip route replace ${layout.network.cidr} via ${tunnel.ronove} dev wg-pi
        ${pkgs.iproute2}/bin/ip route replace ${modem} via ${tunnel.ronove} dev wg-pi

        # Clamp MSS for TCP packets traversing the 1380 MTU tunnel
        ${pkgs.iptables}/bin/iptables -t mangle -A FORWARD -o wg-pi -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu
        ${pkgs.iptables}/bin/iptables -t mangle -A FORWARD -i wg-pi -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu
      '';

      postShutdown = ''
        ${pkgs.iproute2}/bin/ip route del ${layout.network.cidr} via ${tunnel.ronove} dev wg-pi || true
        ${pkgs.iproute2}/bin/ip route del ${modem} via ${tunnel.ronove} dev wg-pi || true

        # Remove MSS clamping rules
        ${pkgs.iptables}/bin/iptables -t mangle -D FORWARD -o wg-pi -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu || true
        ${pkgs.iptables}/bin/iptables -t mangle -D FORWARD -i wg-pi -p tcp --tcp-flags SYN,RST SYN -j TCPMSS --clamp-mss-to-pmtu || true
      '';
    };

    # VPN for clients (laptops, phones, etc.)
    wg-clients = {
      ips = [ "${layout.vpn.gateway}/${toString layout.vpn.prefixLength}" ];
      listenPort = layout.vpn.port;
      privateKeyFile = config.wireguardKey.path;
      mtu = layout.vpn.mtu;

      # Auto-derived from layout.nix - see vpnPeers/clientPeers above.
      peers = clientPeers;

      # Route client traffic to home network through the ronove tunnel
      # (|| true makes it non-fatal if ronove isn't connected yet)
      postSetup = ''
        ${pkgs.iproute2}/bin/ip route replace ${layout.network.cidr} via ${tunnel.ronove} dev wg-pi || true
        ${pkgs.iproute2}/bin/ip route replace ${modem} via ${tunnel.ronove} dev wg-pi || true
      '';

      postShutdown = ''
        ${pkgs.iproute2}/bin/ip route del ${layout.network.cidr} via ${tunnel.ronove} dev wg-pi || true
        ${pkgs.iproute2}/bin/ip route del ${modem} via ${tunnel.ronove} dev wg-pi || true
      '';
    };
  };
}
