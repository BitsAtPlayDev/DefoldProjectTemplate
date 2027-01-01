--
-- test_two_finger_input.lua
--
local two_finger = require "main.debug.two_finger_input"

return function()
	describe("two_finger_input", function()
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

		test("does not jump when a finger lifts and lands elsewhere during a drag", function()
			send(1, touch(1, 100, 500), touch(2, 200, 500))
			send(1.1, touch(1, 100, 470), touch(2, 200, 470))
			send(1.2, touch(1, 100, 470), touch(2, 200, 470, true))

			local landed = send(1.3, touch(1, 100, 470), touch(2, 200, 770))
			local moved = send(1.4, touch(1, 100, 460), touch(2, 200, 760))

			assert_equal(0, landed.dy)
			assert_equal(-10, moved.dy)
		end)

		test("recovers when a finger's release never arrived", function()
			local function press(id, x, y)
				local result = touch(id, x, y)
				result.pressed = true
				return result
			end
			send(1, press(1, 100, 500), press(2, 200, 500))
			send(1.1, touch(1, 100, 500, true)) -- nothing more about finger 2

			send(5, press(1, 300, 600))
			send(5.05, touch(1, 300, 600), press(2, 400, 600))
			local result = send(5.1, touch(1, 300, 600, true), touch(2, 400, 600, true))

			assert_equal("tap", result.kind)
			assert_equal(350, result.x)
		end)
	end)
end
