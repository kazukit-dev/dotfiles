local config_home = os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")

rex.action({
	name = "apply_settings",
	title = "Apply appearance settings",
	run = function()
		dofile(config_home .. "/rex/lua/settings.lua")
	end,
})
