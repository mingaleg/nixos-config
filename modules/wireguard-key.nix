{ config, lib, ... }:

# The host's WireGuard private key, readable by the units that bring it up:
#   wireguardKey.secret = "wireguard-vps-private";  # secrets/<this>.age
#   ... privateKeyFile = config.wireguardKey.path;

let
  cfg = config.wireguardKey;
in
{
  options.wireguardKey = {
    secret = lib.mkOption {
      type = lib.types.str;
      description = "Name of the key's file in secrets/, without .age.";
    };
    path = lib.mkOption {
      type = lib.types.str;
      readOnly = true;
      default = config.age.secrets.${cfg.secret}.path;
      description = "Where the decrypted key is.";
    };
  };

  config.age.secrets.${cfg.secret} = {
    file = ../secrets + "/${cfg.secret}.age";
    owner = "root";
    group = "systemd-network";
    mode = "0440";
  };
}
