--
-- diag_state.lua
--  The numbers and rules behind main/debug/diag_info.gui_script. It makes no engine calls,
--  so the unit tests can run it. The script draws it and passes in the memory sampler.
--
local M = {}

-- the displays, in the order the key cycles through them
M.LEVEL_OFF = 0
M.LEVEL_FPS = 1
M.LEVEL_MEMORY = 2   -- frame rate and memory
M.LEVEL_PROFILER = 3 -- the engine's own profiler

-- opts.average_window  seconds of frames averaged for the frame rate and memory rates
-- opts.cycle_window    a press within this many seconds of the previous one shows the next display
-- opts.sample_memory   function returning the Lua heap in KB and the whole app in MB
-- opts.sample_cpu      function returning the processor time used so far in seconds; leave it out where
--                      that can't be measured
function M.new(opts)
	local kb, mb = opts.sample_memory()
	return {
		average_window = opts.average_window,
		cycle_window = opts.cycle_window,
		sample_memory = opts.sample_memory,
		sample_cpu = opts.sample_cpu,

		level = M.LEVEL_OFF,
		last_press = -opts.cycle_window * 2, -- elapsed time of the last key press
		elapsed = 0,                         -- seconds since new
		frames = 0,                          -- frames counted in the current window
		window_time = 0,                     -- seconds counted in the current window
		fps = 0,                             -- the values below are from the last full window
		possible_fps = nil,                  -- an estimate without the waiting, or nil if not measured
		cpu_time = opts.sample_cpu and opts.sample_cpu(),
		lua_kb = kb,
		lua_rate = 0,                        -- KB per second
		proc_mb = mb,
		proc_rate = 0,                       -- MB per second
	}
end

-- How many frames a second there would be if the game never had to wait, for the screen for example. Waiting
-- uses no processor time, so what is left is the work. The graphics chip's work isn't counted.
local function update_possible_fps(state)
	if not state.sample_cpu then return end
	local cpu_time = state.sample_cpu()
	local seconds_per_frame = (cpu_time - state.cpu_time) / state.frames
	state.cpu_time = cpu_time
	-- never below the real frame rate: other threads' work is counted too, although it runs at the same time
	state.possible_fps = seconds_per_frame > 0 and math.max(state.fps, 1 / seconds_per_frame) or nil
end

-- call once per frame with the frame time in seconds
function M.update(state, dt)
	state.elapsed = state.elapsed + dt
	state.frames = state.frames + 1
	state.window_time = state.window_time + dt
	if state.window_time >= state.average_window then
		state.fps = state.frames / state.window_time
		update_possible_fps(state)

		-- Lua memory rises and then drops when the garbage collector runs, so the rate
		-- jumps around; a baseline that keeps creeping up is the sign of a leak
		local kb, mb = state.sample_memory()
		state.lua_rate = (kb - state.lua_kb) / state.window_time
		state.proc_rate = (mb - state.proc_mb) / state.window_time
		state.lua_kb = kb
		state.proc_mb = mb

		state.frames = 0
		state.window_time = 0
	end
end

-- call when the key is pressed; changes state.level and returns it
-- from off, start at the frame rate. A quick press moves to the next display
-- (frame rate, memory, profiler, back to frame rate); a slow press turns off.
function M.press(state)
	local quick = state.elapsed - state.last_press <= state.cycle_window
	state.last_press = state.elapsed
	if state.level == M.LEVEL_OFF then
		state.level = M.LEVEL_FPS
	elseif quick then
		state.level = state.level == M.LEVEL_PROFILER and M.LEVEL_FPS or state.level + 1
	else
		state.level = M.LEVEL_OFF
	end
	return state.level
end

return M
