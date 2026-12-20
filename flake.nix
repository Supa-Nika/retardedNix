{
  description = "NixOS desktop: niri + DankMaterialShell (DMS)";

  inputs = {
    # niri (native nixpkgs module) needs a fairly recent nixpkgs.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # DankMaterialShell itself
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # dgop powers DMS's system-monitor widgets; pulling it from the flake
    # gets you faster updates than whatever ships in nixpkgs.
    dgop = {
      url = "github:AvengeMedia/dgop";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    tardbot.url = "github:Supa-Nika/MusicBotThingy";

    rivalcfg-src = {
      url = "github:flozz/rivalcfg";
      flake = false;
    };

    # Deadlock mod manager (if "stable" doesn't exist, use "github:Slush97/grimoire")
    grimoire.url = "github:Slush97/grimoire/stable";

    nix-flatpak.url = "github:gmodena/nix-flatpak/?ref=latest";
  };

  outputs = { self, nixpkgs, home-manager, nix-flatpak, dms, dgop, tardbot, rivalcfg-src, grimoire, ... }@inputs:
    let
      system = "x86_64-linux";

      # ----------------------------------------------------------------
      # Edit these two to match your machine / account.
      # ----------------------------------------------------------------
      hostname = "radzieckaMaszyna";
      username = "mieciu";

      serverHostname = "radzieckaMaszyna2";

      # Temporary server ("serverTemp" profile): Ryzen 5 3600, 16 GB RAM,
      # GTX 1660. Shares modules/server with the long-lived server.
      serverTempHostname = "radzieckaMaszyna3";

      # Both servers use the same home-manager profile and tardbot module;
      # only the host module and the hostname differ.
      mkServer = serverName: hostModule: nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs username; hostname = serverName; };
        modules = [
          hostModule

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs username; };
            home-manager.users.${username} = import ./home/server.nix;
            home-manager.backupFileExtension = "hm-bak";
          }

          tardbot.nixosModules.default
        ];
      };
    in
    {
      nixosConfigurations.${hostname} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = { inherit inputs username hostname; };
        modules = [
          ./hosts/desktop/configuration.nix

          ({ pkgs, ... }: {
            nixpkgs.overlays = [ grimoire.overlays.default ];

            environment.systemPackages = [
              pkgs.grimoire
              (pkgs.python3Packages.buildPythonApplication {
                pname = "rivalcfg";
                version = "git";
                src = rivalcfg-src;
                pyproject = true;
                build-system = [ pkgs.python3Packages.flit-core ];
                dependencies = [ pkgs.python3Packages.hidapi ];
                doCheck = false;
              })
            ];

            services.udev.extraRules = ''
              SUBSYSTEM=="usb", ATTRS{idVendor}=="1038", TAG+="uaccess"
              KERNEL=="hidraw*", ATTRS{idVendor}=="1038", TAG+="uaccess"
            '';
          })

          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.extraSpecialArgs = { inherit inputs username; };
            home-manager.users.${username} = import ./home/home.nix;
            home-manager.backupFileExtension = "hm-bak";
          }

          nix-flatpak.nixosModules.nix-flatpak

          tardbot.nixosModules.default
        ];
      };

      # Headless long-lived server (BIOS/GRUB, SATA disk). No desktop or GPU;
      # home-manager is just atuin.
      nixosConfigurations.${serverHostname} = mkServer serverHostname ./hosts/server/configuration.nix;

      # Temporary server ("serverTemp"): same baseline, but with an NVIDIA
      # GTX 1660. Its hardware-configuration.nix currently reuses the
      # radzieckaMaszyna2 drive's UUIDs until the real one is committed.
      nixosConfigurations.${serverTempHostname} = mkServer serverTempHostname ./hosts/server-temp/configuration.nix;

      nixosConfigurations.waydroid-vm = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [ ./hosts/waydroid-vm/configuration.nix ];
      };
    };
}