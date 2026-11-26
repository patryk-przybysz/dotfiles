{ inputs, ... }:
{
  # Control+scroll is a wheel axis. waywall cannot remap it, and Ninjabrain Bot
  # only records keys. keymapper turns one notch into F14/F15 while Niri's
  # focused window class is waywall. fkeys:basic_13-24 on Niri keeps those
  # keycodes named F14/F15 for Ninjabrain, which is outside waywall.
  # Without it the stock map calls them launch keys and Ninjabrain shows
  # 0xff45/0xff46 on the instance that reads keysyms. F13 stays middle click.
  features.mcsr.nixos =
    { lib, pkgs, ... }:
    {
      systemd.services.keymapperd = {
        description = "keymapper daemon";
        wantedBy = [ "multi-user.target" ];
        before = [ "display-manager.service" ];
        serviceConfig = {
          ExecStart = lib.getExe' pkgs.keymapper "keymapperd";
          Restart = "on-failure";
          RestartSec = 1;
        };
      };
    };

  features.mcsr.homeManager =
    {
      lib,
      pkgs,
      inputs',
      ...
    }:
    let
      mcsrPkgs = inputs'.mcsr.packages;

      # https://tesselslate.github.io/waywall/01_ninb.html (NixOS blank Swing window)
      ninjabrain-bot = mcsrPkgs.ninjabrain-bot.override {
        extraJavaArgs = [
          "-Dawt.useSystemAAFontSettings=on"
          "-Dswing.defaultlaf=javax.swing.plaf.metal.MetalLookAndFeel"
        ];
      };
    in
    {
      imports = [ inputs.mcsr.homeManagerModules.waywall ];

      home.packages = [ ninjabrain-bot ];

      systemd.user.services.keymapper = {
        Unit = {
          Description = "keymapper focus client";
          After = [ "graphical-session.target" ];
          PartOf = [ "graphical-session.target" ];
        };
        Install.WantedBy = [ "graphical-session.target" ];
        Service = {
          ExecStart = "${lib.getExe pkgs.keymapper} -u --no-tray --no-notify";
          Restart = "on-failure";
          RestartSec = 1;
        };
      };

      # Multi-file config: mcsr-nixos only ships init.lua (finalFile); siblings go here.
      # Store copies on purpose. DO NOT hot-reload by editing/cp into ~/.config/waywall
      # while Minecraft is running — waywall SIGSEGVs in config_vm_resume and MC dies
      # with exit 111 (ECONNREFUSED / compositor gone). Edit → nh os switch → relaunch.
      # Layout inspired by https://github.com/arjuncgore/waywall_generic_config
      #
      # waywall wrap --profile NAME does require("NAME"), so the file has to be
      # ~/.config/waywall/NAME.lua. The default instance still loads init.lua.
      home.file = {
        ".config/keymapper.conf".text = ''
          @forward-modifiers Control
          @skip-device /.*/
          @grab-device "AT Translated Set 2 keyboard"
          @grab-device "Compx 2.4G Wireless Receiver"
          @grab-device "Compx 2.4G Wireless Receiver Keyboard"
          @grab-device "Turtle Beach Burst II Air dongle Mouse"

          [class = "waywall"]
          Control{WheelUp} >> F14
          Control{WheelDown} >> F15
        '';
        ".config/xkb/symbols/mc".source = ./xkb/mc;
        ".config/waywall/settings.lua".source = ./settings.lua;
        ".config/waywall/remaps.lua".source = ./remaps.lua;
        ".config/waywall/extras.lua".source = ./extras.lua;
        ".config/waywall/draftout.lua".source = ./draftout.lua;
      };

      programs.waywall = {
        enable = true;
        config = {
          # https://github.com/Esensats/waywork
          enableWaywork = true;
          programs = [
            ninjabrain-bot
            mcsrPkgs.paceman-tracker
          ];
          files = {
            eye_overlay = ./resources/eye_overlay.png;
          };
          source = ./init.lua;
        };
      };
    };
}
