--
-- two_finger_input.lua
--  Recognizes a two-finger tap and a two-finger drag from a stream of touches.
--  It makes no engine calls, so the unit tests can run it. Positions are screen
--  pixels with y going up, as Defold reports them.
--
local M = {}

-- opts.tap_time        seconds both fingers may stay down and still count as a tap
-- opts.move_tolerance  pixels a finger may wander before it counts as moving
function M.new(opts)
	return {
		tap_time = opts.tap_time,
		move_tolerance = opts.move_tolerance,
		fingers = {}, -- the fingers that are down, by touch id
		count = 0,
		gesture = nil, -- set when a second finger lands, until all are lifted
	}
end

local function average_y(state)
	local sum = 0
	for _, finger in pairs(state.fingers) do sum = sum + finger.y end
	return sum / state.count
end

local function begin_gesture(state, now)
	local x, y = 0, 0
	for _, finger in pairs(state.fingers) do
		x, y = x + finger.x0, y + finger.y0
	end
	state.gesture = { start = now, x = x / 2, y = y / 2, last_y = average_y(state), moved = false, spoiled = false }
end

-- touches is action.touch, now is the time in seconds. Returns nil, or
--   { kind = "drag", x, y, dy }  two fingers moved dy pixels up (negative is down)
--   { kind = "tap", x, y }       two fingers tapped
-- where x and y are midway between the places the two fingers landed.
function M.update(state, touches, now)
	-- first note where every finger is
	for _, touch in ipairs(touches) do
		local finger = state.fingers[touch.id]
		if finger and touch.pressed then -- its release never arrived; forget it and start over
			state.count = state.count - 1
			state.gesture = nil
			finger = nil
		end
		if not finger then
			finger = { x0 = touch.screen_x, y0 = touch.screen_y }
			state.fingers[touch.id] = finger
			state.count = state.count + 1
		end
		finger.x, finger.y = touch.screen_x, touch.screen_y
		if math.abs(finger.x - finger.x0) > state.move_tolerance or math.abs(finger.y - finger.y0) > state.move_tolerance then
			finger.moved = true
		end
	end

	if state.count == 2 and not state.gesture then begin_gesture(state, now) end

	local result
	local gesture = state.gesture
	if gesture then
		if state.count > 2 then gesture.spoiled = true end
		for _, finger in pairs(state.fingers) do
			if finger.moved then gesture.moved = true end
		end

		if state.count == 2 and gesture.moved and not gesture.spoiled then
			local y = average_y(state)
			result = { kind = "drag", x = gesture.x, y = gesture.y, dy = y - (gesture.last_y or y) }
			gesture.last_y = y
		end
	end

	-- then take away the lifted ones
	for _, touch in ipairs(touches) do
		if touch.released and state.fingers[touch.id] then
			state.fingers[touch.id] = nil
			state.count = state.count - 1
			-- a finger landing elsewhere would shift the average, so measure afresh from there
			if gesture then gesture.last_y = nil end
		end
	end

	if gesture and state.count == 0 then
		if not gesture.moved and not gesture.spoiled and now - gesture.start <= state.tap_time then
			result = { kind = "tap", x = gesture.x, y = gesture.y }
		end
		state.gesture = nil
	end
	return result
end

return M
