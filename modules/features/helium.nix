{
  flake-file.inputs.helium = {
    url = "github:schembriaiden/helium-browser-nix-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  features.helium.homeManager =
    {
      inputs',
      lib,
      pkgs,
      ...
    }:
    let
      desktop = "helium.desktop";

      # Expose core C++/NSS/GLib libs so opt-in downloaded components (e.g. Widevine)
      # can resolve dynamic dependencies cleanly on NixOS without mutating the store.
      helium = pkgs.symlinkJoin {
        name = "helium-wrapped";
        paths = [ inputs'.helium.packages.default ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram "$out/bin/helium" \
            --prefix LD_LIBRARY_PATH : ${
              lib.makeLibraryPath [
                pkgs.stdenv.cc.cc.lib
                pkgs.nss
                pkgs.nspr
                pkgs.glib
              ]
            }
        '';
      };

      # Matches Noctalia's builtin Tokyo-Night palette:
      # surface (#1a1b26), surfaceContainer (#24283b), onSurface (#c0caf5),
      # onSurfaceVariant (#9aa5ce), outlineVariant (#353d57), primary (#7aa2f7).
      tokyoNightTheme = {
        manifest_version = 3;
        name = "Noctalia Tokyo Night";
        description = "Exact match for Noctalia's builtin Tokyo-Night palette";
        version = "1.0.0";
        theme.colors = {
          frame = [
            26
            27
            38
          ];
          frame_inactive = [
            26
            27
            38
          ];
          frame_incognito = [
            53
            61
            87
          ];
          frame_incognito_inactive = [
            53
            61
            87
          ];
          bookmark_text = [
            192
            202
            245
          ];
          tab_background_text = [
            154
            165
            206
          ];
          tab_background_text_inactive = [
            154
            165
            206
          ];
          tab_background_text_incognito = [
            192
            202
            245
          ];
          tab_background_text_incognito_inactive = [
            154
            165
            206
          ];
          tab_text = [
            192
            202
            245
          ];
          toolbar = [
            36
            40
            59
          ];
          toolbar_button_icon = [
            192
            202
            245
          ];
          omnibox_text = [
            192
            202
            245
          ];
          omnibox_background = [
            26
            27
            38
          ];
          ntp_background = [
            26
            27
            38
          ];
          ntp_link = [
            122
            162
            247
          ];
          ntp_text = [
            192
            202
            245
          ];
          button_background = [
            26
            27
            38
          ];
        };
      };
    in
    {
      home = {
        packages = [ helium ];
        sessionVariables.BROWSER = lib.mkDefault "helium";
      };

      xdg.dataFile."helium/themes/tokyo-night/manifest.json".text = builtins.toJSON tokyoNightTheme;

      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "text/html" = lib.mkDefault desktop;
          "x-scheme-handler/http" = lib.mkDefault desktop;
          "x-scheme-handler/https" = lib.mkDefault desktop;
          "x-scheme-handler/about" = lib.mkDefault desktop;
          "x-scheme-handler/unknown" = lib.mkDefault desktop;
        };
      };
    };
}
