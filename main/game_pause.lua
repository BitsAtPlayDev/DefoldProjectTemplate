--
-- game_pause.lua
--  Stops the game's time, and keeps input from it, for as long as anything needs it paused.
--  Each reason is separate, so an ad that ends doesn't resume a game the player has paused.
--
--  Only for code in main/. A game sends MAIN_MSG_ID.TOGGLE_PAUSE, so that Poki is told as well.
--
--    local game_pause = require("main.game_pause")
--    game_pause.set("ad", true)   -- pause
--    game_pause.set("ad", false)  -- resume, unless there is another reason
--
--  While paused, the game's update still runs, with dt at 0. The log, the diagnostics and
--  anything else in main.collection carry on, so that is where a pause menu belongs.
--
local M = {}

local game                -- the object that passes input to the game
local proxy               -- the collection proxy that runs the current scene
local reasons = {}        -- why the game is paused; it runs when this is empty
local is_stepping = false -- true until the step has run
local is_step_new = false -- true until the step starts
local step_time_left = 0  -- how much more game time to run in this step, in seconds
local frames_stepped = 0  -- how many frames have run in steps since the pause

-- Adding up frame times leaves tiny rounding errors. Without this, a step could run a frame too many.
local ROUNDING_ERROR = 0.00001

-- main.script calls this once
function M.init(game_url)
	game = game_url
end

-- Defold handles these messages; the game's scripts don't see them. All input for the game
-- passes through the game object, so without input focus there, none of it reaches the game.
local function stop_game()
	msg.post(proxy, "set_time_step", { factor = 0, mode = 0 }) -- stop time
	msg.post(game, "release_input_focus")                      -- stop input
end

local function run_game()
	msg.post(proxy, "set_time_step", { factor = 1, mode = 0 }) -- normal speed
	msg.post(game, "acquire_input_focus")                      -- let input through again
end

-- main.script calls this for each scene it loads. A pause goes along to the new scene. Each proxy
-- keeps its own speed, so the old one is set back to normal for the next time it is used.
function M.set_proxy(proxy_url)
	if M.is_paused() then
		if proxy then msg.post(proxy, "set_time_step", { factor = 1, mode = 0 }) end
		msg.post(proxy_url, "set_time_step", { factor = 0, mode = 0 })
	end
	proxy = proxy_url
end

function M.is_paused()
	return next(reasons) ~= nil
end

function M.set(reason, is_on)
	local was_paused = M.is_paused()
	reasons[reason] = is_on or nil

	local is_paused = M.is_paused()
	if is_paused == was_paused then return end

	is_stepping = false -- in case it was
	frames_stepped = 0
	if is_paused then
		lout("game paused: " .. reason)
		stop_game()
	else
		lout("game resumed")
		run_game()
	end
end

-- for showing it on screen: the reasons as text, and how many frames have been stepped.
-- Returns nil when the game isn't paused.
function M.get_info()
	if not M.is_paused() then return nil end
	local names = {}
	for reason in pairs(reasons) do names[#names + 1] = reason end
	table.sort(names)
	return table.concat(names, ", "), frames_stepped
end

-- for a pause key: pauses for this reason, or takes it away
function M.toggle(reason)
	M.set(reason, not reasons[reason])
end

-- for finding bugs: lets a paused game run for this many seconds of game time, then stops it again.
-- It runs whole frames and at least one, so 0 is a single frame. Counting time instead of frames makes
-- a step equally long at any frame rate.
function M.step(seconds)
	if not M.is_paused() or is_stepping then return end
	is_stepping = true
	is_step_new = true
	step_time_left = seconds
end

-- main.script calls this at the end of every frame. Steps start and stop here, so the game always
-- gets whole frames, input included. dt is how long the frame was.
function M.new_frame(dt)
	if not is_stepping then return end
	if is_step_new then
		is_step_new = false
		run_game()
		return
	end
	step_time_left = step_time_left - dt
	frames_stepped = frames_stepped + 1
	if step_time_left < ROUNDING_ERROR then
		is_stepping = false
		stop_game()
	end
end

return M
