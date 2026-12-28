-- The only module in the game that talks to the Poki SDK.
-- Outside an HTML5 build with the Poki extension `poki_sdk` does not exist, so
-- debug builds only log each call, and a break takes half a second with no ad.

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

done() runs later, so put everything that follows the break inside it. It runs as
the script that asked for the break; if that script is deleted first, done() is
skipped. main.script calls poki.update(), which makes the SDK calls.
--]]

local M = {}

local sdk = poki_sdk -- nil unless this is HTML5 with the extension

local is_playing = false

local STAND_IN_TIME = 0.5 -- seconds a break takes in debug builds without the SDK

-- the break being handled, or nil:
--   name       "commercial_break" or "rewarded_break"
--   is_sent    update() has passed it on
--   wait       seconds left without the SDK
--   is_over    the ad finished, or there was none
--   rewarded   the player earned the reward
--   updates    updates since it was over
--   is_warned  start_play() was already reported
local current = nil

local function log(text)
	if IS_DEBUG then lout("[poki] " .. text) end
end

-- Check this at the top of on_input.
function M.is_ad_busy()
	return current ~= nil
end

-- Call when the player is actually playing: first input, unpause, new level.
-- Safe to call on every input, because repeats are ignored.
function M.start_play()
	if is_playing then return end
	if current then
		if not current.is_warned then log("WARNING: start_play ignored during a break: call it after done()") end
		current.is_warned = true
		return
	end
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
	if IS_DEBUG then error(message, 4) end -- points at the line that asked for the break
	print("[poki] WARNING: " .. message)
	M.stop_play()
end

-- Note the break for update(), and wait for it in a timer. The timer belongs to the
-- script that asked, so done() runs as that script, and is dropped if it is deleted.
local function request_break(name, done)
	if current then return end
	require_stopped(name)
	log(name)

	local this = { name = name, is_sent = false, wait = IS_DEBUG and STAND_IN_TIME or 0, is_over = false, updates = 0 }
	current = this
	timer.delay(0, true, function(_, handle) -- every frame
		if not this.is_over then return end
		timer.cancel(handle)
		if current == this then current = nil end
		done(this.rewarded)
	end)
end

-- Call on the way back into play (continue, retry, unpause).
-- done() runs when the game may carry on, whether or not an ad was shown.
function M.commercial_break(done)
	request_break("commercial_break", function() done() end)
end

-- Call only when the player has chosen to watch an ad for a reward.
-- done(rewarded) gets true only if the reward should be granted.
function M.rewarded_break(done)
	request_break("rewarded_break", done)
end

-- Pass a break on to the SDK. The callback belongs to the calling script (main.script),
-- so it still arrives if the script that asked for the break is gone.
local function send(this)
	local is_reward = this.name == "rewarded_break"
	local START = is_reward and sdk.REWARDED_BREAK_START or sdk.COMMERCIAL_BREAK_START
	sdk[this.name](function(_, status)
		if status == START then return end
		this.is_over = true
		this.rewarded = is_reward and status == sdk.REWARDED_BREAK_SUCCESS
	end)
end

-- Only main.script calls this, every frame.
function M.update(dt)
	local this = current
	if not this then return end

	if this.is_over then
		-- the timer clears current; if it hasn't by now, the script that asked is gone
		this.updates = this.updates + 1
		if this.updates > 2 then current = nil end
	elseif not sdk then
		this.wait = this.wait - dt
		if this.wait <= 0 then
			this.is_over = true
			this.rewarded = IS_DEBUG -- without the SDK, grant the reward in debug builds only
		end
	elseif not this.is_sent then
		this.is_sent = true
		send(this)
	end
end

return M
