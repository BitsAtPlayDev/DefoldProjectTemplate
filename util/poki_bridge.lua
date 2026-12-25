-- The only module in the game that talks to the Poki SDK.
-- Outside an HTML5 build with the Poki extension `poki_sdk` does not exist, so
-- debug builds only log each call, and breaks finish immediately.

--[[ Usage:
local poki = require("util.poki_bridge")

function on_input(self, action_id, action)
    if poki.is_ad_busy() then return true end
    if action.pressed then poki.start_play() end
end

-- As soon as play ends: death, pause, level end
poki.stop_play()

-- "Retry" or "Continue" button
poki.commercial_break(function()
    -- load the next round; start_play() happens on the next input
end)

-- "Watch an ad to revive" button
poki.rewarded_break(function(rewarded)
    if rewarded then
        -- revive the player
    end
end)

In a browser done() runs later, so put everything that follows the break inside
it, and don't delete the script that asked for the break before it runs.
--]]

local M = {}

local sdk = poki_sdk -- nil unless this is HTML5 with the extension
local is_debug = sys.get_engine_info().is_debug

local is_playing = false
local is_ad_busy = false

local function log(text)
	if is_debug then lout("[poki] " .. text) end
end

-- Check this at the top of on_input.
function M.is_ad_busy()
	return is_ad_busy
end

-- Call when the player is actually playing: first input, unpause, new level.
-- Safe to call on every input, because repeats are ignored.
function M.start_play()
	if is_playing or is_ad_busy then return end
	is_playing = true
	log("gameplay_start")
	if sdk then sdk.gameplay_start() end
end

-- Call on pause, menu, death and level end.
function M.stop_play()
	if not is_playing then return end
	is_playing = false
	log("gameplay_stop")
	if sdk then sdk.gameplay_stop() end
end

-- Play must already be stopped when a break is requested. A stop sent this late
-- gives Poki wrong play times, so it is treated as a bug in the game.
local function require_stopped(name)
	if not is_playing then return end
	local message = name .. " called during play: call stop_play() when play ends"
	if is_debug then error(message, 3) end -- points at the line that asked for the break
	print("[poki] WARNING: " .. message)
	M.stop_play()
end

-- Call on the way back into play (continue, retry, unpause).
-- done() runs when the game may carry on, whether or not an ad was shown.
function M.commercial_break(done)
	if is_ad_busy then return end
	require_stopped("commercial_break")
	is_ad_busy = true
	log("commercial_break")

	local function finish()
		is_ad_busy = false
		done()
	end

	if not sdk then return finish() end

	sdk.commercial_break(function(_, status)
		if status ~= sdk.COMMERCIAL_BREAK_START then finish() end
	end)
end

-- Call only when the player has chosen to watch an ad for a reward.
-- done(rewarded) gets true only if the reward should be granted.
function M.rewarded_break(done)
	if is_ad_busy then return end
	require_stopped("rewarded_break")
	is_ad_busy = true
	log("rewarded_break")

	local function finish(rewarded)
		is_ad_busy = false
		done(rewarded)
	end

	-- Without the SDK, grant the reward in debug builds only.
	if not sdk then return finish(is_debug) end

	sdk.rewarded_break(function(_, status)
		if status ~= sdk.REWARDED_BREAK_START then
			finish(status == sdk.REWARDED_BREAK_SUCCESS)
		end
	end)
end

return M
