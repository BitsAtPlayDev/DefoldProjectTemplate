--
-- test_stick_presses.lua
--
local stick = require "game_api.stick_presses"

local UP = hash("up")

return function()
	describe("stick_presses", function()
		local presses, releases

		local function at(value, gamepad)
			return { gamepad = gamepad or 0, value = value, repeated = true }
		end

		-- move the stick through these positions, one per frame, counting presses and releases
		local function push(...)
			for _, value in ipairs({ ... }) do
				if stick.is_pressed(UP, at(value)) then presses = presses + 1 end
				if stick.is_released(UP, at(value)) then releases = releases + 1 end
				stick.new_frame()
			end
		end

		before(function()
			stick.new_frame() -- twice without input lets go of every stick
			stick.new_frame()
			presses, releases = 0, 0
		end)

		test("presses once for a slow push and release", function()
			push(0.2, 0.4, 0.6, 0.8, 1, 0.8, 0.6, 0.4, 0.2, 0)

			assert_equal(1, presses)
			assert_equal(1, releases)
		end)

		test("presses once for a push that wobbles", function()
			push(0.95, 0.88, 0.92, 0.88, 0.92, 0.5, 0.6, 0)

			assert_equal(1, presses)
			assert_equal(1, releases)
		end)

		test("presses again after the stick comes back", function()
			push(1, 0, 1, 0)

			assert_equal(2, presses)
			assert_equal(2, releases)
		end)

		test("gives every script the same answer in a frame", function()
			assert_true(stick.is_pressed(UP, at(1)))
			assert_true(stick.is_pressed(UP, at(1)))

			stick.new_frame()
			assert_false(stick.is_pressed(UP, at(1)))
		end)

		test("notices that the stick came back when it isn't reported", function()
			push(1, 0.5)
			stick.new_frame() -- a frame without input

			assert_true(stick.is_pressed(UP, at(1)))
		end)

		test("ignores a light push, and its repeats", function()
			assert_false(stick.is_pressed(UP, at(0.4)))
			assert_false(stick.is_repeated(UP, at(0.4)))
		end)

		test("repeats while the stick is held", function()
			push(1)

			assert_false(stick.is_pressed(UP, at(1)))
			assert_true(stick.is_repeated(UP, at(1)))
		end)

		test("keeps two gamepads apart", function()
			push(1)

			assert_true(stick.is_pressed(UP, at(1, 1)))
		end)

		test("leaves keys as they are", function()
			local key = { value = 1, pressed = true, released = false, repeated = true }

			assert_true(stick.is_pressed(UP, key))
			assert_false(stick.is_released(UP, key))
			assert_true(stick.is_repeated(UP, key))
		end)
	end)
end
