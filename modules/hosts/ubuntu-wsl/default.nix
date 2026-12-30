{ config, ... }:
{
  flake-file.inputs.system-manager = {
    url = "github:numtide/system-manager";
    inputs.nixpkgs.follows = "nixpkgs";
    inputs.userborn.inputs.systems.follows = "systems";
  };

  systemHosts.ubuntu-wsl = {
    system = "x86_64-linux";

    users.patryk = {
      includes = with config.features; [
        cpp
        podman
        python
        rust
      ];

      homeManager =
        { lib, pkgs, ... }:
        {
          home.stateVersion = "25.05";

          # Not yet modularized
          home.packages = with pkgs; [
            ormolu
            devcontainer
            typst
            oci-cli
            terraform
            ffmpeg
            yt-dlp
          ];

          # system-manager leaves nix.enable at false so it does not take over
          # /etc/nix/nix.conf from the existing multi-user install. Home Manager
          # would otherwise inherit that false and drop these user settings.
          nix = {
            enable = lib.mkForce true;
            package = pkgs.nix;
            settings = {
              extra-experimental-features = [
                "nix-command"
                "flakes"
              ];
              auto-optimise-store = true;
              extra-substituters = [
                "https://nix-community.cachix.org"
                "https://devenv.cachix.org"
              ];
              extra-trusted-public-keys = [
                "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
                "devenv.cachix.org-1:w1c0WM8sbBS/+2QQVKqHsBrun/NoCVH2EHnumwgLc4I="
              ];
            };
          };
        };
    };

    systemManager =
      { pkgs, ... }:
      {
        services.userborn.enable = true;

        security.wrappers = {
          newuidmap = {
            setuid = true;
            owner = "root";
            group = "root";
            source = "${pkgs.shadow.out}/bin/newuidmap";
          };
          newgidmap = {
            setuid = true;
            owner = "root";
            group = "root";
            source = "${pkgs.shadow.out}/bin/newgidmap";
          };
        };

        users.users.patryk = {
          isNormalUser = true;
          home = "/home/patryk";
          shell = pkgs.bash;
          extraGroups = [
            "libvirt"
          ];
        };
      };
  };
}
