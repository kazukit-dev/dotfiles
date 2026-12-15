---@meta

---Client actions are a snapshot of `rex -C gabi actions --json` from Rex.app 1.0.0 (2026-12-10).
---Core configuration APIs follow https://www.superlogical.com/rex/docs/reference/lua.
---@class Rex
rex = {}

---@class RexClient
rex.client = {}

---Session methods. `rex api describe session.<method>` lists their arguments.
---@type table<string, fun(args?: table): table?, string?>
rex.session = {}

---@class RexBlockModule
---@overload fun(target?: string, creator?: string): table?, string?
rex.block = {}

---@param creator string
---@param method string
---@param args? table
---@return table?, string?
function rex.block.call(creator, method, args) end

rex.layout = {}

---@param block { flavor: string, options?: { command?: string[], shell?: string, cwd?: string, initial_input?: string, exit?: { on_completion: boolean } } }
---@return table
function rex.layout.block(block) end

---@param ratio number
---@param a table
---@param b table
---@return table
function rex.layout.horizontal(ratio, a, b) end

---@param ratio number
---@param a table
---@param b table
---@return table
function rex.layout.vertical(ratio, a, b) end

---@class RexNumberAdjustmentOptions
---@field value? number
---@field increase? integer
---@field decrease? integer
---@field reset? boolean

---@class RexNumberValueAdjustment: RexNumberAdjustmentOptions
---@field value number

---@class RexNumberIncreaseAdjustment: RexNumberAdjustmentOptions
---@field increase integer

---@class RexNumberDecreaseAdjustment: RexNumberAdjustmentOptions
---@field decrease integer

---@class RexNumberResetAdjustment: RexNumberAdjustmentOptions
---@field reset boolean

---@alias RexNumberAdjustment RexNumberValueAdjustment|RexNumberIncreaseAdjustment|RexNumberDecreaseAdjustment|RexNumberResetAdjustment

---@overload fun(name: "client.window.close")
---@overload fun(name: "client.window.fullscreen.toggle")
---@overload fun(name: "client.close")
---@overload fun(name: "client.palette.toggle")
---@overload fun(name: "client.settings")
---@overload fun(name: "client.diagnostics")
---@overload fun(name: "client.onboarding")
---@overload fun(name: "client.permissions")
---@overload fun(name: "client.visibility.toggle")
---@overload fun(name: "client.quick_terminal.toggle")
---@overload fun(name: "client.version.copy")
---@overload fun(name: "client.debug.copy")
---@overload fun(name: "client.pair_device")
---@overload fun(name: "client.update.accept")
---@overload fun(name: "client.update.accept_when_idle")
---@overload fun(name: "client.update.check")
---@overload fun(name: "client.update.status")
---@overload fun(name: "client.update.install")
---@overload fun(name: "client.update.set_automation", args: { level: "notify"|"download"|"install" })
---@overload fun(name: "client.update.set_channel", args: { channel: "stable"|"preview"|"snapshot" })
---@overload fun(name: "client.notice.dismiss")
---@overload fun(name: "client.shortcuts.edit")
---@overload fun(name: "client.agents.setup")
---@overload fun(name: "client.server.restart")
---@overload fun(name: "client.url.open", args: { url: string })
---@overload fun(name: "session.new")
---@overload fun(name: "session.new.on_host")
---@overload fun(name: "session.switch")
---@overload fun(name: "session.select", args: { session_id: string, window_id?: string })
---@overload fun(name: "session.next")
---@overload fun(name: "session.previous")
---@overload fun(name: "session.rename")
---@overload fun(name: "session.close")
---@overload fun(name: "session.undo_close")
---@overload fun(name: "session.refresh")
---@overload fun(name: "session.collapse", args?: { session_id?: string })
---@overload fun(name: "session.expand", args?: { session_id?: string })
---@overload fun(name: "session.collapse_others", args?: { session_id?: string })
---@overload fun(name: "client.host.switch")
---@overload fun(name: "client.host.add")
---@overload fun(name: "client.host.remove")
---@overload fun(name: "client.host.disconnect", args?: { host?: string })
---@overload fun(name: "client.host.connect", args?: { host?: string })
---@overload fun(name: "client.host.forward_port")
---@overload fun(name: "client.tab.new")
---@overload fun(name: "client.tab.close")
---@overload fun(name: "client.tab.close_others")
---@overload fun(name: "client.tab.rename")
---@overload fun(name: "client.tab.next")
---@overload fun(name: "client.tab.previous")
---@overload fun(name: "client.tab.goto", args: { index: integer })
---@overload fun(name: "client.tab.move", args: { direction: "backward"|"forward" })
---@overload fun(name: "client.tab.move.backward")
---@overload fun(name: "client.tab.move.forward")
---@overload fun(name: "client.tab.move_to_new_window")
---@overload fun(name: "client.tab.move_to_previous_session")
---@overload fun(name: "client.tab.move_to_next_session")
---@overload fun(name: "client.tab.mute", args?: { muted?: boolean, window_id?: string })
---@overload fun(name: "client.tab.unread", args?: { block_id?: string, unread?: boolean, window_id?: string })
---@overload fun(name: "pane.split", args: { direction: "right"|"down"|"left"|"up"|"auto" })
---@overload fun(name: "pane.split.left")
---@overload fun(name: "pane.split.right")
---@overload fun(name: "pane.split.up")
---@overload fun(name: "pane.split.down")
---@overload fun(name: "pane.split.auto")
---@overload fun(name: "pane.focus", args: { direction: "left"|"right"|"up"|"down", wrap?: boolean })
---@overload fun(name: "pane.focus.left")
---@overload fun(name: "pane.focus.right")
---@overload fun(name: "pane.focus.up")
---@overload fun(name: "pane.focus.down")
---@overload fun(name: "pane.focus_next")
---@overload fun(name: "pane.focus_previous")
---@overload fun(name: "client.navigate.back")
---@overload fun(name: "client.navigate.forward")
---@overload fun(name: "pane.move", args: { direction: "left"|"right"|"up"|"down" })
---@overload fun(name: "pane.move.left")
---@overload fun(name: "pane.move.right")
---@overload fun(name: "pane.move.up")
---@overload fun(name: "pane.move.down")
---@overload fun(name: "pane.float")
---@overload fun(name: "pane.new_floating")
---@overload fun(name: "pane.minimize_floating")
---@overload fun(name: "pane.minimize_all_floating")
---@overload fun(name: "pane.zoom")
---@overload fun(name: "pane.close")
---@overload fun(name: "pane.close_others")
---@overload fun(name: "pane.balance")
---@overload fun(name: "pane.resize", args: { amount?: number, direction: "left"|"right"|"up"|"down" })
---@overload fun(name: "pane.move_to_new_tab")
---@overload fun(name: "pane.move_to_tab")
---@overload fun(name: "pane.go_to_directory")
---@overload fun(name: "pane.go_to")
---@overload fun(name: "pane.view_activity")
---@overload fun(name: "pane.insert_path")
---@overload fun(name: "pane.insert_photo")
---@overload fun(name: "pane.insert_file")
---@overload fun(name: "pane.copy_id")
---@overload fun(name: "pane.rename")
---@overload fun(name: "pane.paste")
---@overload fun(name: "pane.copy")
---@overload fun(name: "pane.select_all")
---@overload fun(name: "pane.copy_mode.enter")
---@overload fun(name: "pane.copy_mode.exit")
---@overload fun(name: "pane.copy_mode.move", args: { count?: integer, select?: boolean, to: "left"|"right"|"up"|"down"|"word_forward"|"word_backward"|"word_end"|"big_word_forward"|"big_word_backward"|"big_word_end"|"line_start"|"line_first_non_blank"|"line_end"|"screen_top"|"screen_middle"|"screen_bottom"|"half_page_up"|"half_page_down"|"page_up"|"page_down"|"scroll_up"|"scroll_down"|"history_top"|"history_bottom"|"paragraph_backward"|"paragraph_forward" })
---@overload fun(name: "pane.copy_mode.select", args: { mode: "char"|"line"|"block" })
---@overload fun(name: "pane.copy_mode.swap_ends")
---@overload fun(name: "pane.copy_mode.yank")
---@overload fun(name: "pane.copy_mode.copy_to_line_end")
---@overload fun(name: "pane.copy_mode.search", args: { direction: "forward"|"backward" })
---@overload fun(name: "pane.copy_mode.search_again", args: { direction: "same"|"opposite" })
---@overload fun(name: "pane.copy_mode.find", args: { direction: "forward"|"backward", till?: boolean })
---@overload fun(name: "pane.copy_mode.find_again", args: { direction: "same"|"opposite" })
---@overload fun(name: "pane.copy_mode.count", args: { digit: integer })
---@overload fun(name: "pane.send_key", args: { key: string })
---@overload fun(name: "client.key.forward")
---@overload fun(name: "client.prompt.previous")
---@overload fun(name: "client.prompt.next")
---@overload fun(name: "client.scroll.page_up")
---@overload fun(name: "client.scroll.page_down")
---@overload fun(name: "client.scroll.lines", args: { count: integer })
---@overload fun(name: "client.scroll.pages", args: { count: number })
---@overload fun(name: "client.scroll.top")
---@overload fun(name: "client.scroll.bottom")
---@overload fun(name: "client.quick_look")
---@overload fun(name: "client.mode.enter", args: { name: string, once?: boolean })
---@overload fun(name: "client.mode.exit")
---@overload fun(name: "client.mode.exit_all")
---@overload fun(name: "client.find.open")
---@overload fun(name: "client.find.next")
---@overload fun(name: "client.find.previous")
---@overload fun(name: "client.font.increase")
---@overload fun(name: "client.font.decrease")
---@overload fun(name: "client.font.reset")
---@overload fun(name: "client.sidebar.toggle")
---@overload fun(name: "client.sidebar.activity.toggle")
---@overload fun(name: "client.sidebar.activity.by_session")
---@overload fun(name: "client.sidebar.activity.by_priority")
---@overload fun(name: "client.sidebar.filter.focus")
---@overload fun(name: "client.tab_style.toggle")
---@overload fun(name: "client.toolbar.reveal")
---@overload fun(name: "client.pane_header.reveal")
---@overload fun(name: "client.theme.change", args?: { name?: string })
---@overload fun(name: "client.theme.import", args: { path: string })
---@overload fun(name: "client.appearance.switch_mode", args: { mode: "light"|"dark"|"toggle" })
---@overload fun(name: "client.config.copy_path")
---@overload fun(name: "client.config.reload")
---@overload fun(name: "client.setting.notifications.overview.position", args?: { value?: "top_left"|"top_center"|"top_right"|"bottom_left"|"bottom_center"|"bottom_right" })
---@overload fun(name: "client.setting.notifications.activity.tab_activity", args?: { value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.idle_in_activity", args?: { value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.system_notifications", args?: { value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.dock_badge", args?: { value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.sounds", args?: { value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.sound_volume", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.notifications.activity.status_working", args?: { dock_badge?: boolean, notifications?: boolean, sound?: boolean, sound_name?: "attention"|"warning"|"error"|"success"|"ready"|"loading"|"tap", tabs?: boolean, value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.status_blocked", args?: { dock_badge?: boolean, notifications?: boolean, sound?: boolean, sound_name?: "attention"|"warning"|"error"|"success"|"ready"|"loading"|"tap", tabs?: boolean, value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.status_error", args?: { dock_badge?: boolean, notifications?: boolean, sound?: boolean, sound_name?: "attention"|"warning"|"error"|"success"|"ready"|"loading"|"tap", tabs?: boolean, value?: boolean })
---@overload fun(name: "client.setting.notifications.activity.status_done", args?: { dock_badge?: boolean, notifications?: boolean, sound?: boolean, sound_name?: "attention"|"warning"|"error"|"success"|"ready"|"loading"|"tap", tabs?: boolean, value?: boolean })
---@overload fun(name: "client.setting.notifications.macos.terminal_notifications", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.appearance.scheme", args?: { value?: "auto"|"light"|"dark" })
---@overload fun(name: "client.setting.interface.appearance.style", args?: { value?: "glass"|"classic" })
---@overload fun(name: "client.setting.interface.appearance.tint", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.toolbar.layout", args?: { value?: "above"|"left"|"right" })
---@overload fun(name: "client.setting.interface.toolbar.auto_hide_toolbar", args?: { value?: "always_show"|"on_hover"|"hidden" })
---@overload fun(name: "client.setting.interface.tab_behavior.fill", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.tabs.color", args?: { value?: "always"|"active_panes"|"active_tabs"|"never" })
---@overload fun(name: "client.setting.interface.tabs.shell_icon_theme", args?: { value?: "default"|"theme"|"theme_accent" })
---@overload fun(name: "client.setting.interface.tabs.count", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.panes.density", args?: { value?: "comfortable"|"compact" })
---@overload fun(name: "client.setting.interface.panes.headers", args?: { value?: "always_show"|"on_hover"|"hidden" })
---@overload fun(name: "client.setting.interface.window.sidebar_text_size", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.window.window_width", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.window.sidebar_swipe", args?: { value?: "swipe"|"option_swipe"|"off" })
---@overload fun(name: "client.setting.interface.pane_padding.horizontal", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.pane_padding.vertical", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.pane_padding.color", args?: { value?: "off"|"automatic"|"always" })
---@overload fun(name: "client.setting.interface.pane_padding.program_background", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.active_panes.active_border", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.active_panes.active_border_color", args?: { value?: "accent"|"red"|"blue"|"green"|"yellow"|"cyan"|"magenta"|"text" })
---@overload fun(name: "client.setting.interface.active_panes.active_border_opacity", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.active_panes.active_border_animation", args?: { value?: "fade"|"move"|"off" })
---@overload fun(name: "client.setting.interface.inactive_panes.content_opacity", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.inactive_panes.surface_opacity", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.interface.splits_focus.autobalance", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.splits_focus.focus_follows_mouse", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.keyboard_trackpad.use_gestures", args?: { value?: boolean })
---@overload fun(name: "client.setting.interface.animation.style", args?: { value?: "snappy"|"natural"|"off" })
---@overload fun(name: "client.setting.interface.app_icon.selection", args?: { value?: "default"|"bright"|"twilight"|"vibe"|"shell"|"spook" })
---@overload fun(name: "client.setting.interface.app_icon.show_app_icon", args?: { value?: "dock_and_menu_bar"|"dock_only"|"menu_bar_only" })
---@overload fun(name: "client.setting.interface.launch.show_window", args?: { value?: boolean })
---@overload fun(name: "client.setting.themes.light.palette", args: { value: string })
---@overload fun(name: "client.setting.themes.light.extended_palette", args?: { value?: boolean })
---@overload fun(name: "client.setting.themes.dark.palette", args: { value: string })
---@overload fun(name: "client.setting.themes.dark.extended_palette", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.typography.font", args: { value: string })
---@overload fun(name: "client.setting.terminal.typography.size", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.terminal.typography.style", args: { value: string })
---@overload fun(name: "client.setting.terminal.typography.line_height", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.terminal.advanced_fonts.character_spacing", args: { value: string })
---@overload fun(name: "client.setting.terminal.advanced_fonts.ligatures", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.advanced_fonts.bold_italic", args?: { value?: "both"|"bold_only"|"italic_only"|"neither" })
---@overload fun(name: "client.setting.terminal.advanced_fonts.synthesize", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.advanced_fonts.smoothing", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.advanced_fonts.fallback_fonts", args: { value: string })
---@overload fun(name: "client.setting.terminal.colors.contrast", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.colors.palette", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.colors.display_p3", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.cursor.blink", args?: { value?: "off"|"slow"|"normal"|"fast"|"custom" })
---@overload fun(name: "client.setting.terminal.cursor.interval", args: RexNumberAdjustment)
---@overload fun(name: "client.setting.terminal.cursor.style", args?: { value?: "block"|"bar"|"underline" })
---@overload fun(name: "client.setting.terminal.cursor.force", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.cursor.shaders", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.cursor.shader", args?: { value?: "warp"|"sweep"|"comet"|"blaze"|"blaze_tapered"|"blaze_no_trail"|"rainbow"|"gradient"|"frozen" })
---@overload fun(name: "client.setting.terminal.keyboard.sequence_hints", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.keyboard.option", args?: { value?: "automatic"|"composes_characters"|"sends_alt"|"left_sends_alt"|"right_sends_alt" })
---@overload fun(name: "client.setting.terminal.scrolling.smooth", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.resizing.smooth", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.selection.copy_on_select", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.selection.play_animation_on_copy", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.selection.foreground", args?: { value?: "theme"|"cell_foreground"|"cell_background" })
---@overload fun(name: "client.setting.terminal.selection.background", args?: { value?: "theme"|"cell_foreground"|"cell_background" })
---@overload fun(name: "client.setting.terminal.selection.corners", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.links.custom_schemes", args?: { value?: "ask"|"always"|"never" })
---@overload fun(name: "client.setting.terminal.path_browser.recent_paths", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.titles.prefer_generated", args?: { value?: boolean })
---@overload fun(name: "client.setting.terminal.shell.command", args: { value: string })
---@overload fun(name: "client.setting.remote_hosts.ssh.agent", args?: { value?: "system"|"secretive"|"1password"|"bitwarden"|"yubikey_agent"|"gpg_agent"|"custom" })
---@overload fun(name: "client.setting.remote_hosts.ssh.custom_path", args: { value: string })
---@overload fun(name: "client.setting.developer.mode.enabled", args?: { value?: boolean })
---@overload fun(name: "client.setting.developer.experimental.terminal_anchor", args?: { value?: "top"|"bottom" })
---@overload fun(name: "client.setting.developer.experimental.new_quick_switcher", args?: { value?: boolean })
---@param name "client.window.new"
function rex.client.queue(name) end

---@class RexActionContext
---@field session_id? string
---@field block_id? string
---@field client_id? string
---@field origin? 'key'|'palette'|'api'|'script'
---@field server? string

---@class RexKeyEvent
---@field keybinding string
---@field prefix? string[]

---@class RexAction
---@field name string
---@field title string
---@field run fun(ctx: RexActionContext, args: table): any
---@field description? string
---@field category? string
---@field keywords? string
---@field args? table
---@field repeats? boolean

---@class RexBinding
---@field key string
---@field mode? string
---@field action? string
---@field args? table
---@field source? string

---@class RexModeOptions
---@field exclusive? boolean

---@overload fun(key: string, fn: fun(ctx: RexActionContext, ev: RexKeyEvent): boolean?)
---@param key string
---@param action string
---@param args? table
function rex.bind(key, action, args) end

---@overload fun(binding: RexBinding): integer
---@overload fun(mode: { mode: string }): integer
---@param key string
---@param action? string
---@return integer
function rex.unbind(key, action) end

---@param action RexAction
function rex.action(action) end

---@param name string
---@param options RexModeOptions
function rex.mode(name, options) end

---@param name string
---@param args? table
---@return any result
---@return string? error
function rex.invoke(name, args) end

---@param method string
---@param args? table
---@return table? result
---@return string? error
function rex.call(method, args) end

---@class RexExecResult
---@field ok boolean
---@field code? integer
---@field signal? string
---@field stdout string
---@field stderr string
---@field timed_out boolean

---@param argv string[]
---@param opts? { cwd?: string, env?: table<string, string>, clear_env?: boolean, stdin?: string, timeout?: number, stdout?: boolean, stderr?: boolean, text?: boolean }
---@return RexExecResult? result
---@return string? error
function rex.exec(argv, opts) end

rex.ui = {}

---@alias RexPickItem string|{ id: string, title?: string, subtitle?: string, icon?: string, detail?: string, selected?: boolean }

---@param opts { title: string, items: RexPickItem[], placeholder?: string, value?: string, confirm?: string, timeout?: number, multiple?: boolean, allow_other?: boolean }
---@return any? choice
---@return string? reason
function rex.ui.pick(opts) end

---@param opts { title: string, placeholder?: string, value?: string, confirm?: string, timeout?: number }
---@return string? text
---@return string? reason
function rex.ui.input(opts) end
