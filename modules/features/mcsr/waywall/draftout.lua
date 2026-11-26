-- waywall wrap --profile draftout
-- Key remaps only. No mirrors, resolution modes, or XKB layout.
-- https://github.com/tesselslate/waywall/blob/main/include/util/keycodes.h

local remaps = require("remaps")

return {
	input = {
		remaps = remaps.remapped_kb,
	},
}
