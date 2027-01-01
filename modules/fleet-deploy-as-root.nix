{ lib, layout, ... }:

# ronove's fleet-deployer deploys this host as root (deploy rights are root
# anyway), so mingaleg keeps its sudo password. The key only works from ronove:
# its LAN address, or its tunnel address when the host is away and reached over
# the VPN. Servers are deployed as mingaleg instead (core-server).

{
  users.users.root.openssh.authorizedKeys.keys = [
    ''from="${layout.machines.ronove.interfaces.eth.ip},${layout.vpn.tunnel.ronove}" ${lib.fileContents ../ssh-keys/fleet-deployer.pub}''
  ];
}
