{ pkgs, ... }:

{
  imports = [
    ../core-common
    ../agenix-identity.nix
    ../headless.nix
  ];

  # ronove's fleet-deployer deploys as mingaleg (passwordless sudo, ../headless.nix).
  users.users.mingaleg.openssh.authorizedKeys.keys = [
    (builtins.readFile ../../ssh-keys/fleet-deployer.pub)
  ];

  environment.systemPackages = with pkgs; [
    dmidecode
    pciutils
  ];

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 7d";
  };
  nix.settings.auto-optimise-store = true;
}
