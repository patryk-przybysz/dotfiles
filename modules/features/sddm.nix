{
  features.sddm.nixos =
    { pkgs, ... }:
    let
      catppuccinSddm = pkgs.catppuccin-sddm.override {
        flavor = "mocha";
        accent = "mauve";
      };
    in
    {
      services.displayManager.sddm = {
        enable = true;
        theme = "${catppuccinSddm}/share/sddm/themes/catppuccin-mocha-mauve";
      };
    };
}
