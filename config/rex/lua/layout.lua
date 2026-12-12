local terminal = "com.superlogical.terminal"
local shell = terminal .. ".shell"
local shells = { bash = true, fish = true, nu = true, sh = true, zsh = true }

local function pane(cwd, input)
	return rex.layout.block({
		flavor = shell,
		options = { cwd = cwd, initial_input = input and (input .. "\n") or nil },
	})
end

local function foreground(block_id)
	local process = rex.block.call(terminal, "process", { block_id = block_id })
	return process and process.foreground or {}
end

local function check(result, err)
	if not result then
		error(err, 0)
	end
	return result
end

rex.action({
	name = "dev_layout",
	title = "Open dev layout",
	description = "Open a tab with nvim, a shell, and claude in the focused pane's directory.",
	keywords = "layout dev editor agent claude nvim",
	run = function(ctx)
		local cwd = foreground(ctx.block_id).cwd
		local w = check(rex.session.new_window({
			layout = rex.layout.horizontal(
				0.5,
				rex.layout.vertical(0.7, pane(cwd, "nvim ."), pane(cwd)),
				pane(cwd, "claude")
			),
		}))
		rex.client.queue("session.select", { session_id = ctx.session_id, window_id = w.window_id })
		return { window_id = w.window_id }
	end,
})

rex.action({
	name = "dev_layout_here",
	title = "Apply dev layout here",
	description = "Split the focused pane into the dev layout: it becomes nvim, with a shell below and claude on the right.",
	keywords = "layout dev editor agent claude nvim split current",
	run = function(ctx)
		local fg = foreground(ctx.block_id)
		local cwd = fg.cwd
		check(rex.session.new_split({
			session_id = ctx.session_id,
			anchor_id = ctx.block_id,
			direction = "horizontal",
			side = "after",
			ratio = 0.5,
			layout = pane(cwd, "claude"),
		}))
		check(rex.session.new_split({
			session_id = ctx.session_id,
			anchor_id = ctx.block_id,
			direction = "vertical",
			side = "after",
			ratio = 0.7,
			layout = pane(cwd),
		}))
		-- Only type into an idle shell, never into a program the pane is running
		if shells[fg.name] then
			rex.block.call(terminal, "write", { block_id = ctx.block_id, data = "nvim .\r" })
		end
	end,
})
