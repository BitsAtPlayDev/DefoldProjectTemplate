--
-- test_two_finger.lua
--
local two_finger = require "util.two_finger"

return function()
	describe("two_finger", function()
		local state

		local function touch(id, x, y, released)
			return { id = id, screen_x = x, screen_y = y, released = released }
		end

		local function send(now, ...)
			return two_finger.update(state, { ... }, now)
		end

		before(function()
			state = two_finger.new({ tap_time = 0.4, move_tolerance = 10 })
		end)

		test("reports a tap midway between the fingers", function()
			send(1, touch(1, 100, 500))
			send(1.05, touch(1, 100, 500), touch(2, 200, 520))

			local result = send(1.1, touch(1, 100, 500, true), touch(2, 200, 520, true))

			assert_equal("tap", result.kind)
			assert_equal(150, result.x)
			assert_equal(510, result.y)
		end)

		test("reports a tap when the fingers lift one at a time", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))
			send(1.1, touch(1, 100, 500, true), touch(2, 200, 500))

			local result = send(1.2, touch(2, 200, 500, true))

			assert_equal("tap", result.kind)
		end)

		test("ignores one finger", function()
			send(1, touch(1, 100, 500))

			assert_nil(send(1.1, touch(1, 100, 500, true)))
		end)

		test("ignores a long press", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))

			assert_nil(send(2, touch(1, 100, 500, true), touch(2, 200, 500, true)))
		end)

		test("ignores three fingers", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500), touch(3, 300, 500))

			assert_nil(send(1.1, touch(1, 100, 500, true), touch(2, 200, 500, true), touch(3, 300, 500, true)))
		end)

		test("reports how far a drag moved since the last report", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))

			local first = send(1.1, touch(1, 100, 470), touch(2, 200, 470))
			local second = send(1.2, touch(1, 100, 455), touch(2, 200, 455))

			assert_equal("drag", first.kind)
			assert_equal(-30, first.dy)
			assert_equal(-15, second.dy)
		end)

		test("does not report a drag as a tap", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))
			send(1.1, touch(1, 100, 470), touch(2, 200, 470))

			local result = send(1.2, touch(1, 100, 470, true), touch(2, 200, 470, true))

			assert_true(result == nil or result.kind == "drag")
		end)

		test("starts fresh after the fingers are lifted", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))
			send(3, touch(1, 100, 500, true), touch(2, 200, 500, true))

			send(4, touch(1, 100, 500), touch(2, 200, 500))
			local result = send(4.1, touch(1, 100, 500, true), touch(2, 200, 500, true))

			assert_equal("tap", result.kind)
		end)
	end)
end
