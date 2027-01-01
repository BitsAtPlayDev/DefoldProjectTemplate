--
-- poki_calls.lua
--  Everything the game tells Poki, and the ads. Only main.script uses this; a game sends the
--  messages in main/main_message_ids.lua:
--
--    GAMEPLAY_STARTED              the player starts to play, at the first input or when a level starts
--    GAMEPLAY_STOPPED              the player died, finished the level or went to a menu
--    RESTART_GAME, CHANGE_SCENE    only after GAMEPLAY_STOPPED
--    SHOW_REWARD_AD                only after GAMEPLAY_STOPPED, answers with REWARD_AD_DONE
--
--  Pausing and resuming are reported without the game doing anything.
--
--  Poki is strict about the order: no call twice in a row, and no ad while the player is playing. In
--  debug builds a wrong order is an error. In release builds it is put right, and Poki never sees it.
--
--  Without the Poki SDK, each call only goes to the log. An ad then takes PRETEND_TIME in debug builds
--  and is skipped in release builds.
--
local game_pause = require("main.game_pause")
local game_sound = require("game_api.game_sound")

local M = {}

local PRETEND_TIME = 0.5      -- seconds

local is_gameplay_on = false  -- between GAMEPLAY_STARTED and GAMEPLAY_STOPPED, also while the player has paused
local is_reported = false     -- what Poki was told last: true after gameplay_start
local is_ad_break_on = false  -- waiting for an ad, or for Poki's answer that there is none

local function get_sdk()
	return rawget(_G, "poki_sdk") -- only there in a browser, with the Poki extension
end

-- tell Poki whether the player is playing, if it doesn't know yet
local function report(is_game_playing)
	if is_game_playing == is_reported then return end
	is_reported = is_game_playing
	local name = is_game_playing and "gameplay_start" or "gameplay_stop"
	lout("poki: " .. name)
	if get_sdk() then get_sdk()[name]() end
end

local function wrong_order(problem, sender)
	if IS_DEBUG then error(fmt("poki: %s, sent by %s", problem, tostring(sender)), 0) end
end

-- Asks for an ad, and calls done(is_rewarded) when the game can go on. Poki decides whether there
-- really is an ad; if not, done comes almost at once.
local function take_ad_break(name, done)
	is_ad_break_on = true
	game_pause.set("ad", true)
	lout("poki: " .. name)

	local function finish(is_rewarded)
		lout("poki: " .. name .. " is over")
		is_ad_break_on = false
		game_sound.set_silent("ad", false)
		game_pause.set("ad", false)
		done(is_rewarded)
	end

	local sdk = get_sdk()
	if sdk then
		sdk[name](function(_, status)
			if status == sdk.COMMERCIAL_BREAK_START or status == sdk.REWARDED_BREAK_START then
				game_sound.set_silent("ad", true) -- there is an ad
			else
				finish(status == sdk.REWARDED_BREAK_SUCCESS)
			end
		end)
	elseif IS_DEBUG then
		game_sound.set_silent("ad", true)
		timer.delay(PRETEND_TIME, false, function() finish(true) end)
	else
		finish(false)
	end
end

function M.is_game_playing()
	return is_reported
end

-- While this is true, nothing else may happen: no input, and no other scene.
function M.is_ad_break_on()
	return is_ad_break_on
end

function M.start_gameplay(sender)
	if is_gameplay_on or is_ad_break_on then
		return wrong_order(is_ad_break_on and "GAMEPLAY_STARTED during an ad" or "GAMEPLAY_STARTED twice, without GAMEPLAY_STOPPED", sender)
	end
	is_gameplay_on = true
	report(true)
end

function M.stop_gameplay(sender)
	if not is_gameplay_on then return wrong_order("GAMEPLAY_STOPPED without GAMEPLAY_STARTED", sender) end
	is_gameplay_on = false
	report(false)
end

-- the player pauses
function M.pause_gameplay()
	report(false)
end

-- The player resumes. Calls done when the game can go on, after an ad if the player was playing.
function M.resume_gameplay(done)
	if not is_gameplay_on then return done() end
	take_ad_break("commercial_break", function()
		done()
		report(true)
	end)
end

-- The scene ends, so play must have stopped.
-- After a pause it is fine, because Poki already knows that the player isn't playing.
function M.end_scene(sender)
	if is_reported then wrong_order("RESTART_GAME or CHANGE_SCENE without GAMEPLAY_STOPPED", sender) end
	is_gameplay_on = false
	report(false)
end

-- on the way back into play: a restart or the next level
function M.commercial_break(done)
	take_ad_break("commercial_break", done)
end

-- The player chose to watch an ad for a reward. Calls done(is_rewarded).
function M.rewarded_break(done, sender)
	if is_reported then wrong_order("SHOW_REWARD_AD without GAMEPLAY_STOPPED", sender) end
	report(false)
	take_ad_break("rewarded_break", done)
end

return M
