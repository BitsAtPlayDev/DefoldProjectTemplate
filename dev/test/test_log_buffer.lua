--
-- test_log_buffer.lua
--
local log_buffer = require "main.debug.log_buffer"

local OFF = log_buffer.MODE_OFF
local SCROLL = log_buffer.MODE_SCROLL
local LAST_FRAME = log_buffer.MODE_LAST_FRAME

return function()
	describe("log_buffer", function()
		local state

		local function add(text, frame)
			log_buffer.add(state, frame or 1, ".", 0, text)
		end

		local function texts(entries)
			local result = {}
			for i, entry in ipairs(entries) do result[i] = entry.text end
			return table.concat(result, " ")
		end

		before(function()
			state = log_buffer.new({ max_lines = 5, cycle_window = 1.5 })
		end)

		---------------------------------------------------------------- storage
		test("keeps the parts of a message separate", function()
			log_buffer.add(state, 7, "*", 980, "hello")

			local entry = state.lines[1]
			assert_equal(7, entry.frame)
			assert_equal("*", entry.pip)
			assert_equal(980, entry.time)
			assert_equal("hello", entry.text)
		end)

		test("drops the oldest line when full", function()
			for i = 1, 7 do add(tostring(i)) end

			assert_equal("3 4 5 6 7", texts(log_buffer.visible(state, 10)))
		end)

		test("stores each line of a message as its own entry", function()
			add("a\nb")

			assert_equal("a b", texts(state.lines))
			assert_true(state.lines[1].first)
			assert_false(state.lines[2].first)
		end)

		---------------------------------------------------------------- scrolling
		test("shows the newest lines", function()
			for i = 1, 5 do add(tostring(i)) end

			assert_equal("4 5", texts(log_buffer.visible(state, 2)))
		end)

		test("scrolls back and stops at the oldest", function()
			for i = 1, 5 do add(tostring(i)) end

			log_buffer.scroll(state, 1, 2)
			assert_equal("3 4", texts(log_buffer.visible(state, 2)))

			log_buffer.scroll(state, 100, 2)
			assert_equal("1 2", texts(log_buffer.visible(state, 2)))

			log_buffer.scroll(state, -100, 2)
			assert_equal("4 5", texts(log_buffer.visible(state, 2)))
		end)

		test("holds the view still when scrolled up and messages arrive", function()
			for i = 1, 4 do add(tostring(i)) end
			log_buffer.scroll(state, 2, 2)

			add("5")

			assert_equal("1 2", texts(log_buffer.visible(state, 2)))
		end)

		test("keeps a full box when the lines in view are dropped", function()
			for i = 1, 5 do add(tostring(i)) end
			log_buffer.scroll(state, 3, 2)

			for i = 6, 9 do add(tostring(i)) end

			assert_equal("5 6", texts(log_buffer.visible(state, 2)))
		end)

		test("moves at the first press after the view was pushed to the oldest end", function()
			for i = 1, 5 do add(tostring(i)) end
			log_buffer.scroll(state, 3, 2)
			for i = 6, 9 do add(tostring(i)) end

			log_buffer.scroll(state, -1, 2)

			assert_equal("6 7", texts(log_buffer.visible(state, 2)))
		end)

		test("tells when the view is at the oldest or newest line", function()
			local function ends()
				local oldest, newest = log_buffer.at_ends(state, 2)
				return (oldest and "oldest " or "") .. (newest and "newest" or "")
			end
			for i = 1, 4 do add(tostring(i)) end

			assert_equal("newest", ends())
			log_buffer.scroll(state, 1, 2)
			assert_equal("", ends())
			log_buffer.scroll(state, 1, 2)
			assert_equal("oldest ", ends())
		end)

		test("is at both ends when every line fits", function()
			add("1")

			local oldest, newest = log_buffer.at_ends(state, 2)

			assert_true(oldest)
			assert_true(newest)
		end)

		test("keeps the top line when the box changes size", function()
			for i = 1, 5 do add(tostring(i)) end
			log_buffer.scroll(state, 1, 3)
			assert_equal("2 3 4", texts(log_buffer.visible(state, 3)))

			log_buffer.keep_top(state, 3, 2)
			assert_equal("2 3", texts(log_buffer.visible(state, 2)))
			log_buffer.keep_top(state, 2, 3)
			assert_equal("2 3 4", texts(log_buffer.visible(state, 3)))
		end)

		test("stays at the newest line when the box changes size", function()
			for i = 1, 5 do add(tostring(i)) end

			log_buffer.keep_top(state, 4, 2)

			assert_equal("4 5", texts(log_buffer.visible(state, 2)))
		end)

		test("fills a taller box when there are too few newer lines", function()
			for i = 1, 5 do add(tostring(i)) end
			log_buffer.scroll(state, 1, 2)

			log_buffer.keep_top(state, 2, 4)

			assert_equal("2 3 4 5", texts(log_buffer.visible(state, 4)))
		end)

		---------------------------------------------------------------- last frame
		test("returns the messages of the latest frame only", function()
			add("a", 1)
			add("b", 2)
			add("c", 2)

			assert_equal("b c", texts(log_buffer.last_frame(state)))
		end)

		test("returns nothing before any message", function()
			assert_equal("", texts(log_buffer.last_frame(state)))
		end)

		---------------------------------------------------------------- key presses
		test("starts off, and a press shows the history", function()
			assert_equal(OFF, state.mode)
			assert_equal(SCROLL, log_buffer.press(state, 10))
		end)

		test("quick presses alternate between the two displays", function()
			log_buffer.press(state, 10)

			assert_equal(LAST_FRAME, log_buffer.press(state, 11))
			assert_equal(SCROLL, log_buffer.press(state, 12.5))
		end)

		test("a slow press turns off", function()
			log_buffer.press(state, 10)

			assert_equal(OFF, log_buffer.press(state, 12))
		end)
	end)
end
