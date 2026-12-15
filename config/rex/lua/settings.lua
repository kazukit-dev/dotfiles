local config_dir =
	assert(debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)/"), "Cannot locate Rex settings directory")

rex.client.queue("client.setting.terminal.typography.font", { value = "Moralerspace Argon" })
rex.client.queue("client.setting.terminal.typography.size", { value = 18 })
rex.client.queue("client.setting.interface.window.sidebar_text_size", { value = 18 })
rex.client.queue("client.setting.interface.pane_padding.color", { value = "off" })
rex.client.queue("client.setting.terminal.colors.contrast", { value = true })
rex.client.queue("client.setting.developer.experimental.new_quick_switcher", { value = true })
rex.client.queue("client.theme.import", {
	path = config_dir .. "/../themes/Kanagawa Dragon",
})
