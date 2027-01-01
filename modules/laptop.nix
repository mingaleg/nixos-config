{ ... }:

# What the laptops share besides being desktops (core-desktop).

{
  # systemd-boot on the EFI partition. It lists Windows' boot manager from a
  # shared one by itself.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Wifi with iwd (provides iwctl)
  networking.wireless.iwd.enable = true;
}
