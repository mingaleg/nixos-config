inputs:

# How a directory in hosts/ becomes a system. Every module, home-manager's
# included, gets the flake's inputs and `layout` (home-network/layout.nix) as
# arguments.

let
  inherit (inputs) nixpkgs nixos-raspberrypi home-manager agenix;

  specialArgs = inputs // { layout = import ../home-network/layout.nix; };

  # hosts/<name>/home.nix, if there is one, is mingaleg's home there.
  homeModules = dir:
    let home = dir + "/home.nix"; in
    nixpkgs.lib.optionals (builtins.pathExists home) [
      home-manager.nixosModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "backup";
        home-manager.users.mingaleg = import home;
        home-manager.extraSpecialArgs = specialArgs;
      }
    ];
in
{
  mkHost = dir: nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    inherit specialArgs;
    modules = [ agenix.nixosModules.default dir ] ++ homeModules dir;
  };

  # Raspberry Pi 5. Includes the sd-image module, so that the same config also
  # builds the card's image.
  mkPi = modules: nixos-raspberrypi.lib.nixosSystem {
    inherit specialArgs;
    modules = [
      {
        imports = with nixos-raspberrypi.nixosModules; [
          raspberry-pi-5.base
          raspberry-pi-5.page-size-16k
          raspberry-pi-5.display-vc4
          sd-image
        ];
      }
    ] ++ modules;
  };
}
