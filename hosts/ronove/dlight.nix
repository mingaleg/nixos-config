{ config, pkgs, ... }:

# `dlight` on ronove: controls the Google dLight desk lamp (layout.nix:
# machines.dlight) over its local JSON-over-TCP protocol - no cloud, no
# account. `dlight state|on|off|bright N|warmth K|blink [N]|info`.

let
  layout = import ../../home-network/layout.nix;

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
    layout.machines.dlight.interfaces.wlan.ip
    config.age.secrets.dlight-device-id.path
  ] (builtins.readFile ./dlight.py));
in
{
  # Read by `dlight`, which mingaleg runs.
  age.secrets.dlight-device-id = {
    file = ../../secrets/dlight-device-id.age;
    owner = "mingaleg";
    mode = "0400";
  };

  environment.systemPackages = [ dlight ];
}
