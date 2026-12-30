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
      options = {
        kind = mkOption {
          type = types.enum [
            "nixos"
            "system-manager"
          ];
          default = "nixos";
          description = "System builder for this machine.";
        };
        systemManager = mkOption {
          type = types.deferredModule;
          default = { };
          description = "system-manager half (when `kind = \"system-manager\"`).";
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

  hostsOf = kind: lib.filterAttrs (_: host: host.kind == kind) config.hosts;

  # NixOS hostPlatform is an attrset; system-manager may use a string or attrset.
  hostSystem = cfg: cfg.nixpkgs.hostPlatform.system or cfg.nixpkgs.hostPlatform;

  homeManagerModules =
    host:
    let
      users = lib.attrNames host.users;
      userRoots = user: everywhere user ++ [ host.users.${user} ];
    in
    { config, ... }:
    {
      imports = [ inputs.home-manager.nixosModules.home-manager ];
      home-manager = {
        useGlobalPkgs = lib.mkDefault true;
        useUserPackages = lib.mkDefault true;
        backupFileExtension = lib.mkDefault "hm-bak";
        extraSpecialArgs.inputs' = inputsFor (hostSystem config);
        users = lib.genAttrs users (user: {
          imports = halves "homeManager" ([ host ] ++ userRoots user) ++ [
            {
              home.stateVersion = lib.mkDefault defaultHomeStateVersion;
            }
          ];
        });
      };
    };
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
      description = "NixOS and system-manager machines.";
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

    flake-file.inputs.system-manager = {
      url = "github:numtide/system-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.userborn.inputs.systems.follows = "systems";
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
          ++ lib.optional (users != [ ]) (homeManagerModules host);
        }
      ) (hostsOf "nixos");

      systemConfigs = lib.mapAttrs (
        _: host:
        let
          users = lib.attrNames host.users;
        in
        inputs.system-manager.lib.makeSystemConfig {
          overlays = config.nixpkgs.overlays;
          modules = [
            (
              { system-manager, ... }:
              {
                nixpkgs.config.allowUnfree = lib.mkDefault true;
                # Beats system-manager's mkDefault true; a host can still set true.
                services.userborn.enable = lib.mkOverride 900 false;
                environment.systemPackages = [ system-manager ];
                users.users = lib.genAttrs users (_: {
                  isNormalUser = lib.mkDefault true;
                });
              }
            )
            host.systemManager
          ]
          ++ lib.optional (users != [ ]) (homeManagerModules host);
        }
      ) (hostsOf "system-manager");

      homeConfigurations = lib.mapAttrs (
        name: home:
        let
          user = lib.head (lib.splitString "@" name);
        in
        inputs.home-manager.lib.homeManagerConfiguration {
          pkgs = pkgsFor home.system;
          extraSpecialArgs.inputs' = inputsFor home.system;
          modules = halves "homeManager" (everywhere user ++ [ home ]) ++ [
            {
              home = {
                username = lib.mkDefault user;
                homeDirectory = lib.mkDefault "/home/${user}";
                stateVersion = lib.mkDefault defaultHomeStateVersion;
              };
            }
          ];
        }
      ) config.homes;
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
            lib.filterAttrs (_: sys: hostSystem sys.config == system) config.flake.systemConfigs
          )
          // lib.mapAttrs' (name: home: lib.nameValuePair "home-${name}" home.activationPackage) (
            lib.filterAttrs (name: _: config.homes.${name}.system == system) config.flake.homeConfigurations
          );
      };
  };
}
