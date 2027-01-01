--
-- game_save.lua
--  Remembers values for the next time the game starts. There are two sections, so a game can start
--  over without losing the player's settings:
--
--    local game_save = require("game_api.game_save")
--    game_save.set(game_save.PROGRESS, "high_score", 1200)
--    game_save.get(game_save.PROGRESS, "high_score", 0)  -- 0 if it was never set
--    game_save.clear(game_save.PROGRESS)
--
--  A value can be a number, text, true or false, a vector or a table of these. After changing
--  something inside a table, call set with it again, or it isn't saved.
--
--  It loads the first time something is asked for, and saves by itself soon after a change. If that
--  fails, as it can in a private browser window, the game goes on and only forgets.
--
--  The file is in the system's usual folder for saves, under Save Name in game.project (under Game).
--  In a browser it is in IndexedDB. Poki's documentation says that its SDK backs that up for players
--  who are logged in, so this should need no change for Poki.
--
local M = {}

M.SETTINGS = "settings" -- what the player chose, such as music off
M.PROGRESS = "progress" -- how far the player got, such as a high score

local SAVE_NAME = sys.get_config_string("game.save_name", "my_game")
local FILE_NAME = "save"
local SAVE_INTERVAL = 1  -- seconds between saves, for values that change all the time

local data               -- a table for each section, nil until it is loaded
local is_changed = false -- true when there is something to save
local last_save = 0      -- when it was last saved, in seconds

local function load_data()
	local path = sys.get_save_file(SAVE_NAME, FILE_NAME)
	local is_loaded, saved = pcall(sys.load, path) -- an empty table if there is no file yet
	if not is_loaded then lout("the save can't be read, starting without it: " .. tostring(saved)) end
	if not is_loaded or type(saved) ~= "table" then saved = {} end

	data = {}
	for _, section in ipairs({ M.SETTINGS, M.PROGRESS }) do
		data[section] = type(saved[section]) == "table" and saved[section] or {}
	end
	lout("saved values: " .. inspect(data, { newline = " ", indent = "" }))
	lout("saved in: " .. path)
end

local function get_section(section)
	if not data then load_data() end
	return data[section] or error("no section named " .. tostring(section) .. " in game_save", 3)
end

function M.get(section, key, default)
	local value = get_section(section)[key]
	if value == nil then return default end
	return value
end

function M.set(section, key, value)
	local values = get_section(section)
	if values[key] == value and type(value) ~= "table" then return end
	values[key] = value
	is_changed = true
end

function M.clear(section)
	get_section(section)
	data[section] = {}
	is_changed = true
end

-- Saves now if something changed. main.script calls this when the game closes.
function M.save()
	if not is_changed then return end
	is_changed = false
	local is_ok, result = pcall(function() return sys.save(sys.get_save_file(SAVE_NAME, FILE_NAME), data) end)
	if not is_ok or result == false then lout("saving failed: " .. tostring(result)) end
end

-- main.script calls this at the end of every frame, with the time in seconds
function M.new_frame(now)
	if not is_changed or now - last_save < SAVE_INTERVAL then return end
	last_save = now
	M.save()
end

return M
