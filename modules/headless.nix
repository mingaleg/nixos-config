{ ... }:

# Nobody at a keyboard: SSH with a key only and not as root, and sudo without
# a password, which deploying as mingaleg (nixos-rebuild --target-host) needs.

{
  services.openssh.settings = {
    PermitRootLogin = "no";
    PasswordAuthentication = false;
  };

  security.sudo.wheelNeedsPassword = false;
}
