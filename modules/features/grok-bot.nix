{
  flake-file.inputs.grok-bot = {
    url = "github:jordangarrison/grok-bot-flake";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  features.grok-bot.homeManager =
    { inputs', lib, ... }:
    let
      desktop = "grok-bot.desktop";
    in
    {
      home.packages = [ inputs'.grok-bot.packages.default ];

      # Home Manager manages mimeapps.list as a read-only symlink, so register
      # Grok Bot's OAuth/deep-link schemes declaratively.
      xdg.mimeApps = {
        enable = true;
        defaultApplications = {
          "x-scheme-handler/sand" = lib.mkDefault desktop;
          "x-scheme-handler/grokbot" = lib.mkDefault desktop;
        };
      };
    };
}
