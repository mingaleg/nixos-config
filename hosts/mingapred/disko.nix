# Disk layout for the 1 TB internal NVMe, shared with Windows 11.
#
# NixOS is installed first and takes everything except the last ~200 GB, which
# stays unallocated: Windows setup is pointed at that free space and creates
# its own reserved, system and recovery partitions there. It reuses the ESP
# below, which is 4 GB because NixOS keeps its kernels and initrds on it, with
# room for initrds that carry the nvidia modules.
{ disko, ... }:

{
  imports = [ disko.nixosModules.disko ];

  disko.devices.disk.main = {
    type = "disk";
    device = "/dev/disk/by-id/nvme-WDC_PC_SN730_SDBQNTY-1T00-1014_202465486814";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          priority = 1;
          size = "4G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "fmask=0077" "dmask=0077" ];
          };
        };
        # 16 GB of RAM, so 20 GB is enough to hibernate into.
        swap = {
          priority = 2;
          size = "20G";
          content = {
            type = "swap";
            resumeDevice = true;
          };
        };
        # Last, so it borders the Windows space and can grow into it later.
        # The disk is 953.9 GiB: 4 + 20 + 729 leaves 200.9 GiB free.
        root = {
          priority = 3;
          size = "729G";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
