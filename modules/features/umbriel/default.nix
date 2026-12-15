{ inputs, ... }:
{
  # Track the CI-verified cachix branch without nixpkgs.follows so builds hit
  # noctalia.cachix.org (already configured in features.nix).
  flake-file.inputs.umbriel.url = "github:noctalia-dev/umbriel/cachix";

  features.umbriel = {
    nixos =
      { lib, ... }:
      {
        imports = [ inputs.umbriel.nixosModules.default ];

        programs.umbriel.enable = true;

        services = {
          displayManager.defaultSession = lib.mkDefault "umbriel";
          # Umbriel's NixOS module doesn't enable gnome-keyring (unlike Niri's).
          gnome.gnome-keyring.enable = lib.mkDefault true;
        };
      };

    homeManager =
      {
        config,
        lib,
        pkgs,
        ...
      }:
      let
        browser = config.home.sessionVariables.BROWSER or null;

        workspaceFocusBinds = builtins.listToAttrs (
          map (n: {
            name = "Mod+${toString n}";
            value = "workspace-switch --index ${toString n}";
          }) (lib.range 1 9)
        );

        workspaceMoveBinds = builtins.listToAttrs (
          map (n: {
            name = "Mod+Shift+${toString n}";
            value = "window-move-to-workspace --index ${toString n}";
          }) (lib.range 1 9)
        );

        columnToWorkspaceBinds = builtins.listToAttrs (
          map (n: {
            name = "Mod+Ctrl+${toString n}";
            value = "column-move-to-workspace --index ${toString n}";
          }) (lib.range 1 9)
        );
      in
      {
        imports = [ inputs.umbriel.homeModules.default ];

        home.packages = [ pkgs.playerctl ];

        programs.umbriel = {
          enable = true;
          # Installed system-wide by features.umbriel.nixos.
          package = null;

          settings = {
            general = {
              autostart = [ "noctalia" ];
              xwayland_native_resolution = true;
              show_cheatsheet = false;
            };

            output."eDP-2" = {
              scale = 1.5;
              vrr = "fullscreen";
            };

            appearance.blur.radius = 3;

            colors.border = {
              focused = "#b4befe99";
              unfocused = "#a1a1a166";
            };

            input = {
              keyboard = {
                layout = "pl";
                options = "fkeys:basic_13-24";
                numlock_toggle = true;
              };

              mouse = {
                accel_profile = "flat";
                sensitivity = -0.9375;
              };

              cursor = {
                theme = "Adwaita";
                size = 20;
              };
            };

            layout = {
              gap = 10;
              scrolling.center_underfull_strip = false;
            };

            window_rule = [
              {
                blur = true;
              }
              {
                match.app_id = "^dev\\.noctalia\\.Noctalia$";
                default_floating = true;
                default_floating_size_px = {
                  width = 1020;
                  height = 900;
                };
              }
              {
                match.app_id = "^dev\\.noctalia\\.UmbrielSharePicker$";
                default_floating = true;
                default_floating_size_px = {
                  width = 800;
                  height = 600;
                };
              }
              {
                match.app_id = "^dev\\.noctalia\\.UmbrielShortcuts$";
                default_floating = true;
                default_floating_size_px = {
                  width = 940;
                  height = 640;
                };
              }
              {
                match.title = "[Pp]icture.in.[Pp]icture|Obraz w obrazie";
                default_floating = true;
                default_maximize = false;
                default_focused = false;
                focus_on_activate = false;
                default_position = {
                  x = 20;
                  y = 20;
                  anchor = "bottom_right";
                };
              }
              {
                match.title = "^notificationtoasts_.+_desktop";
                default_position = {
                  x = 0;
                  y = 0;
                  anchor = "bottom_right";
                };
                default_focused = false;
                default_pinned = true;
              }
            ];

            # Keep the top bar unblurred (only widget pills show fill) and blur
            # floating Noctalia surfaces over live windows.
            layer_rule = [
              {
                match.namespace = "^noctalia-(notification|dock|panel|attached-panel|osd)$";
                blur = true;
                blur_ignore_alpha = 0.4;
                blur_popups = true;
                blur_optimized = false;
              }
            ];

            keybinds =
              workspaceFocusBinds
              // workspaceMoveBinds
              // columnToWorkspaceBinds
              // {
                # Launchers & apps
                "Mod+Space" = {
                  action = "spawn noctalia msg panel-toggle launcher";
                  repeat = false;
                };
                "Mod+X" = {
                  action = "spawn alacritty";
                  repeat = false;
                };
                "Mod+E" = {
                  action = "spawn thunar ${config.home.homeDirectory}";
                  repeat = false;
                };
                "XF86Explorer" = {
                  action = "spawn thunar ${config.home.homeDirectory}";
                  repeat = false;
                };
                "Mod+V" = {
                  action = "spawn noctalia msg panel-toggle clipboard";
                  repeat = false;
                };
                "Mod+Shift+C" = {
                  action = "spawn noctalia msg plugin alexander/screen-toolkit:service all colorPicker";
                  repeat = false;
                };
                "Mod+Shift+T" = {
                  action = "spawn noctalia msg plugin alexander/screen-toolkit:service all ocr";
                  repeat = false;
                };
                # Acer Nitro/Predator Sense key (hwdb maps scancode 0xf5 -> XF86Launch1)
                "XF86Launch1" = {
                  action = "spawn DAMX";
                  repeat = false;
                };

                # Screenshots (via Noctalia)
                "Print" = {
                  action = "spawn noctalia msg screenshot-region";
                  repeat = false;
                };
                "Mod+Shift+S" = {
                  action = "spawn noctalia msg screenshot-region";
                  repeat = false;
                };
                "Shift+Print" = {
                  action = "spawn noctalia msg screenshot-window";
                  repeat = false;
                };
                "Ctrl+Print" = {
                  action = "spawn noctalia msg screenshot-fullscreen";
                  repeat = false;
                };
                "Mod+Shift+A" = {
                  action = "spawn noctalia msg screenshot-annotate";
                  repeat = false;
                };

                # Media, volume & brightness (routed through Noctalia for OSD + lockscreen)
                "XF86AudioRaiseVolume" = {
                  action = "spawn noctalia msg volume-up";
                  allow_when_locked = true;
                };
                "XF86AudioLowerVolume" = {
                  action = "spawn noctalia msg volume-down";
                  allow_when_locked = true;
                };
                "XF86AudioMute" = {
                  action = "spawn noctalia msg volume-mute";
                  allow_when_locked = true;
                  repeat = false;
                };
                "XF86AudioMicMute" = {
                  action = "spawn noctalia msg mic-mute";
                  allow_when_locked = true;
                  repeat = false;
                };
                "XF86AudioPlay" = {
                  action = "spawn noctalia msg media toggle";
                  allow_when_locked = true;
                  repeat = false;
                };
                "XF86AudioNext" = {
                  action = "spawn noctalia msg media next";
                  allow_when_locked = true;
                };
                "XF86AudioPrev" = {
                  action = "spawn noctalia msg media previous";
                  allow_when_locked = true;
                };
                "XF86AudioStop" = {
                  action = "spawn playerctl stop";
                  allow_when_locked = true;
                  repeat = false;
                };
                "XF86MonBrightnessUp" = {
                  action = "spawn noctalia msg brightness-up";
                  allow_when_locked = true;
                };
                "XF86MonBrightnessDown" = {
                  action = "spawn noctalia msg brightness-down";
                  allow_when_locked = true;
                };

                # Session & help
                "Mod+L" = {
                  action = "spawn noctalia msg session lock";
                  repeat = false;
                };
                "Mod+Shift+Q" = {
                  action = "spawn noctalia msg panel-toggle session";
                  repeat = false;
                };
                "Mod+Shift+E" = {
                  action = "session-quit";
                  repeat = false;
                };
                "Mod+Shift+Slash" = {
                  action = "cheatsheet-toggle";
                  repeat = false;
                };
                "Mod+Shift+Escape" = {
                  action = "shortcuts-inhibit-toggle";
                  allow_when_inhibited = true;
                  repeat = false;
                };

                # Focus & movement
                "Mod+A" = "window-focus-left";
                "Mod+D" = "window-focus-right";
                "Mod+Left" = "window-focus-left";
                "Mod+Right" = "window-focus-right";
                "Mod+Up" = "window-focus-up";
                "Mod+Down" = "window-focus-down";
                "Mod+Shift+Left" = "column-move-left";
                "Mod+Shift+Right" = "column-move-right";
                "Mod+Shift+Up" = "window-move-up";
                "Mod+Shift+Down" = "window-move-down";
                "Mod+Comma" = "window-consume-left";
                "Mod+Period" = "window-consume-right";
                "Mod+Ctrl+Comma" = "window-consume-from-left";
                "Mod+Ctrl+Period" = "window-consume-from-right";

                # Resize
                "Mod+Minus" = "window-modify-primary-extent -0.05";
                "Mod+Equal" = "window-modify-primary-extent +0.05";
                "Mod+Ctrl+Minus" = "window-modify-secondary-extent -0.05";
                "Mod+Ctrl+Equal" = "window-modify-secondary-extent +0.05";
                "Mod+BracketLeft" = "window-cycle-primary-extent-back";
                "Mod+BracketRight" = "window-cycle-primary-extent";
                "Mod+C" = "column-center";

                # Window state, tabs, overview & scratchpad
                "Mod+Q" = {
                  action = "window-close";
                  repeat = false;
                };
                "Mod+F" = {
                  action = "window-toggle-fullscreen";
                  repeat = false;
                };
                "Mod+Ctrl+F" = {
                  action = "window-toggle-windowed-fullscreen";
                  repeat = false;
                };
                "Mod+T" = {
                  action = "window-toggle-maximize";
                  repeat = false;
                };
                "Mod+Shift+Space" = {
                  action = "window-toggle-floating";
                  repeat = false;
                };
                "Mod+Ctrl+Space" = {
                  action = "window-focus-switch-floating";
                  repeat = false;
                };
                "Mod+P" = {
                  action = "window-toggle-pinned";
                  repeat = false;
                };
                "Mod+W" = {
                  action = "column-toggle-tabbed";
                  repeat = false;
                };
                "Mod+Tab" = {
                  action = "overview-toggle";
                  repeat = false;
                };
                "Mod+Shift+Tab" = {
                  action = "overview-toggle spread";
                  repeat = false;
                };
                "Mod+Grave" = "scratchpad-toggle";
                "Mod+Shift+Grave" = {
                  action = "window-move-to-scratchpad";
                  repeat = false;
                };
                "Mod+Ctrl+Grave" = {
                  action = "window-restore-from-scratchpad";
                  repeat = false;
                };

                # Mouse wheel
                "Mod+WheelUp" = {
                  action = "workspace-previous";
                  cooldown_ms = 150;
                };
                "Mod+WheelDown" = {
                  action = "workspace-next";
                  cooldown_ms = 150;
                };
                "Mod+Ctrl+WheelUp" = "zoom-in";
                "Mod+Ctrl+WheelDown" = "zoom-out";
              }
              // lib.optionalAttrs (browser != null) {
                "Mod+B" = {
                  action = "spawn ${browser}";
                  repeat = false;
                };
                "XF86HomePage" = {
                  action = "spawn ${browser}";
                  repeat = false;
                };
              };
          };
        };
      };
  };
}
