{ config, pkgs, ... }:

# The HiLink cellular modem (Huawei E3372) on USB: getting it to show up as a
# network interface, and reaching its API and page. Its SMS are in ./sms.nix.

let
  # The interface it becomes.
  interface = "enp0s20u10";
in
{
  imports = [ ./sms.nix ];

  # It enumerates as a mass-storage device (12d1:1f01) on cold-plug and needs
  # usb_modeswitch to flip it into modem/CDC-Ethernet mode before it presents a
  # network interface. The packaged udev rule dispatches to a templated systemd
  # service (usb_modeswitch@.service) whose compiled dispatcher binary is broken
  # in this nixpkgs build (errors on `--switch-mode` with "invalid command name"
  # from its Tcl usage parser) - confirmed by running it manually. Bypassing it
  # with our own udev rule that calls `usb_modeswitch` directly, which works fine.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="12d1", ATTR{idProduct}=="1f01", RUN+="${pkgs.usb-modeswitch}/sbin/usb_modeswitch -v 0x12d1 -p 0x1f01 -c ${pkgs.usb-modeswitch-data}/share/usb_modeswitch/12d1:1f01"
  '';

  # Static IP next to the modem's own. No gateway set, so internet traffic stays
  # on the LAN.
  networking.interfaces.${interface} = {
    ipv4.addresses = [{
      address = "192.168.8.100";
      prefixLength = 24;
    }];
  };

  # Allow forwarding to the modem interface
  networking.firewall.trustedInterfaces = [ interface ];

  # NAT for modem access - masquerade traffic going to the modem (from both
  # LAN clients and VPN clients via wg0) so the modem sees
  # requests from ronove's IP (192.168.8.100) instead of the original
  # client IPs, which the modem has no route back to.
  networking.nat = {
    enable = true;
    externalInterface = interface;
    internalInterfaces = [ config.lanInterface "wg0" ];
  };
}
