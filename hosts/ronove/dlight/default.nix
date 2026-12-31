{ config, pkgs, layout, ... }:

# The Google dLight desk lamp (layout.nix: machines.dlight), controlled from
# ronove over its local JSON-over-TCP protocol - no cloud, no account:
# - `dlight state|on|off|bright N|warmth K|blink [N]|info` on the command line;
# - dlight-web: a web UI and JSON API, served as http://dlight.ronove by
#   ../web (LAN and VPN only). See dlight-web.py for the API.

let
  lampIp = layout.machines.dlight.interfaces.wlan.ip;

  # Not in nixpkgs. Stdlib only; reviewed at this revision (v2.1.0): no HTTP
  # calls, no subprocesses, no file access.
  dlight-client = pkgs.python3Packages.buildPythonPackage {
    pname = "dlight-client";
    version = "2.1.0";
    pyproject = true;

    src = pkgs.fetchFromGitHub {
      owner = "irishsmurf";
      repo = "dlight-client";
      rev = "a67e54cb9dfc3250d8bac05dac0ef8ff81875e5e";
      hash = "sha256-VHp7PZKrxdLrbIf7S7iIl5aedUthX30sf0/JU4hvH3E=";
    };

    build-system = [ pkgs.python3Packages.setuptools ];
    nativeCheckInputs = with pkgs.python3Packages; [
      pytestCheckHook
      pytest-asyncio
    ];
    pythonImportsCheck = [ "dlightclient" ];
  };

  dlight = pkgs.writers.writePython3Bin "dlight" {
    libraries = [ dlight-client ];
    flakeIgnore = [ "E501" ];
  } (builtins.replaceStrings [ "@lampIp@" "@deviceIdFile@" ] [
    lampIp
    config.age.secrets.dlight-device-id.path
  ] (builtins.readFile ./dlight.py));

  dlight-web = pkgs.writers.writePython3 "dlight-web" {
    libraries = [ dlight-client ];
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./dlight-web.py);
in
{
  options.dlight-web.listen = {
    address = pkgs.lib.mkOption {
      type = pkgs.lib.types.str;
      default = "127.0.0.1";
      readOnly = true;
    };
    port = pkgs.lib.mkOption {
      type = pkgs.lib.types.port;
      default = 8096;
      readOnly = true;
    };
  };

  config = {
    # Read by `dlight`, which mingaleg runs; dlight-web gets it as a systemd
    # credential.
    age.secrets.dlight-device-id = {
      file = ../../../secrets/dlight-device-id.age;
      owner = "mingaleg";
      mode = "0400";
    };

    environment.systemPackages = [ dlight ];

    # The lamp itself is dlight.home.mingalev.net; this is the app on ronove
    # that drives it. No login, like the lamp: LAN and VPN only.
    webSites.dlight = {
      title = "dLight";
      about = "The office lamp";
      position = 70;
      proxyTo = config.dlight-web.listen;
    };

    systemd.services.dlight-web = {
      description = "dLight lamp web UI and API";
      wantedBy = [ "multi-user.target" ];
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];

      environment = {
        DLIGHT_IP = lampIp;
        DLIGHT_WEB_INDEX = "${./dlight-web.html}";
        LISTEN_ADDRESS = config.dlight-web.listen.address;
        LISTEN_PORT = toString config.dlight-web.listen.port;
      };

      serviceConfig = {
        ExecStart = dlight-web;
        DynamicUser = true;
        LoadCredential = [ "device-id:${config.age.secrets.dlight-device-id.path}" ];
        Restart = "on-failure";
        RestartSec = 5;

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
  };
}
