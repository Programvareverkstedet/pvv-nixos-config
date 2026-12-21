{
  description = "PVV System flake";

  inputs = {
    nixpkgs.url = "https://nixos.org/channels/nixos-26.11-small/nixexprs.tar.zst";
    nixpkgs-unstable.url = "https://nixos.org/channels/nixos-unstable-small/nixexprs.tar.zst";

    sops-nix.url = "github:Mic92/sops-nix/master";
    sops-nix.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko/v1.13.0";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    nix-topology.url = "github:oddlama/nix-topology/main";
    nix-topology.inputs.nixpkgs.follows = "nixpkgs";

    pvv-nettsiden.url = "git+https://git.pvv.ntnu.no/Projects/nettsiden.git?ref=main";
    pvv-nettsiden.inputs.nixpkgs.follows = "nixpkgs";

    nettsiden-ssg.url = "git+https://git.pvv.ntnu.no/Projects/nettsiden-ssg.git?ref=main";
    nettsiden-ssg.inputs.nixpkgs.follows = "nixpkgs";

    pvv-calendar-bot.url = "git+https://git.pvv.ntnu.no/Projects/calendar-bot.git?ref=main";
    pvv-calendar-bot.inputs.nixpkgs.follows = "nixpkgs";

    dibbler.url = "git+https://git.pvv.ntnu.no/Projects/dibbler.git?ref=main";
    dibbler.inputs.nixpkgs.follows = "nixpkgs";

    worblehat.url = "git+https://git.pvv.ntnu.no/Projects/worblehat.git?ref=main";
    worblehat.inputs.nixpkgs.follows = "nixpkgs";

    matrix-next.url = "github:D4ndellion/nixos-matrix-modules/master";
    # matrix-next.url = "github:D4ndellion/nixos-matrix-modules/socket-activation-poc";
    matrix-next.inputs.nixpkgs.follows = "nixpkgs";

    nix-gitea-themes.url = "git+https://git.pvv.ntnu.no/Drift/nix-gitea-themes.git?ref=main";
    nix-gitea-themes.inputs.nixpkgs.follows = "nixpkgs";

    ssp-theme = {
      url = "git+https://git.pvv.ntnu.no/Drift/ssp-theme.git?ref=master";
      flake = false;
    };

    minecraft-heatmap.url = "git+https://git.pvv.ntnu.no/Projects/minecraft-heatmap.git?ref=main";
    minecraft-heatmap.inputs.nixpkgs.follows = "nixpkgs";

    roowho2.url = "git+https://git.pvv.ntnu.no/Projects/roowho2.git?ref=main&rev=fb1339624b83ade29d9d52afbce8e39a5e580507";
    roowho2.inputs.nixpkgs.follows = "nixpkgs";

    greg-ng.url = "git+https://git.pvv.ntnu.no/Grzegorz/greg-ng.git?ref=main";
    greg-ng.inputs.nixpkgs.follows = "nixpkgs-unstable";
    gergle.url = "git+https://git.pvv.ntnu.no/Grzegorz/gergle.git?ref=main";
    gergle.inputs.nixpkgs.follows = "nixpkgs-unstable";
    grzegorz-clients.url = "git+https://git.pvv.ntnu.no/Grzegorz/grzegorz-clients.git?ref=master";
    grzegorz-clients.inputs.nixpkgs.follows = "nixpkgs";

    minecraft-kartverket.url = "git+https://git.pvv.ntnu.no/Projects/minecraft-kartverket.git?ref=main";
    minecraft-kartverket.inputs.nixpkgs.follows = "nixpkgs";

    qotd.url = "git+https://git.pvv.ntnu.no/Projects/qotd.git?ref=main";
    qotd.inputs.nixpkgs.follows = "nixpkgs";

    bro.url = "git+https://git.pvv.ntnu.no/Projects/bro.git?ref=main";
    bro.inputs.nixpkgs.follows = "nixpkgs";
    passwd2systemd-users.url = "git+https://git.pvv.ntnu.no/Projects/passwd2systemd-users.git?ref=main";
    passwd2systemd-users.inputs.nixpkgs.follows = "nixpkgs";

    delete-your-element.url = "git+https://git.pvv.ntnu.no/Drift/delete-your-element.git?ref=main";
    delete-your-element.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = {
    self,
    nixpkgs,
    nixpkgs-unstable,
    ...
  } @ inputs: let
    inherit (nixpkgs) lib;
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "aarch64-darwin"
    ];
    forAllSystems = f: lib.genAttrs systems f;
    allMachines = builtins.attrNames self.nixosConfigurations;
    importantMachines = [
      "bekkalokk"
      "bicep"
      "georg"
      "ildkule"
      "kommode"
      "lupine-1"
      "skrot"
    ];
  in {
    inputs = lib.mapAttrs (_: src: src.outPath) inputs;

    pkgs = forAllSystems (system:
      import nixpkgs {
        inherit system;
        config.allowUnfreePredicate = pkg:
          builtins.elem (lib.getName pkg)
          [
            "cuda_cccl"
            "cuda_cudart"
            "cuda_nvcc"
            "cuda_nvrtc"
            "libcublas"
            "nvidia-kernel-modules"
            "nvidia-settings"
            "nvidia-x11"
          ];
      });

    apps = forAllSystems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      gitea-workflows = {
        type = "app";
        meta.description = "Run all gitea workflows locally";
        program = toString (pkgs.writeShellScript "pvv-nixos-config-run-gitea-worflows" ''
          ${lib.getExe pkgs.gitea-actions-runner} exec -i node:current-trixie
        '');
      };
    });

    nixosConfigurations = let
      nixosConfig = nixpkgs: name: configurationPath: extraArgs @ {
        localSystem ? "x86_64-linux", # buildPlatform
        crossSystem ? "x86_64-linux", # hostPlatform
        specialArgs ? {},
        modules ? [],
        overlays ? [],
        enableDefaults ? true,
        unfreePackages ? [],
        ...
      }: let
        commonPkgsConfig =
          {
            config.allowUnfreePredicate = pkg:
              builtins.elem (lib.getName pkg)
              ([
                # Add globally allowed unfree packages
              ] ++ unfreePackages);
            overlays =
              (lib.optionals enableDefaults [
                # Global overlays go here
                inputs.roowho2.overlays.default
                (final: prev: {
                  inherit (import nixpkgs-unstable (
                    if localSystem != crossSystem
                    then {
                      inherit localSystem crossSystem;
                    }
                    else {
                      system = crossSystem;
                    })) mjolnir;
                })
              ])
              ++ overlays;
          }
          // (
            if localSystem != crossSystem
            then {
              inherit localSystem crossSystem;
            }
            else {
              system = crossSystem;
            }
          );
        pkgs = import nixpkgs commonPkgsConfig;
        unstablePkgs = import nixpkgs-unstable commonPkgsConfig;
      in
        lib.nixosSystem (
          lib.recursiveUpdate
          {
            system = crossSystem;

            inherit pkgs;

            specialArgs =
              {
                inherit inputs unstablePkgs;
                values = import ./values.nix;
                fp = path: ./${path};
              }
              // specialArgs;

            modules =
              [
                {
                  networking.hostName = lib.mkDefault name;
                }
                configurationPath
              ]
              ++ (lib.optionals enableDefaults [
                inputs.sops-nix.nixosModules.sops
                inputs.roowho2.nixosModules.default
                self.nixosModules.emergency-access-ramdisk
                self.nixosModules.firewall-egress
                self.nixosModules.python-http-handlers
                self.nixosModules.rsync-pull-targets
              ])
              ++ modules;
          }
          (removeAttrs extraArgs [
            "localSystem"
            "crossSystem"
            "modules"
            "overlays"
            "specialArgs"
            "enableDefaults"
            "unfreePackages"
          ])
        );

      stableNixosConfig = name: extraArgs:
        nixosConfig nixpkgs name ./hosts/${name}/configuration.nix extraArgs;
    in
      {
        bicep = stableNixosConfig "bicep" {
          modules = [
            inputs.disko.nixosModules.disko
            inputs.matrix-next.nixosModules.default
            inputs.pvv-calendar-bot.nixosModules.default
            inputs.minecraft-heatmap.nixosModules.default
            self.nixosModules.gickup
            self.nixosModules.hugepages
            self.nixosModules.matrix-ooye
          ];
          overlays = [
            inputs.pvv-calendar-bot.overlays.default
            inputs.minecraft-heatmap.overlays.default
            inputs.delete-your-element.overlays.default
          ];
        };
        bekkalokk = stableNixosConfig "bekkalokk" {
          overlays = [
            (final: prev: {
              mediawiki-extensions = final.callPackage ./packages/mediawiki-extensions {};
              simplesamlphp = final.callPackage ./packages/simplesamlphp {};
            })
            inputs.pvv-nettsiden.overlays.default
            inputs.qotd.overlays.default
          ];
          modules = [
            inputs.disko.nixosModules.disko
            inputs.pvv-nettsiden.nixosModules.default
            inputs.nettsiden-ssg.nixosModules.default
            inputs.qotd.nixosModules.default
            self.nixosModules.robots-txt
          ];
        };
        ildkule = stableNixosConfig "ildkule" {
          modules = [
            inputs.disko.nixosModules.disko
          ];
        };
        skrot = stableNixosConfig "skrot" {
          modules = [
            self.nixosModules.drumknotty
            inputs.disko.nixosModules.disko
          ];
          overlays =
          [
            inputs.dibbler.overlays.default
            inputs.worblehat.overlays.default
          ];
        };
        shark = stableNixosConfig "shark" {};
        wenche = stableNixosConfig "wenche" {
          unfreePackages = [
            "nvidia-x11"
            "nvidia-settings"
            "nvidia-kernel-modules"
          ];
          modules = [ self.nixosModules.harmonia ];
        };
        sam = stableNixosConfig "sam" {
          modules = [ inputs.disko.nixosModules.disko ];
        };
        vrengern = stableNixosConfig "vrengern" {
          unfreePackages = [
            "nvidia-x11"
            "nvidia-settings"
            "nvidia-kernel-modules"
          ];
          modules = [ inputs.disko.nixosModules.disko ];
        };
        temmie = stableNixosConfig "temmie" {
          overlays = [
            inputs.bro.overlays.default
            inputs.passwd2systemd-users.overlays.default
          ];
          modules = [
            inputs.bro.nixosModules.default
          ];
        };
        gluttony = stableNixosConfig "gluttony" {
          overlays = [
            (final: prev: { bluemap = final.callPackage ./packages/bluemap.nix {}; })
          ];
          modules = [
            self.nixosModules.bluemap
            self.nixosModules.harmonia
          ];
        };

        kommode = stableNixosConfig "kommode" {
          overlays = [
            inputs.nix-gitea-themes.overlays.default

            # TODO: drop when gitea 29.0.0 is available in nixpkgs
            (final: prev: {
              gitea = final.callPackage ./packages/gitea.nix { inherit (prev) gitea; };
            })
          ];
          modules = [
            inputs.nix-gitea-themes.nixosModules.default
            inputs.disko.nixosModules.disko
            self.nixosModules.robots-txt
          ];
        };

        brzeczyszczykiewicz = stableNixosConfig "brzeczyszczykiewicz" {
          modules = [
            inputs.grzegorz-clients.nixosModules.grzegorz-webui
            inputs.gergle.nixosModules.default
            inputs.greg-ng.nixosModules.default
          ];
          overlays = [
            inputs.greg-ng.overlays.default
            inputs.gergle.overlays.default
          ];
        };
        georg = stableNixosConfig "georg" {
          unfreePackages = [
            "firefox-bin"
            "firefox-bin-unwrapped"
          ];
          modules = [
            inputs.grzegorz-clients.nixosModules.grzegorz-webui
            inputs.gergle.nixosModules.default
            inputs.greg-ng.nixosModules.default
          ];
          overlays = [
            inputs.greg-ng.overlays.default
            inputs.gergle.overlays.default
          ];
        };
      }
      // (let
        machineNames = map (i: "lupine-${toString i}") (lib.range 1 5);
        stableLupineNixosConfig = name: extraArgs:
          nixosConfig nixpkgs name ./hosts/lupine/configuration.nix extraArgs;
      in
        lib.genAttrs machineNames (name:
          stableLupineNixosConfig name {
            modules = [
              {networking.hostName = name;}
              inputs.disko.nixosModules.disko
            ];
            specialArgs.lupineName = name;
          }));

    nixosModules = {
      bluemap = ./modules/bluemap.nix;
      drumknotty = ./modules/drumknotty;
      emergency-access-ramdisk = ./modules/emergency-access-ramdisk;
      firewall-egress = ./modules/firewall-egress;
      gickup = ./modules/gickup;
      harmonia = ./modules/harmonia.nix;
      hugepages = ./modules/hugepages.nix;
      matrix-ooye = ./modules/matrix-ooye.nix;
      python-http-handlers = ./modules/python-http-handlers.nix;
      robots-txt = ./modules/robots-txt;
      rsync-pull-targets = ./modules/rsync-pull-targets.nix;
      snakeoil-certs = ./modules/snakeoil-certs.nix;
      snappymail = ./modules/snappymail.nix;
    };

    devShells = forAllSystems (system: {
      default = let
        pkgs = import nixpkgs-unstable {
          inherit system;
          overlays = [
            (final: prev: {
              inherit (inputs.disko.packages.${system}) disko;
            })
          ];
        };
      in
        pkgs.callPackage ./shell.nix {};
      cuda = let
        cuda-pkgs = import nixpkgs-unstable {
          inherit system;
          config = {
            allowUnfree = true;
            cudaSupport = true;
          };
        };
      in
        cuda-pkgs.callPackage ./shells/cuda.nix {};
    });

    packages = {
      "x86_64-linux" = let
        system = "x86_64-linux";
        pkgs = nixpkgs.legacyPackages.${system};
      in
        rec {
          default = important-machines;
          important-machines =
            pkgs.linkFarm "important-machines"
            (lib.getAttrs importantMachines self.packages.${system});
          all-machines =
            pkgs.linkFarm "all-machines"
            (lib.getAttrs allMachines self.packages.${system});

          simplesamlphp = pkgs.callPackage ./packages/simplesamlphp {};

          bluemap = pkgs.callPackage ./packages/bluemap.nix {};
        }
        //
        # Mediawiki extensions
        (lib.pipe null [
          (_: pkgs.callPackage ./packages/mediawiki-extensions {})
          (lib.flip removeAttrs ["override" "overrideDerivation"])
          (lib.mapAttrs' (name: lib.nameValuePair "mediawiki-${name}"))
        ])
        //
        # Machines
        lib.genAttrs allMachines
        (machine: self.nixosConfigurations.${machine}.config.system.build.toplevel.overrideAttrs (prev: {
          passthru =
            (prev.passthru or { })
            // self.nixosConfigurations.${machine}.config.system.build
            // {
              inherit (self.nixosConfigurations.${machine}) pkgs config;
              inherit (self.nixosConfigurations.${machine}.config.system.build) etc units vm;
            };
        }))
        //
        # Nix-topology
        (let
          topology' = import inputs.nix-topology {
            pkgs = import nixpkgs {
              inherit system;
              overlays = [
                inputs.nix-topology.overlays.default
                (final: prev: {
                  inherit (nixpkgs-unstable.legacyPackages.${system}) super-tiny-icons;
                })
              ];
            };

            specialArgs = {
              values = import ./values.nix;
            };

            modules = [
              ./topology
              {
                nixosConfigurations = lib.mapAttrs (_name: nixosCfg:
                  nixosCfg.extendModules {
                    modules = [
                      inputs.nix-topology.nixosModules.default
                      ./topology/service-extractors/greg-ng.nix
                      ./topology/service-extractors/postgresql.nix
                      ./topology/service-extractors/gitea-runners.nix
                    ];
                  })
                self.nixosConfigurations;
              }
            ];
          };
        in {
          topology = topology'.config.output;
          topology-png =
            pkgs.runCommand "pvv-config-topology-png" {
              nativeBuildInputs = [pkgs.writableTmpDirAsHomeHook];
            } ''
              mkdir -p "$out"
              for file in '${topology'.config.output}'/*.svg; do
                ${lib.getExe pkgs.imagemagick} -density 300 -background none "$file" "$out"/"$(basename "''${file%.svg}.png")"
              done
            '';
        });
    };
  };
}
