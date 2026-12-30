{
  config,
  inputs,
  lib,
  withSystem,
  ...
}:
let
  inherit (lib) types mkOption;
  inherit (config) features;

  # New homes. An existing home pins its own; changing it later rewrites stateful defaults.
  defaultHomeStateVersion = "26.11";

  # Features, machines, users on a machine and standalone homes all share this shape.
  shape = id: {
    options = {
      id = mkOption {
        type = types.str;
        default = id;
        readOnly = true;
        internal = true;
      };
      includes = mkOption {
        type = types.listOf types.raw;
        default = [ ];
        description = "Features pulled in alongside this one.";
      };
      nixos = mkOption {
        type = types.deferredModule;
        default = { };
        description = "NixOS half.";
      };
      homeManager = mkOption {
        type = types.deferredModule;
        default = { };
        description = "home-manager half.";
      };
    };
  };

  hostType = types.submodule (
    { name, ... }:
    let
      host = name;
    in
    {
      imports = [ (shape "host:${host}") ];
      options.users = mkOption {
        type = types.attrsOf (types.submodule ({ name, ... }: shape "user:${name}@${host}"));
        default = { };
        description = "Users on this machine. What they list applies its home half to them only.";
      };
    }
  );

  systemHostType = types.submodule (
    { name, ... }:
    let
      host = name;
    in
    {
      imports = [ (shape "systemHost:${host}") ];
      options = {
        system = mkOption {
          type = types.str;
          description = "System the system-manager configuration is built for.";
        };
        systemManager = mkOption {
          type = types.deferredModule;
          default = { };
          description = "system-manager half.";
        };
        users = mkOption {
          type = types.attrsOf (types.submodule ({ name, ... }: shape "user:${name}@${host}"));
          default = { };
          description = "Users on this machine. What they list applies its home half to them only.";
        };
      };
    }
  );

  homeType = types.submodule (
    { name, ... }:
    {
      imports = [ (shape "home:${name}") ];
      options.system = mkOption {
        type = types.str;
        description = "System the standalone home is built for.";
      };
    }
  );

  # Every feature reachable from `roots`, each one once.
  closure =
    roots:
    map (e: e.f) (
      builtins.genericClosure {
        startSet = map (f: {
          key = f.id;
          inherit f;
        }) roots;
        operator =
          e:
          map (f: {
            key = f.id;
            inherit f;
          }) e.f.includes;
      }
    );

  # Keyed, so the module system applies a half once even if it is reached twice.
  halves =
    class: roots:
    map (f: {
      key = "${f.id}/${class}";
      imports = [ f.${class} ];
    }) (closure roots);

  everywhere = user: lib.optional (features ? ${user}) features.${user};

  pkgsFor = system: withSystem system ({ pkgs, ... }: pkgs);
  inputsFor = system: withSystem system ({ inputs', ... }: inputs');

  mkHomeConfiguration =
    {
      user,
      system,
      modules,
    }:
    inputs.home-manager.lib.homeManagerConfiguration {
      pkgs = pkgsFor system;
      extraSpecialArgs.inputs' = inputsFor system;
      modules = modules ++ [
        {
          home = {
            username = lib.mkDefault user;
            homeDirectory = lib.mkDefault "/home/${user}";
            stateVersion = lib.mkDefault defaultHomeStateVersion;
          };
        }
      ];
    };

  # Standalone homes declared in `homes`, plus one recovery/eval home per
  # system-manager user so `homeConfigurations.<user>@<machine>` keeps working.
  standaloneHomes = lib.mapAttrs (
    name: home:
    let
      user = lib.head (lib.splitString "@" name);
    in
    mkHomeConfiguration {
      inherit user;
      inherit (home) system;
      modules = halves "homeManager" (everywhere user ++ [ home ]);
    }
  ) config.homes;

  systemHostHomes = lib.concatMapAttrs (
    hostName: host:
    lib.mapAttrs' (
      user: _:
      lib.nameValuePair "${user}@${hostName}" (mkHomeConfiguration {
        inherit user;
        inherit (host) system;
        modules = halves "homeManager" ([ host ] ++ everywhere user ++ [ host.users.${user} ]);
      })
    ) host.users
  ) config.systemHosts;
in
{
  options = {
    features = mkOption {
      type = types.lazyAttrsOf (types.submodule ({ name, ... }: shape "feature:${name}"));
      default = { };
      description = "Reusable features. `features.<user>` is what that user gets everywhere.";
    };
    hosts = mkOption {
      type = types.attrsOf hostType;
      default = { };
      description = "NixOS machines.";
    };
    systemHosts = mkOption {
      type = types.attrsOf systemHostType;
      default = { };
      description = "system-manager machines.";
    };
    homes = mkOption {
      type = types.attrsOf homeType;
      default = { };
      description = "Standalone home-manager configurations, named `<user>@<machine>`.";
    };
  };

  config = {
    flake-file.inputs.home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    flake = {
      nixosConfigurations = lib.mapAttrs (
        _: host:
        let
          users = lib.attrNames host.users;
          userRoots = user: everywhere user ++ [ host.users.${user} ];
        in
        inputs.nixpkgs.lib.nixosSystem {
          modules = [
            (
              { config, ... }:
              {
                nixpkgs.pkgs = lib.mkDefault (pkgsFor config.nixpkgs.hostPlatform.system);
              }
            )
          ]
          ++ halves "nixos" ([ host ] ++ lib.concatMap userRoots users)
          ++ lib.optional (users != [ ]) (
            { config, ... }:
            {
              imports = [ inputs.home-manager.nixosModules.home-manager ];
              home-manager = {
                useGlobalPkgs = lib.mkDefault true;
                useUserPackages = lib.mkDefault true;
                extraSpecialArgs.inputs' = inputsFor config.nixpkgs.hostPlatform.system;
                users = lib.genAttrs users (user: {
                  imports = halves "homeManager" ([ host ] ++ userRoots user) ++ [
                    {
                      home.stateVersion = lib.mkDefault defaultHomeStateVersion;
                    }
                  ];
                });
              };
            }
          );
        }
      ) config.hosts;

      systemConfigs = lib.mapAttrs (
        _: host:
        let
          users = lib.attrNames host.users;
          userRoots = user: everywhere user ++ [ host.users.${user} ];
        in
        inputs.system-manager.lib.makeSystemConfig {
          overlays = config.nixpkgs.overlays;
          modules = [
            host.systemManager
            {
              nixpkgs.hostPlatform = lib.mkDefault host.system;
              nixpkgs.config.allowUnfree = lib.mkDefault true;
            }
          ]
          ++ lib.optional (users != [ ]) (
            { ... }:
            {
              imports = [ inputs.home-manager.nixosModules.home-manager ];
              home-manager = {
                useGlobalPkgs = lib.mkDefault true;
                useUserPackages = lib.mkDefault true;
                backupFileExtension = lib.mkDefault "hm-bak";
                extraSpecialArgs.inputs' = inputsFor host.system;
                users = lib.genAttrs users (user: {
                  imports = halves "homeManager" ([ host ] ++ userRoots user) ++ [
                    {
                      home.stateVersion = lib.mkDefault defaultHomeStateVersion;
                    }
                  ];
                });
              };
            }
          );
        }
      ) config.systemHosts;

      homeConfigurations = standaloneHomes // systemHostHomes;
    };

    perSystem =
      { system, ... }:
      {
        checks =
          lib.mapAttrs' (name: nixos: lib.nameValuePair "nixos-${name}" nixos.config.system.build.toplevel) (
            lib.filterAttrs (
              _: nixos: nixos.config.nixpkgs.hostPlatform.system == system
            ) config.flake.nixosConfigurations
          )
          // lib.mapAttrs' (name: sys: lib.nameValuePair "system-${name}" sys) (
            lib.filterAttrs (name: _: config.systemHosts.${name}.system == system) config.flake.systemConfigs
          )
          // lib.mapAttrs' (name: home: lib.nameValuePair "home-${name}" home.activationPackage) (
            lib.filterAttrs (
              _: home: home.pkgs.stdenv.hostPlatform.system == system
            ) config.flake.homeConfigurations
          );
      };
  };
}
