--
-- game_sound.lua
--  Plays the sound effects and music in game/game_sounds.collection by name, from any script, and can
--  silence them. To add one, add a sound component to the "effects" or the "music" object there; its
--  id is the name. Set its Group to "effects" or "music" too, or the player can't turn it off.
--
--    local game_sound = require("game_api.game_sound")
--    game_sound.play_effect("click")
--    game_sound.play_effect("click", { gain = 0.5, speed = 1.2 })  -- the options of sound.play
--    game_sound.stop_effect("click")
--    game_sound.play_music("theme")  -- in place of any other music; tick Looping on its component
--    game_sound.stop_music()
--
--  What the player has turned off, in the pause menu. It is saved for the next time:
--
--    game_sound.set_group_on(game_sound.MUSIC, false)
--    game_sound.is_group_on(game_sound.MUSIC)
--
--  Each reason for silence is separate, so an ad that ends doesn't turn the sound back on for a
--  player who switched it off:
--
--    game_sound.set_silent("ad", true)
--    game_sound.set_silent("ad", false)
--
--  Sounds that are playing stop while the game is paused, and then carry on. A sound started
--  during the pause does play, so a pause menu can click. Music goes on during a pause, but quieter:
--  see Paused Music Volume in game.project, under Game.
--
local game_save = require("game_api.game_save")

local M = {}

M.MUSIC = "music"       -- the groups, as set on the sound components
M.EFFECTS = "effects"

local PAUSED_MUSIC_VOLUME = sys.get_config_number("game.paused_music_volume", 0.3)

local effects_object    -- the addresses of the objects that hold the sound components
local music_object
local music             -- the name of the music that is playing
local played = {}       -- the names played so far, for pausing them; not the music
local reasons = {}      -- why it is silent; there is sound when this is empty
local is_paused = false
local to_check = {}     -- the names asked for in this frame, only in debug builds
local is_known = {}     -- the addresses that were checked before

local function get_url(object, name)
	return msg.url(object.socket, object.path, name)
end

-- Remembers what was asked for, and where in the code. It can't be checked here: a scene's script
-- can't look at objects in main, and a GUI script can't look at objects at all.
local function debug_check_later(kind, name, url)
	if not IS_DEBUG or is_known[tostring(url)] then return end
	local caller = debug.getinfo(3, "Sl") -- 3: whatever called play_effect or play_music
	to_check[#to_check + 1] = { kind = kind, name = name, url = url, line = caller.short_src .. ":" .. caller.currentline }
end

-- main.script calls this at the end of every frame in debug builds. Gives an error if there is no such
-- sound, for example because play_music was asked for a sound effect. The game carries on.
function M.debug_check_names()
	local asked = table.remove(to_check, 1)
	if not asked then return end
	is_known[tostring(asked.url)] = true -- say it only once
	if not pcall(go.get, asked.url, "gain") then
		error(fmt("no %s named \"%s\" in game/game_sounds.collection, asked for at %s", asked.kind, asked.name, asked.line), 0)
	end
end

function M.play_effect(name, options)
	local url = get_url(effects_object, name)
	debug_check_later("sound effect", name, url)
	played[name] = true
	sound.play(url, options)
end

function M.stop_effect(name)
	sound.stop(get_url(effects_object, name))
end

-- Does nothing if this music is already playing, so a scene that starts over doesn't interrupt it.
function M.play_music(name)
	if name == music then return end
	M.stop_music()
	local url = get_url(music_object, name)
	debug_check_later("music", name, url)
	music = name
	sound.play(url)
end

function M.stop_music()
	if music then sound.stop(get_url(music_object, music)) end
	music = nil
end

-- Music that is off still runs, without being heard, so it can be turned on again at any time.
local function set_volumes()
	local music_volume = is_paused and PAUSED_MUSIC_VOLUME or 1
	sound.set_group_gain(M.MUSIC, M.is_group_on(M.MUSIC) and music_volume or 0)
	sound.set_group_gain(M.EFFECTS, M.is_group_on(M.EFFECTS) and 1 or 0)
end

-- main.script calls this once
function M.init(effects_url, music_url)
	effects_object, music_object = effects_url, music_url
	set_volumes() -- what the player chose last time
end

function M.set_group_on(group, is_on)
	game_save.set(game_save.SETTINGS, group .. "_on", is_on)
	set_volumes()
end

function M.is_group_on(group)
	return game_save.get(game_save.SETTINGS, group .. "_on", true)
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
	for name in pairs(played) do sound.pause(get_url(effects_object, name), is_on) end
	set_volumes()
end

return M
