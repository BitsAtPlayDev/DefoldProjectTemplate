--
-- input_device.lua
--  Keeps track of which device the player is using, so a game can show matching prompts.
--  main.script passes it every input and sends MAIN_MSG_ID.INPUT_DEVICE_CHANGED on a change.
--
--  A game only reads M.current, for example when a sign with a button prompt appears, and
--  listens for the message in case the player switches:
--
--    local input_device = require("game_api.input_device")
--    show_prompt(input_device.current)                           -- in init
--    post_mgr.add_receiver(MAIN_MSG_ID.INPUT_DEVICE_CHANGED)     -- in init
--    post_mgr.remove_receiver(MAIN_MSG_ID.INPUT_DEVICE_CHANGED)  -- in final
--
--    if message_id == MAIN_MSG_ID.INPUT_DEVICE_CHANGED then      -- in on_message
--      show_prompt(message.device)
--    end
--
--  To compare, use the names below: input_device.current == input_device.GAMEPAD
--
local stick = require("game_api.stick_presses")

local M = {}

M.KEYBOARD = "keyboard"
M.MOUSE = "mouse"
M.TOUCH = "touch"
M.GAMEPAD = "gamepad"

-- Defold says where each input came from. A touch that also arrives as a click is "touch".
local DEVICES = {
	[hash("keyboard")] = M.KEYBOARD,
	[hash("mouse")] = M.MOUSE,
	[hash("touch")] = M.TOUCH,
	[hash("gamepad")] = M.GAMEPAD,
}

-- A bumped mouse shouldn't count, so it must travel this far, without stopping for long and
-- without the keyboard, a gamepad or touch being used on the way.
local MOVE_DISTANCE = 40 -- pixels
local MOVE_PAUSE = 0.35  -- seconds; after a longer stop the distance starts again from zero

M.current = M.KEYBOARD   -- until the first input
M.has_pointer = false    -- true after the first movement
M.distance = 0           -- how far the mouse has traveled so far
M.last_move = 0          -- when it last moved

-- In an Android app, Defold 1.14.2 also reports a gamepad's sticks, triggers and D-pad as mouse
-- movement. So only a click counts as the mouse there.
M.ignore_movement = sys.get_sys_info().system_name == "Android"

-- add a mouse movement; returns true once the mouse has traveled far enough to count
local function has_traveled(action, now)
	if M.ignore_movement then return false end
	-- the first movement isn't real: it jumps from the corner to where the mouse already is
	if not M.has_pointer then
		M.has_pointer = true
		return false
	end
	if now - M.last_move > MOVE_PAUSE then M.distance = 0 end
	M.last_move = now
	M.distance = M.distance + math.sqrt(action.screen_dx ^ 2 + action.screen_dy ^ 2)
	return M.distance >= MOVE_DISTANCE
end

-- call for every input, mouse movements included, with the time in seconds.
-- Returns the new device if the player switched, otherwise nil.
function M.update(action_id, action, now)
	-- skip the multi-touch action: a finger also arrives as a click from "touch", and in an
	-- Android app a mouse click arrives here too, as if it were a finger
	if action.touch then return end

	local device = DEVICES[action.source]
	if not device then return end

	local is_used
	if device == M.MOUSE and action.pressed == nil then -- a movement, not a button
		is_used = has_traveled(action, now)
	else
		is_used = stick.is_pressed(action_id, action)
		M.distance = 0 -- a key or stick that is held down also gets here, every frame
	end

	if not is_used or device == M.current then return end
	M.current = device
	return device
end

return M
