{
  description = "mingaleg's NixOS Flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    nix-vscode-extensions.url = "github:nix-community/nix-vscode-extensions";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Tracks its own nixpkgs (nixos-25.11 on main). Left as-is while
    # foreign-agent is in transit - move to its nixos-26.05 branch once the box
    # is reachable again (deploy with --test first).
    nixos-raspberrypi = {
      url = "github:nvmd/nixos-raspberrypi/main";
    };

    # Builds main on ronove and deploys it to the fleet (dashboard + API).
    fleet-deployer = {
      url = "github:mingaleg/fleet-deployer";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Prebuilt index of which package has which command, for comma.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Counts packages used ad hoc (nix-shell -p and the like), to find ones
    # worth adding to this config.
    nix-strays = {
      url = "github:mingaleg/nix-strays";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Document scanning + ARN label web app, served on ronove as docs.ronove.
    mingadocs = {
      url = "github:mingaleg/mingadocs";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # SMS from the HiLink modem, served on ronove as modem.ronove.
    hilink-inbox = {
      url = "github:mingaleg/hilink-inbox";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Telegram channel replayer, served on ronove as tg-replay.ronove.
    tg-replay = {
      url = "github:mingaleg/tg-replay";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declarative partitioning, used to install mingapred.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  nixConfig = {
    extra-substituters = [
      "https://nixos-raspberrypi.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nixos-raspberrypi.cachix.org-1:4iMO9LXa8BqhU+Rpg6LQKiGa2lsNh/j2oiYLNOQ5sPI="
    ];
  };

  outputs = { self, agenix, ... }@inputs:
    let
      inherit (import ./lib inputs) mkHost mkPi;
    in
    {
      nixosConfigurations = {
        # Acer Predator laptop, dual-booted with Windows 11
        mingapred = mkHost ./hosts/mingapred;

        # Small laptop with a rotated screen
        mingamini = mkHost ./hosts/mingamini;

        # Google Cloud VM: WireGuard relay and Mumble server
        vps = mkHost ./hosts/vps;

        # Home server: DNS and DHCP, files, web apps, and deploys to the others
        ronove = mkHost ./hosts/ronove;

        # Raspberry Pi 5 (ex-pi) at Igor and Tanya's house.
        # images.foreign-agent is the exact system the recovery stick flashes.
        foreign-agent = mkPi [ agenix.nixosModules.default ./hosts/foreign-agent ];

        # Break-glass USB stick: boots, reflashes foreign-agent's SD card, powers off
        foreign-agent-recovery = mkPi [ ./hosts/foreign-agent/recovery-stick ];
      };

      # SD image outputs (aarch64 - need an aarch64 builder)
      images.foreign-agent = self.nixosConfigurations.foreign-agent.config.system.build.sdImage;
      images.foreign-agent-recovery = self.nixosConfigurations.foreign-agent-recovery.config.system.build.sdImage;
    };
}
