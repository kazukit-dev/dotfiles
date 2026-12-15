local shell = "com.superlogical.terminal.shell"

local function check(result, err)
	if not result then
		error(err, 0)
	end
	return result
end

local function repositories()
	-- A login shell gives the Nix profile's PATH, which the Rex server's environment lacks
	local r = check(rex.exec({ "/bin/zsh", "-lc", "ghq root && ghq list" }))
	if not r.ok then
		error(r.stderr, 0)
	end
	local lines = {}
	for line in r.stdout:gmatch("[^\n]+") do
		lines[#lines + 1] = line
	end
	local root = table.remove(lines, 1)
	local items = {}
	for _, repo in ipairs(lines) do
		items[#items + 1] = { id = root .. "/" .. repo, title = repo }
	end
	return items
end

local function find_session(label)
	local list = check(rex.call("session.list", {}))
	for _, s in ipairs(list.sessions or {}) do
		if s.label == label then
			return s.session_id
		end
	end
end

rex.action({
	name = "ghq_session",
	title = "Open ghq repository as session",
	description = "Pick a repository from ghq list and switch to its session, creating it if needed.",
	keywords = "ghq repository project session open new switch",
	run = function()
		local dir = rex.ui.pick({ title = "Repository", items = repositories() })
		if not dir then
			return
		end
		local label = dir:match("([^/]+)$")
		local session_id = find_session(label)
		if not session_id then
			local created = check(rex.call("session.create", {
				label = label,
				initial_windows = {
					{ layout = rex.layout.block({ flavor = shell, options = { cwd = dir } }) },
				},
			}))
			session_id = created.session_id
		end
		rex.client.queue("session.select", { session_id = session_id })
		return { session_id = session_id }
	end,
})
