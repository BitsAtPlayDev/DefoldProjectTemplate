--
-- game_pause.lua
--  Stops the game's time, and keeps input from it, for as long as anything needs it paused.
--  Each reason is separate, so an ad that ends doesn't resume a game the player has paused.
--
--    local game_pause = require("util.game_pause")
--    game_pause.set("ad", true)   -- pause
--    game_pause.set("ad", false)  -- resume, unless there is another reason
--
--  While paused, the game's update still runs, with dt at 0. The log, the diagnostics and
--  anything else in main.collection carry on, so that is where a pause menu belongs.
--
local M = {}

local game         -- the object that passes input to the game
local proxy        -- the collection proxy that runs it
local reasons = {} -- why the game is paused; it runs when this is empty

-- main.script calls this once, with the addresses of those two
function M.init(game_url, proxy_url)
	game = game_url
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

	-- Defold handles these messages; the game's scripts don't see them. All input for the game
	-- passes through the game object, so without input focus there, none of it reaches the game.
	if is_paused then
		lout("game paused: " .. reason)
		msg.post(proxy, "set_time_step", { factor = 0, mode = 0 }) -- stop time
		msg.post(game, "release_input_focus")                      -- stop input
	else
		lout("game resumed")
		msg.post(proxy, "set_time_step", { factor = 1, mode = 0 }) -- normal speed
		msg.post(game, "acquire_input_focus")                      -- let input through again
	end
end

-- for a pause key: pauses for this reason, or takes it away
function M.toggle(reason)
	M.set(reason, not reasons[reason])
end

return M
