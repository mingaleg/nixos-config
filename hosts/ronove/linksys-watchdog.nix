{ config, pkgs, ... }:

# Keeps the Linksys Velop's 2.4 GHz radio working - see linksys-watchdog.py for
# what goes wrong and why rewriting the radio settings is the cure. Logs every
# check and fix: `journalctl -u linksys-watchdog`.

let
  layout = import ../../home-network/layout.nix;

  watchdog = pkgs.writers.writePython3 "linksys-watchdog" {
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./linksys-watchdog.py);
in
{
  age.secrets.linksys-admin-password.file = ../../secrets/linksys-admin-password.age;

  systemd.services.linksys-watchdog = {
    description = "Put the Linksys 2.4 GHz radio back on its channel";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];

    environment = {
      LINKSYS_JNAP_URL = "http://${layout.machines.linksys.interfaces.eth.ip}/JNAP/";
      WANT_CHANNEL_24GHZ = "1";
      MIN_INTERVAL_SECONDS = "3600";
    };

    serviceConfig = {
      Type = "oneshot";
      ExecStart = watchdog;
      DynamicUser = true;
      StateDirectory = "linksys-watchdog";
      LoadCredential = [ "password:${config.age.secrets.linksys-admin-password.path}" ];

      NoNewPrivileges = true;
      PrivateTmp = true;
      PrivateDevices = true;
      ProtectSystem = "strict";
      ProtectHome = true;
      ProtectKernelTunables = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictAddressFamilies = [ "AF_INET" "AF_INET6" ];
      RestrictNamespaces = true;
      LockPersonality = true;
      MemoryDenyWriteExecute = true;
      SystemCallArchitectures = "native";
    };
  };

  systemd.timers.linksys-watchdog = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "2min";
      OnUnitActiveSec = "5min";
    };
  };
}
