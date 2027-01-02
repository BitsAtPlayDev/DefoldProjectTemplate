--
-- test_diag_state.lua
--
local diag_state = require "main.debug.diag_state"

local OFF = diag_state.LEVEL_OFF
local FPS = diag_state.LEVEL_FPS
local MEMORY = diag_state.LEVEL_MEMORY
local PROFILER = diag_state.LEVEL_PROFILER

return function()
	describe("diag_state", function()
		local state
		local kb, mb        -- what the fake memory sampler reports
		local sample_count  -- how often the sampler was called

		-- run frames of the given length; 0.25 is exact in binary, so the sums are exact
		local function run(seconds, dt)
			dt = dt or 0.25
			for _ = 1, math.floor(seconds / dt + 0.5) do
				diag_state.update(state, dt)
			end
		end

		before(function()
			kb, mb, sample_count = 100, 50, 0
			state = diag_state.new({
				average_window = 1,
				cycle_window = 1.5,
				sample_memory = function()
					sample_count = sample_count + 1
					return kb, mb
				end,
			})
		end)

		test("starts off, with nothing measured", function()
			assert_equal(OFF, state.level)
			assert_equal(0, state.fps)
			assert_equal(0, state.lua_rate)
			assert_equal(0, state.proc_rate)
			assert_equal(100, state.lua_kb)
			assert_equal(50, state.proc_mb)
		end)

		---------------------------------------------------------------- frame rate
		test("averages the frame rate over the window", function()
			run(1, 0.25) -- 4 frames in 1 second

			assert_equal(4, state.fps)
		end)

		test("divides by the length of the window, not by one second", function()
			state = diag_state.new({
				average_window = 2,
				cycle_window = 1.5,
				sample_memory = function() return kb, mb end,
			})
			kb = 300 -- 200 KB more than at the start
			run(2, 0.25) -- 8 frames in 2 seconds

			assert_equal(4, state.fps)
			assert_equal(100, state.lua_rate)
		end)

		test("keeps the old frame rate until the window is full", function()
			run(1, 0.25)
			run(0.75, 0.25)

			assert_equal(4, state.fps)
		end)

		test("starts a new window after each full one", function()
			run(1, 0.25) -- 4 fps
			run(1, 0.5)  -- 2 frames in 1 second

			assert_equal(2, state.fps)
		end)

		test("counts the time since the start", function()
			run(0.75)

			assert_equal(0.75, state.elapsed)
		end)

		---------------------------------------------------------------- possible frame rate
		local function new_state_with_cpu(sample_cpu)
			return diag_state.new({
				average_window = 1,
				cycle_window = 1.5,
				sample_memory = function() return kb, mb end,
				sample_cpu = sample_cpu,
			})
		end

		test("estimates the frame rate without the waiting", function()
			local cpu_time = 10
			state = new_state_with_cpu(function() return cpu_time end)
			assert_nil(state.possible_fps)
			cpu_time = 10.5 -- 4 frames used half a second, so 8 would fit in a second
			run(1, 0.25)

			assert_equal(4, state.fps)
			assert_equal(8, state.possible_fps)

			cpu_time = 10.75 -- the next window counts only its own work
			run(1, 0.25)
			assert_equal(16, state.possible_fps)
		end)

		test("never estimates less than the real frame rate", function()
			local cpu_time = 0
			state = new_state_with_cpu(function() return cpu_time end)
			cpu_time = 2 -- two threads were busy all the time
			run(1, 0.25)

			assert_equal(4, state.possible_fps)
		end)

		test("gives no estimate when the processor time isn't measured", function()
			run(1, 0.25)

			assert_nil(state.possible_fps)
		end)

		---------------------------------------------------------------- memory
		test("works out the memory change per second over the window", function()
			kb, mb = 220, 53
			run(1)

			assert_equal(120, state.lua_rate) -- 120 KB in 1 second
			assert_equal(3, state.proc_rate)
			assert_equal(220, state.lua_kb)
			assert_equal(53, state.proc_mb)
		end)

		test("shows a falling rate when memory drops", function()
			kb = 40
			run(1)

			assert_equal(-60, state.lua_rate)
		end)

		test("measures each window from the end of the one before", function()
			kb = 200
			run(1)
			kb = 230
			run(1)

			assert_equal(30, state.lua_rate)
		end)

		test("reads memory only when a window ends", function()
			assert_equal(1, sample_count) -- the starting reading
			run(0.75)
			assert_equal(1, sample_count)
			run(0.25)
			assert_equal(2, sample_count)
		end)

		---------------------------------------------------------------- key cycling
		test("the first press shows the frame rate", function()
			assert_equal(FPS, diag_state.press(state))
			assert_equal(FPS, state.level)
		end)

		test("quick presses step through the displays and wrap to the frame rate", function()
			assert_equal(FPS, diag_state.press(state))
			run(0.5)
			assert_equal(MEMORY, diag_state.press(state))
			run(0.5)
			assert_equal(PROFILER, diag_state.press(state))
			run(0.5)
			assert_equal(FPS, diag_state.press(state))
			run(0.5)
			assert_equal(MEMORY, diag_state.press(state))
		end)

		test("a press exactly at the cycle window still counts as quick", function()
			diag_state.press(state)
			run(1.5)

			assert_equal(MEMORY, diag_state.press(state))
		end)

		test("a slow press turns the frame rate off", function()
			diag_state.press(state)
			run(2)

			assert_equal(OFF, diag_state.press(state))
		end)

		test("a slow press turns the memory display off", function()
			diag_state.press(state)
			run(0.5)
			diag_state.press(state) -- memory
			run(2)

			assert_equal(OFF, diag_state.press(state))
		end)

		test("a slow press turns the profiler off", function()
			diag_state.press(state)
			run(0.5)
			diag_state.press(state)
			run(0.5)
			diag_state.press(state) -- profiler
			run(2)

			assert_equal(OFF, diag_state.press(state))
		end)

		test("a press after being off, however long ago, shows the frame rate", function()
			diag_state.press(state)
			run(2)
			diag_state.press(state) -- off
			run(0.25)

			assert_equal(FPS, diag_state.press(state))
		end)
	end)
end
