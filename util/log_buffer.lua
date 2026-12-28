--
-- log_buffer.lua
--  Keeps the most recent log messages for the on-screen log, and remembers which
--  display is showing and how far it is scrolled. It draws nothing and makes no
--  engine calls, so the unit tests can run it. lout adds to M.shared.
--
local M = {}

-- the displays, in the order the key cycles through them
M.MODE_OFF = 0
M.MODE_SCROLL = 1     -- the history, scrollable
M.MODE_LAST_FRAME = 2 -- only what the latest frame with messages logged

-- opts.max_lines     lines kept; the oldest is dropped first
-- opts.cycle_window  a press within this many seconds of the previous one shows the next display
function M.new(opts)
	return {
		max_lines = opts.max_lines,
		cycle_window = opts.cycle_window,

		lines = {},     -- oldest first
		scroll = 0,     -- lines back from the newest; 0 follows new messages
		mode = M.MODE_OFF,
		last_press = nil,
	}
end

-- A message with line breaks is stored as one entry per line, so that every row on
-- screen is one entry. first is true for the entry that starts the message.
function M.add(state, frame, pip, time, text)
	local lines = state.lines
	local first = true
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		lines[#lines + 1] = { frame = frame, pip = pip, time = time, text = line, first = first }
		first = false

		-- when scrolled up, keep the same lines in view as new ones arrive
		if state.scroll > 0 then state.scroll = state.scroll + 1 end
		if #lines > state.max_lines then table.remove(lines, 1) end
	end
	state.scroll = math.min(state.scroll, #lines - 1)
end

-- the position of the last entry in view, in a box that holds this many rows
local function last_visible(state, rows)
	return math.max(#state.lines - state.scroll, math.min(rows, #state.lines))
end

-- the entries to show in a box that holds this many rows, oldest first
function M.visible(state, rows)
	local lines = state.lines
	local last = last_visible(state, rows)
	local result = {}
	for i = math.max(1, last - rows + 1), last do
		result[#result + 1] = lines[i]
	end
	return result
end

-- whether the oldest entry is in view, and whether the newest is
function M.at_ends(state, rows)
	local last = last_visible(state, rows)
	return last <= rows, last == #state.lines
end

-- move the view; a positive count goes back to older lines, a negative one to newer
function M.scroll(state, count, rows)
	local furthest = math.max(0, #state.lines - rows)
	-- new messages can push scroll past the furthest position, so start from there
	local from = math.min(state.scroll, furthest)
	state.scroll = math.max(0, math.min(from + count, furthest))
end

-- call when the box changes from old_rows to new_rows, to keep the same line at the top.
-- At the newest line the view stays there instead, and goes on following new messages.
function M.keep_top(state, old_rows, new_rows)
	local last = last_visible(state, old_rows)
	if last == #state.lines then return end
	local top = last - old_rows + 1
	state.scroll = math.max(0, #state.lines - (top + new_rows - 1))
end

-- the entries logged in the latest frame that logged anything, oldest first
function M.last_frame(state)
	local lines = state.lines
	local result = {}
	if #lines == 0 then return result end

	local frame = lines[#lines].frame
	local start = #lines
	while start > 1 and lines[start - 1].frame == frame do
		start = start - 1
	end
	for i = start, #lines do
		result[#result + 1] = lines[i]
	end
	return result
end

-- call when the key is pressed, with the time in seconds; changes state.mode and returns it.
-- From off, start with scrolling. A quick press moves to the other display; a slow press turns off.
function M.press(state, now)
	local quick = state.last_press ~= nil and now - state.last_press <= state.cycle_window
	state.last_press = now
	if state.mode == M.MODE_OFF then
		state.mode = M.MODE_SCROLL
	elseif quick then
		state.mode = state.mode == M.MODE_SCROLL and M.MODE_LAST_FRAME or M.MODE_SCROLL
	else
		state.mode = M.MODE_OFF
	end
	return state.mode
end

-- the one the game uses
M.shared = M.new({ max_lines = 200, cycle_window = 1.5 })

return M
