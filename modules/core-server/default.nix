{ pkgs, ... }:

{
  imports = [
    ../core-common
    ../agenix-identity.nix
  ];

  # ronove's fleet-deployer deploys as mingaleg (passwordless sudo, below).
  users.users.mingaleg.openssh.authorizedKeys.keys = [
    (builtins.readFile ../../ssh-keys/fleet-deployer.pub)
  ];

  environment.systemPackages = with pkgs; [
    dmidecode
    pciutils
  ];

  # Headless server: key-only SSH, no root login
  services.openssh.settings = {
    PermitRootLogin = "no";
    PasswordAuthentication = false;
  };

  # Allow remote deploys (nixos-rebuild --target-host) without a sudo password
  security.sudo.wheelNeedsPassword = false;

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  nix.settings.auto-optimise-store = true;
}
