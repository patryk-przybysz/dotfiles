{ inputs, ... }:
{
  flake-file.inputs.noctalia.url = "github:noctalia-dev/noctalia/cachix";

  features.noctalia.homeManager =
    {
      config,
      pkgs,
      inputs',
      ...
    }:
    let
      wallpaperDir = "${config.home.homeDirectory}/Pictures/Wallpapers";
      wallpaperFile = "${wallpaperDir}/sylas.jpg";

      screenToolkitPackages = with pkgs; [
        hyprpicker
        grim
        slurp
        wl-clipboard
        imagemagick
        (tesseract5.override {
          enableLanguages = [
            "eng"
            "pol"
          ];
        })
      ];
    in
    {
      imports = [ inputs.noctalia.homeModules.default ];

      home.packages = screenToolkitPackages ++ [ pkgs.libnotify ];

      # Built-in local plugin source. Reports active state, which
      # yocraft/custom-shortcut cannot do.
      xdg.dataFile."noctalia/plugins/hotspot/plugin.toml".source = ./noctalia-hotspot/plugin.toml;
      xdg.dataFile."noctalia/plugins/hotspot/shortcut.luau".source = ./noctalia-hotspot/shortcut.luau;

      programs.noctalia = {
        enable = true;
        package = inputs'.noctalia.packages.default;

        settings = {
          notification = {
            enable_daemon = true;
            show_app_name = true;
            show_actions = true;
          };

          osd = {
            kinds = {
              media = false;
            };
          };
          theme = {
            mode = "dark";
            source = "builtin";
            builtin = "Catppuccin";
          };

          wallpaper = {
            enabled = true;
            fill_mode = "crop";
            directory = wallpaperDir;
            default.path = wallpaperFile;
          };

          location.address = "Gdansk, Poland";

          weather = {
            enabled = true;
            unit = "celsius";
          };

          shell = {
            time_format = "{:%a, %d %b %Y %H:%M}";
            font_family = "CommitMono Nerd Font";
            clipboard_enabled = true;
            clipboard_history_max_entries = 20;
            screenshot.directory = "${config.home.homeDirectory}/Pictures";
            umbriel_overview_type_to_launch_enabled = true;
            umbriel_overview_close_on_launch_enabled = true;
          };

          bar = {
            main = {
              position = "top";
              margin_edge = 8;
              margin_ends = 10;
              radius = 12;
              shadow = true;
              scale = 0.92;

              start = [
                "workspaces"
                "active_window"
              ];
              center = [
                "clock"
                "clock_weather_gap"
                "weather"
              ];
              end = [
                "media"
                "mic"
                "sysmon_gap"
                "volume"
                "sysmon_gap"
                "cpu"
                "sysmon_gap"
                "memory"
                "sysmon_gap"
                "battery"
                "actions_group_gap"
                "clipboard"
                "notifications"
                "tray"
                "session"
              ];
            };
          };

          dock = {
            enabled = true;
            position = "bottom";
            margin_edge = 8;
            margin_ends = 10;
            radius = 12;
            background_opacity = 0.88;
            shadow = false;
            auto_hide = false;
            smart_auto_hide = true;
            reserve_space = false;
            show_running = true;
            item_spacing = 6;
            icon_size = 44;
          };

          # Other features append their own plugins.
          plugins.enabled = [
            "alexander/screen-toolkit"
            "patryk/hotspot"
          ];

          plugin_settings."alexander/screen-toolkit" = {
            "selected-ocr-lang" = "eng+pol";
          };

          # The home tab shows at most 6 shortcuts. Hotspot replaces power profile.
          # Edit SSID, password, and channel in nm-connection-editor.
          control_center.shortcuts = [
            { type = "patryk/hotspot:shortcut"; }
            { type = "wifi"; }
            { type = "bluetooth"; }
            { type = "caffeine"; }
            { type = "nightlight"; }
            { type = "notification"; }
          ];

          widget = {
            clock = {
              format = "{:%a, %d %b %Y %H:%M}";
            };
            weather = {
              show_condition = false;
            };
            clock_weather_gap = {
              type = "spacer";
              length = 20;
            };
            sysmon_gap = {
              type = "spacer";
              length = 10;
            };
            actions_group_gap = {
              type = "spacer";
              length = 16;
            };
            mic = {
              type = "volume";
              device = "input";
            };
            media = {
              type = "media";
              hide_when_no_media = true;
            };
            cpu = {
              type = "sysmon";
              stat = "cpu_usage";
            };
            memory = {
              type = "sysmon";
              stat = "ram_used";
            };
          };
        };
      };
    };
}
