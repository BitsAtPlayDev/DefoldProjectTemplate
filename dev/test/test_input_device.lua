--
-- test_input_device.lua
--
local input_device = require "game_api.input_device"
local stick = require "game_api.stick_presses"

return function()
	describe("input_device", function()
		local now

		local function press(source)
			return input_device.update(hash("primary"), { source = hash(source), pressed = true }, now)
		end

		-- a key or button that is still down
		local function hold(source)
			return input_device.update(hash("left"), { source = hash(source), pressed = false, value = 1 }, now)
		end

		-- a mouse movement, a moment after the last one
		local function move(dx, dy)
			now = now + 0.02
			return input_device.update(nil, { source = hash("mouse"), screen_dx = dx, screen_dy = dy }, now)
		end

		before(function()
			now = 100
			input_device.current = input_device.KEYBOARD
			input_device.has_pointer = true
			input_device.distance = 0
			input_device.last_move = 0
			stick.new_frame() -- twice without input lets go of every stick
			stick.new_frame()
			input_device.ignore_movement = false
		end)

		test("switches to the device that was pressed", function()
			for _, device in ipairs({ "mouse", "gamepad", "touch", "keyboard" }) do
				assert_equal(device, press(device))
				assert_equal(device, input_device.current)
			end
		end)

		test("reports a switch only once", function()
			press("gamepad")

			assert_nil(press("gamepad"))
		end)

		test("switches when the mouse travels far enough", function()
			assert_nil(move(15, 0))
			assert_nil(move(0, -15))
			assert_equal("mouse", move(-15, 0))
		end)

		test("ignores a bumped mouse", function()
			assert_nil(move(20, 10))
			assert_equal("keyboard", input_device.current)
		end)

		test("starts the distance again after the mouse stops", function()
			move(30, 0)
			now = now + 1

			assert_nil(move(30, 0))
			assert_equal("mouse", move(30, 0))
		end)

		test("starts the distance again when a key is pressed or held", function()
			move(30, 0)
			press("keyboard")
			assert_nil(move(30, 0))
			hold("keyboard")
			assert_nil(move(30, 0))
		end)

		test("starts the distance again when a gamepad is held", function()
			press("gamepad")
			move(30, 0)
			hold("gamepad")

			assert_nil(move(30, 0))
			assert_equal("gamepad", input_device.current)
		end)

		test("counts a stick that is pushed about halfway, but not a light push", function()
			local function push(value)
				local action = { source = hash("gamepad"), gamepad = 0, value = value, pressed = false }
				return input_device.update(hash("left"), action, now)
			end

			assert_nil(push(0.4))
			stick.new_frame()
			assert_equal("gamepad", push(0.6))
		end)

		test("ignores the first movement, which is only a jump to the mouse", function()
			input_device.has_pointer = false

			assert_nil(move(882, 246))
			assert_equal("mouse", move(50, 0))
		end)

		test("counts only a click as the mouse in an Android app", function()
			input_device.ignore_movement = true

			assert_nil(move(-300, 400))
			assert_equal("mouse", press("mouse"))
		end)

		test("ignores the multi-touch action, which a mouse click can also cause", function()
			press("mouse")

			assert_nil(input_device.update(hash("multitouch"), { source = hash("touch"), pressed = true, touch = { {} } }, now))
			assert_equal("mouse", input_device.current)
		end)

		test("ignores a release", function()
			assert_nil(input_device.update(hash("primary"), { source = hash("gamepad"), pressed = false, released = true }, now))
			assert_equal("keyboard", input_device.current)
		end)

		test("ignores other sources, such as text", function()
			assert_nil(press("text"))
			assert_equal("keyboard", input_device.current)
		end)
	end)
end
