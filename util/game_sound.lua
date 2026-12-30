--
-- game_sound.lua
--  Plays the sounds in game/game_sounds.go by name, from any script, and can silence them all.
--  To add a sound, add a sound component there; its id is the name.
--
--    local game_sound = require("util.game_sound")
--    game_sound.play("click")
--    game_sound.play("click", { gain = 0.5, speed = 1.2 })  -- the options of sound.play
--    game_sound.stop("music")
--
--  Each reason for silence is separate, so an ad that ends doesn't turn the sound back on for a
--  player who switched it off:
--
--    game_sound.set_silent("ad", true)
--    game_sound.set_silent("ad", false)
--
--  Sounds that are playing stop while the game is paused, and then carry on. A sound started
--  during the pause does play, so a pause menu can click.
--
local M = {}

local sounds            -- the address of the object that holds the sound components
local played = {}       -- the names played so far, for pausing them
local reasons = {}      -- why it is silent; there is sound when this is empty
local is_paused = false

-- main.script calls this once
function M.init(sounds_url)
	sounds = sounds_url
end

local function get_url(name)
	return msg.url(sounds.socket, sounds.path, name)
end

function M.play(name, options)
	played[name] = true
	sound.play(get_url(name), options)
end

function M.stop(name)
	sound.stop(get_url(name))
end

function M.is_silent()
	return next(reasons) ~= nil
end

function M.set_silent(reason, is_on)
	reasons[reason] = is_on or nil
	sound.set_group_gain("master", M.is_silent() and 0 or 1) -- every sound goes through "master"
end

-- main.script calls this every frame, with whether the game is paused
function M.set_paused(is_on)
	if is_on == is_paused then return end
	is_paused = is_on
	for name in pairs(played) do sound.pause(get_url(name), is_on) end
end

return M
