{ ... }:

# The Pegasus disk (a USB enclosure), its network share (samba.nix) and its web pages (www.nix).

{
  imports = [
    ./samba.nix
    ./www.nix
  ];

  fileSystems."/mnt/pegasus" = {
    device = "/dev/disk/by-uuid/0fd7125c-e77f-4a65-8e3d-984ecb96cadc";
    fsType = "ext4";
    options = [ "defaults" "nofail" ];
  };
}
