{
  features.alacritty.homeManager = {
    programs.alacritty = {
      enable = true;
      settings = {
        font.normal.family = "CommitMono Nerd Font";
        # Matches Noctalia's builtin Tokyo-Night terminal palette.
        colors = {
          primary = {
            background = "#1a1b26";
            foreground = "#c0caf5";
          };
          cursor = {
            text = "#1a1b26";
            cursor = "#c0caf5";
          };
          selection = {
            text = "#c0caf5";
            background = "#283457";
          };
          normal = {
            black = "#15161e";
            red = "#f7768e";
            green = "#9ece6a";
            yellow = "#e0af68";
            blue = "#7aa2f7";
            magenta = "#bb9af7";
            cyan = "#7dcfff";
            white = "#a9b1d6";
          };
          bright = {
            black = "#414868";
            red = "#f7768e";
            green = "#9ece6a";
            yellow = "#e0af68";
            blue = "#7aa2f7";
            magenta = "#bb9af7";
            cyan = "#7dcfff";
            white = "#c0caf5";
          };
        };
      };
    };

    xdg.terminal-exec = {
      enable = true;
      settings.default = [ "Alacritty.desktop" ];
    };
  };
}
