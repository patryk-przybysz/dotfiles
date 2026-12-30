{ config, ... }:
{
  hosts.ubuntu-wsl = {
    kind = "system-manager";
    includes = [ config.features.nix ];

    users.patryk = {
      includes = with config.features; [
        cpp
        podman
        python
        rust
      ];

      homeManager =
        { pkgs, ... }:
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
        };
    };

    systemManager =
      { pkgs, ... }:
      {
        nixpkgs.hostPlatform = "x86_64-linux";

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
      };
  };
}
