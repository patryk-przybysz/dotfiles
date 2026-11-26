{
  features.t3code.homeManager =
    { config, pkgs, ... }:
    {
      home.packages = [
        (pkgs.t3code.override {
          enableCodex = false;
        })
      ];
    };
}
