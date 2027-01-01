--
-- stick_presses.lua
--  Turns a gamepad stick into clean presses, one for each push, for menus and other steps.
--  Defold's own action.pressed needs a push past 90%, and a wobble there presses again.
--  Keys, buttons and the D-pad work the same way through this. For smooth movement, use
--  action.value instead.
--
--    local stick = require("game_api.stick_presses")
--    if stick.is_pressed(action_id, action) then  -- in on_input
--
--  All scripts share it. The first to ask about an input works out the answer, and the rest get
--  the same one until main.script calls new_frame. main.script also asks about every input, so a
--  stick that is already held when a screen opens doesn't count as a new push there.
--
--  In game.input_binding, a stick must come after any button or D-pad with the same action.
--  Otherwise Defold 1.14.2 may not report that it came back, and is_released misses it.
--
local M = {}

-- the gap between these keeps a wobbling stick from pressing twice
local PRESS = 0.55   -- how far a push must go to count, from 0 to 1
local RELEASE = 0.25 -- how far back it must come before it can press again

local pushes = {}    -- for each gamepad, what is known about each action

local function get_push(action_id, action)
	local gamepad = pushes[action.gamepad] or {}
	pushes[action.gamepad] = gamepad
	local push = gamepad[action_id] or { held = false }
	gamepad[action_id] = push
	if push.is_current then return push end -- already worked out in this frame

	local was_held = push.held
	push.held = (action.value or 0) >= (was_held and RELEASE or PRESS)
	push.pressed = push.held and not was_held
	push.released = was_held and not push.held
	push.repeated = push.held and was_held and action.repeated or false
	push.is_current = true
	return push
end

function M.is_pressed(action_id, action)
	if not action.gamepad then return action.pressed end
	return get_push(action_id, action).pressed
end

function M.is_released(action_id, action)
	if not action.gamepad then return action.released end
	return get_push(action_id, action).released
end

-- true now and then while the stick is held, for scrolling
function M.is_repeated(action_id, action)
	if not action.gamepad then return action.repeated end
	return get_push(action_id, action).repeated
end

-- main.script calls this once per frame, after the input
function M.new_frame()
	for _, gamepad in pairs(pushes) do
		for _, push in pairs(gamepad) do
			-- a held stick is reported every frame, so one that wasn't has come back
			if not push.is_current then push.held = false end
			push.is_current = false
		end
	end
end

return M
