local terminal = "com.superlogical.terminal"
local priority = { blocked = 3, error = 2, done = 1 }

local origin

local function find_attention(current_block_id)
	local list, err = rex.session.list_blocks({})
	if not list then
		return nil, err
	end

	local best, current
	for _, block in ipairs(list.blocks or {}) do
		if block.block_id == current_block_id then
			current = { block_id = block.block_id, window_id = block.window_id }
		end
		if block.creator_name == terminal and block.placement == "placed" and block.block_id ~= current_block_id then
			local status = rex.block.call(terminal, "program_status", { block_id = block.block_id })
			for _, record in ipairs(status and status.records or {}) do
				local rank = priority[record.state]
				if
					rank
					and (not best or rank > best.rank or (rank == best.rank and record.updated_at > best.updated_at))
				then
					best = {
						block_id = block.block_id,
						window_id = block.window_id,
						rank = rank,
						updated_at = record.updated_at,
					}
				end
			end
		end
	end
	return best, current
end

local function focus(session_id, target)
	rex.session.focus_block({ block_id = target.block_id })
	-- The app keeps its own visible tab, which focus_block doesn't change
	rex.client.queue("session.select", { session_id = session_id, window_id = target.window_id })
end

rex.action({
	name = "focus_attention",
	title = "Focus pane needing attention",
	description = "Focus the pane whose program is waiting on you, failed, or finished.",
	keywords = "activity notification blocked done jump",
	run = function(ctx)
		local best, current = find_attention(ctx.block_id)
		if best then
			origin = current
				and { session_id = ctx.session_id, block_id = current.block_id, window_id = current.window_id }
			focus(ctx.session_id, best)
		end
		return best
	end,
})

rex.action({
	name = "focus_origin",
	title = "Return from pane needing attention",
	description = "Focus the pane you were on before the last jump to a pane needing attention.",
	keywords = "activity notification jump back return previous",
	run = function()
		if origin then
			focus(origin.session_id, origin)
			origin = nil
		end
	end,
})
