{
  features.t3code.homeManager =
    { pkgs, ... }:
    {
      home.packages = [
        (pkgs.t3code.override {
          enableCodex = false;
        })
        # nixpkgs still ships 1.5.3. T3 Code requires 1.5.1+ and recommends 1.5.22+.
        (pkgs.antigravity-cli.overrideAttrs (_old: {
          version = "1.5.25";
          src = pkgs.fetchurl {
            url = "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.25-4542227695927296/linux-x64/cli_linux_x64.tar.gz";
            hash = "sha256-G0YCi1ecnhTd/zUsql2SGk6ca9gc36k2q0xI7FwhchA=";
          };
        }))
      ];
    };
}
