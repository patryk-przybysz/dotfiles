{ inputs, ... }:
{
  flake-file.inputs.noctalia-greeter = {
    url = "github:noctalia-dev/noctalia-greeter";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  # Separate from the Noctalia shell so the login screen can be swapped
  # back to features.sddm without touching the bar.
  features.noctalia-greeter.nixos =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    {
      imports = [ inputs.noctalia-greeter.nixosModules.default ];

      # The greeter account cannot see home-manager fonts. Sync uses this face.
      fonts.packages = [ pkgs.nerd-fonts.commit-mono ];

      services.displayManager.noctalia-greeter = {
        enable = true;
        passwordless-sync-users = [ "patryk" ];
        settings =
          lib.optionalAttrs (config.services.displayManager.defaultSession != null) {
            session.default = config.services.displayManager.defaultSession;
          }
          // {
            user.default = "patryk";

            # Scheme, palette, wallpaper, and font stay unset so Noctalia Sync
            # can fill them. greeter.toml wins over sync.toml when both set a key.
            clock = {
              time_format = "{:%H:%M}";
              date_format = "%a, %d %b %Y";
            };

            keyboard.layout = "pl";

            # Match desktop pointer profile. The Compx DPI hwdb on this host is system-wide.
            pointer = {
              accel_profile = "flat";
              accel_speed = -0.9375;
            };
          };
      };
    };
}
