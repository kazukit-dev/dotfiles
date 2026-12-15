local terminal = "com.superlogical.terminal"
local priority = { blocked = 3, error = 2, done = 1 }

local function find_attention(current_block_id)
	local list, err = rex.session.list_blocks({})
	if not list then
		return nil, err
	end

	local best
	for _, block in ipairs(list.blocks or {}) do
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
	return best
end

rex.action({
	name = "focus_attention",
	title = "Focus pane needing attention",
	description = "Focus the pane whose program is waiting on you, failed, or finished.",
	keywords = "activity notification blocked done jump",
	run = function(ctx)
		local best = find_attention(ctx.block_id)
		if best then
			rex.session.focus_block({ block_id = best.block_id })
			-- The app keeps its own visible tab, which focus_block doesn't change
			rex.client.queue("session.select", { session_id = ctx.session_id, window_id = best.window_id })
		end
		return best
	end,
})
