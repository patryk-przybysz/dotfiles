-- waywall wrap --profile draftout
-- Key remaps only. No mirrors, thin/wide/tall modes, or XKB layout.
-- https://github.com/tesselslate/waywall/blob/main/include/util/keycodes.h

local waywall = require("waywall")
local remaps = require("remaps")
local cfg = require("settings")

-- fullscreen_width/height apply only while the waywall window is fullscreen.
-- Niri's 1.5 scale otherwise reports the logical size (1707x1067).
waywall.listen("load", function()
	pcall(waywall.toggle_fullscreen)
end)

return {
	-- Required even with no key actions (waywall/config/config.c).
	actions = {},
	input = {
		remaps = remaps.remapped_kb,
	},
	window = {
		fullscreen_width = cfg.fullscreen[1],
		fullscreen_height = cfg.fullscreen[2],
	},
}
