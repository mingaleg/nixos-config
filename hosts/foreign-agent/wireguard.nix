{ config, pkgs, lib, layout, ... }:

let
  vps = layout.vpn.server;
  homeNet = layout.network.cidr;
in
{
  imports = [ ../../modules/wireguard-key.nix ];

  wireguardKey.secret = "wireguard-foreign-agent-private";

  # Road-warrior peer on vps's wg-clients (derived there from layout.nix), so
  # it's reachable as foreign-agent / 10.100.0.33 from other VPN clients and,
  # via ronove, from the home LAN.
  networking.wireguard.interfaces.wg-home = {
    ips = [ "${layout.machines.foreign-agent.vpn.ip}/${toString layout.vpn.prefixLength}" ];
    privateKeyFile = config.wireguardKey.path;
    mtu = layout.vpn.mtu;

    # The home LAN has to be in allowedIPs, or packets from home LAN clients
    # (forwarded by ronove without NAT) are dropped. But as a plain route it
    # would shadow the on-link route whenever the box itself sits on
    # mingahome - taking the default gateway with it. So install it by hand,
    # with a metric that loses to any directly connected route.
    allowedIPsAsRoutes = false;
    peers = [
      {
        inherit (vps) publicKey;
        allowedIPs = [ layout.vpn.cidr homeNet ];
        endpoint = "${vps.host}:${toString layout.vpn.port}";
        persistentKeepalive = 25;
        # Boot often races Wi-Fi association; keep retrying DNS for the endpoint.
        dynamicEndpointRefreshSeconds = 60;
      }
    ];

    postSetup = ''
      ${pkgs.iproute2}/bin/ip route replace ${homeNet} dev wg-home metric 1000
    '';
    postShutdown = ''
      ${pkgs.iproute2}/bin/ip route del ${homeNet} dev wg-home metric 1000 || true
    '';
  };

  # Last line of defence against a wedged network stack: if vps hasn't
  # completed a handshake for an hour, reboot. If vps itself is down this
  # reboots hourly, which is harmless.
  systemd.services.wg-handshake-watchdog = {
    description = "Reboot if the WireGuard tunnel to vps has been dead for an hour";
    serviceConfig.Type = "oneshot";
    script = ''
      uptime=$(cut -d. -f1 /proc/uptime)
      [ "$uptime" -gt 3600 ] || exit 0

      last=$(${pkgs.wireguard-tools}/bin/wg show wg-home latest-handshakes 2>/dev/null \
        | ${pkgs.gawk}/bin/awk -v k="${vps.publicKey}" '$1 == k { print $2 }')
      age=$(( $(date +%s) - ''${last:-0} ))
      if [ "$age" -gt 3600 ]; then
        echo "No handshake with vps for ''${age}s, rebooting"
        systemctl reboot
      fi
    '';
  };
  systemd.timers.wg-handshake-watchdog = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "15min";
      OnUnitActiveSec = "15min";
    };
  };
}
