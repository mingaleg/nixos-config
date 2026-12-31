{ config, pkgs, lib, layout, ... }:

{
  imports = [
    ../../modules/polkit-service-control.nix
    ../../modules/wireguard-key.nix
  ];

  polkitServiceControl.services = [ "wg-quick-wg-home.service" ];
  age.identityPaths = [ "/root/.ssh/agenix-hosts" ];

  wireguardKey.secret = "wireguard-mingamini";

  networking.wg-quick.interfaces = {
    wg-home = {
      address = [ "${layout.machines.mingamini.vpn.ip}/${toString layout.vpn.prefixLength}" ];
      privateKeyFile = config.wireguardKey.path;
      dns = [ layout.machines.ronove.interfaces.eth.ip ];
      mtu = layout.vpn.mtu;

      peers = [
        {
          inherit (layout.vpn.server) publicKey;
          allowedIPs = [ "0.0.0.0/0" ];
          endpoint = "${layout.vpn.server.host}:${toString layout.vpn.port}";
          persistentKeepalive = 25;
        }
      ];
    };
  };

  systemd.services."wg-quick-wg-home".wantedBy = lib.mkForce [];

  # Auto start/stop wg-home based on wifi network:
  # - on mingahome wifi: stop (already home)
  # - on any other network with internet: start
  systemd.services.wg-home-autoconnect = {
    description = "Auto start/stop wg-home based on network location";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = pkgs.writeShellScript "wg-home-autoconnect" ''
        MINGAHOME_SSID="mingahome"
        HOME_GATEWAY="${layout.network.defaultGateway}"

        is_at_home() {
          # Check wifi SSID
          for iface in $(${pkgs.iw}/bin/iw dev 2>/dev/null | ${pkgs.gawk}/bin/awk '/Interface/{print $2}'); do
            ssid=$(${pkgs.iw}/bin/iw dev "$iface" link 2>/dev/null | ${pkgs.gawk}/bin/awk -F': ' '/SSID/{print $2}')
            if [[ "$ssid" == "$MINGAHOME_SSID" ]]; then
              return 0
            fi
          done
          # Check if home gateway is reachable via any non-wg interface (bypasses tunnel)
          for iface in $(${pkgs.iproute2}/bin/ip link show | ${pkgs.gawk}/bin/awk -F': ' '/^[0-9]+:/{print $2}' | grep -v -E '^(wg|lo)'); do
            # A single lost ping must not bring the VPN up at home
            for _ in 1 2 3; do
              ${pkgs.iputils}/bin/ping -c1 -W2 -I "$iface" "$HOME_GATEWAY" >/dev/null 2>&1 && return 0
            done
          done
          return 1
        }

        has_internet() {
          ${pkgs.iputils}/bin/ping -c1 -W3 1.1.1.1 >/dev/null 2>&1
        }

        if is_at_home; then
          systemctl stop wg-quick-wg-home.service 2>/dev/null || true
        elif has_internet; then
          systemctl start wg-quick-wg-home.service 2>/dev/null || true
        fi
      '';
    };
  };

  # Watch for IP address changes (wifi/ethernet connect/disconnect) and trigger the check.
  # IPv4 only: the check uses nothing else, and routers refresh IPv6 addresses all the time.
  # One change prints several lines, so wait for 2s of quiet and check once; starting the
  # check per line hits systemd's start limit, which can drop the last, decisive one.
  systemd.services.wg-home-network-monitor = {
    description = "Trigger wg-home autoconnect on network changes";
    after = [ "network.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      Restart = "always";
      ExecStart = pkgs.writeShellScript "wg-home-network-monitor" ''
        ${pkgs.iproute2}/bin/ip -4 monitor address | while read -r _line; do
          while read -r -t 2 _line; do :; done
          systemctl start wg-home-autoconnect.service 2>/dev/null || true
        done
      '';
    };
  };
}
