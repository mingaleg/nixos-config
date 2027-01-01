{ lib, ... }:

{
  imports = [
    ../core-common
    ../agenix-identity.nix # for the pegasus mount
    ../mingaleg-password.nix
    ../pegasus-mount.nix
    ./fonts.nix
    ./i3.nix
    ./sound.nix
    ./system-packages.nix
  ];

  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    useXkbConfig = true; # use xkbOptions in tty.
  };

  users.users.mingaleg.extraGroups = [ "nixos" ];

  users.groups.nixos = {
    gid = 42000;
  };

  environment.pathsToLink = [ "/libexec" ];

  # Allow running unpatched binaries (e.g., VS Code Remote server)
  programs.nix-ld.enable = true;

  # Give `nixos` group write permission in /etc/nixos
  system.activationScripts.nixos-permissions = lib.stringAfter [ "groups" ] ''
    chown -R root:nixos /etc/nixos
    find /etc/nixos -type d -exec chmod 0775 {} +
    find /etc/nixos -type d -exec chmod g+s  {} +
    find /etc/nixos -type f -exec chmod 0664 {} +
  '';

  # Enable building for aarch64
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
}
