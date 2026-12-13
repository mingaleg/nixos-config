# Acer Predator Triton 300 SE (PT314-51s): i7-11370H, Iris Xe + RTX 3060 Mobile.
# Written by hand from the running machine, in the shape nixos-generate-config
# produces. Filesystems and swap are declared in ./disko.nix.
{ config, lib, pkgs, modulesPath, ... }:

{
  imports =
    [ (modulesPath + "/installer/scan/not-detected.nix")
    ];

  # vmd: the NVMe sits behind Intel VMD unless that is turned off in the BIOS;
  # with the module in the initrd the system boots either way.
  boot.initrd.availableKernelModules = [ "xhci_pci" "thunderbolt" "vmd" "nvme" "usbhid" "usb_storage" "sd_mod" ];
  boot.initrd.kernelModules = [ ];
  boot.kernelModules = [ "kvm-intel" ];
  boot.extraModulePackages = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
