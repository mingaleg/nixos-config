{ config, lib, layout, ... }:

# ronove on the home network, where it is the DNS and DHCP server.

let
  interface = config.lanInterface;
in
{
  imports = [ ../../modules/network-tuning.nix ];

  options.lanInterface = lib.mkOption {
    type = lib.types.str;
    readOnly = true;
    default = "enp2s0";
    description = "The interface on the home network.";
  };

  config = {
    networkTuning.interface = interface;

    # Static IP: ronove can't depend on DHCP (from itself or anything else) to
    # get an address at boot.
    networking.useDHCP = false;
    networking.interfaces.${interface}.ipv4.addresses = [{
      address = layout.machines.ronove.interfaces.eth.ip;
      prefixLength = layout.network.prefixLength;
    }];
    networking.defaultGateway = layout.network.defaultGateway;
    networking.nameservers = [ "127.0.0.1" "1.1.1.1" ];  # Use itself for DNS
  };
}
