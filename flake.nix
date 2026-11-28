{
  description = "Full nixos configuration of home-manager";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";

    claude-cage = {
      url = "github:EniumRaphael/claude-cage";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    firefox-addons = {
      url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hytale-launcher = {
      url = "github:JPyke3/hytale-launcher-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };
    orca-slicer-flake = {
      url = "github:EniumRaphael/orca-slicer-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    hyprland = {
      url = "github:hyprwm/Hyprland";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixvim = {
      url = "github:EniumRaphael/nixvim";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      catppuccin,
      claude-cage,
      home-manager,
      nixpkgs,
      nixvim,
      orca-slicer-flake,
      zen-browser,
      ...
    }:
    let
      lib = nixpkgs.lib;

      overlays = [
        (final: prev: {
          lib = prev.lib // {
            patchUnfree =
              pkg:
              pkg.overrideAttrs (old: {
                meta = old.meta // {
                  license = (old.meta.license or { }) // {
                    free = true;
                  };
                };
              });
          };
        })
      ];
      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          inherit overlays;
        };

      mkHomeConfig =
        {
          system,
          modulePath,
          gpg ? null,
        }:
        let
          pkgs = pkgsFor system;
          sys = pkgs.stdenv.hostPlatform.system;
        in
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            catppuccin.homeModules.catppuccin
            modulePath
          ];
          extraSpecialArgs = {
            inherit inputs;
            gpgFingerprint = gpg;
            orca-slicer-pkg =
              if orca-slicer-flake.packages ? ${sys} then orca-slicer-flake.packages.${sys}.default else null;
            nixvim = nixvim.packages.${sys}.default;
            zen-browser = if zen-browser.packages ? ${sys} then zen-browser.packages.${sys}.default else null;
          };
        };

      hosts = {
        server = {
          system = "x86_64-linux";
          path = ./host/server.nix;
        };
        framework = {
          system = "x86_64-linux";
          path = ./host/framework.nix;
          gpg = "7E68D47EEEE816AB5C223E06C0D77521C860610C";
        };
        fix = {
          system = "x86_64-linux";
          path = ./host/fix.nix;
          gpg = "9C02772EE3CAB6F96C6FB1A2038B5AF60D32BEA1";
        };
        root = {
          system = "x86_64-linux";
          path = ./host/root.nix;
        };
        cluster = {
          system = "x86_64-linux";
          path = ./host/cluster.nix;
        };
        mac = {
          system = "aarch64-darwin";
          path = ./host/mac.nix;
        };
        asahi = {
          system = "aarch64-linux";
          path = ./host/asahi.nix;
        };
        rasberry = {
          system = "aarch64-linux";
          path = ./host/rasberry.nix;
        };
      };

    in
    {
      homeConfigurations = lib.mapAttrs (
        _: h:
        mkHomeConfig {
          system = h.system;
          modulePath = h.path;
          gpg = h.gpg;
        }
      ) hosts;

      homeModules = lib.mapAttrs (_: h: h.path) hosts;
      devShells =
        lib.genAttrs
          [
            "x86_64-linux"
            "aarch64-linux"
          ]
          (system: {
            default = claude-cage.devShells.${system}.default;
          });
    };
}
