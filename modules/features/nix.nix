let
  sharedSettings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];

    # Add to the default cache.nixos.org; do not replace it.
    extra-substituters = [
      "https://nix-community.cachix.org"
      "https://devenv.cachix.org"
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "devenv.cachix.org-1:w1c0WM8sbBS/+2QQVKqHsBrun/NoCVH2EHnumwgLc4I="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };
in
{
  features.nix = {
    nixos = {
      nix = {
        optimise.automatic = true;

        gc = {
          automatic = true;
          dates = "weekly";
          options = "--delete-older-than 14d";
        };

        settings = sharedSettings // {
          auto-optimise-store = true;
        };
      };
    };

    # Off on NixOS, where the OS already owns nix.conf. On for system-manager
    # (nix.enable defaults to false) and standalone homes (osConfig is null).
    homeManager =
      {
        lib,
        osConfig ? null,
        pkgs,
        ...
      }:
      lib.mkIf (!(osConfig != null && (osConfig.nix.enable or false))) {
        nix = {
          enable = lib.mkIf (osConfig != null) (lib.mkForce true);
          package = pkgs.nix;
          settings = {
            extra-experimental-features = sharedSettings.experimental-features;
            inherit (sharedSettings) extra-substituters extra-trusted-public-keys;
          };
        };
      };
  };
}
