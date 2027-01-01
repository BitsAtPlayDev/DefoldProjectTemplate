--
-- test_game_sound.lua
--
local game_save = require "game_api.game_save"
local game_sound = require "game_api.game_sound"

return function()
	describe("game_sound", function()
		local real = {}
		local gain   -- the last volume set for all sounds
		local volume -- the last volume set for each group
		local calls  -- the music started and stopped, in order
		local paused -- for each sound, whether it was paused last

		before(function()
			gain, volume, calls, paused = nil, {}, {}, {}
			for _, name in ipairs({ "play", "stop", "pause", "set_group_gain" }) do real[name] = sound[name] end
			sound.play = function(url) calls[#calls + 1] = { "play", url.fragment } end
			sound.stop = function(url) calls[#calls + 1] = { "stop", url.fragment } end
			sound.pause = function(url, is_on) paused[url.fragment] = is_on end
			sound.set_group_gain = function(group, value)
				volume[group] = value
				gain = volume.master
			end
			game_save.clear(game_save.SETTINGS) -- only in memory, because main.script isn't there to save it
			game_sound.init(msg.url("main:/game_sounds/effects"), msg.url("main:/game_sounds/music"))
		end)

		after(function()
			game_sound.stop_music()
			game_sound.set_group_on(game_sound.MUSIC, true)
			game_sound.set_group_on(game_sound.EFFECTS, true)
			game_sound.set_paused(false)
			game_sound.set_silent("ad", false)
			game_sound.set_silent("player", false)
			for name, original in pairs(real) do sound[name] = original end
		end)

		test("stays silent until every reason is gone", function()
			game_sound.set_silent("player", true)
			game_sound.set_silent("ad", true)
			assert_equal(0, gain)

			game_sound.set_silent("ad", false)
			assert_true(game_sound.is_silent())
			assert_equal(0, gain)

			game_sound.set_silent("player", false)
			assert_false(game_sound.is_silent())
			assert_equal(1, gain)
		end)

		test("pauses the sounds played so far, and carries on", function()
			game_sound.play_effect("engine")
			game_sound.set_paused(true)
			assert_true(paused[hash("engine")])

			game_sound.set_paused(false)
			assert_false(paused[hash("engine")])
		end)

		test("leaves a sound started during a pause alone", function()
			game_sound.set_paused(true)
			game_sound.play_effect("menu_click")
			game_sound.set_paused(true) -- main.script calls it every frame

			assert_nil(paused[hash("menu_click")])
		end)

		test("reports a name that isn't there, and where it was asked for", function()
			for _ = 1, 20 do pcall(game_sound.debug_check_names) end -- names left over from the other tests

			local get = go.get
			go.get = function(url) assert(url == msg.url("main:/game_sounds/effects#click")) end

			game_sound.play_effect("click")
			local is_found = pcall(game_sound.debug_check_names)
			game_sound.play_music("click") -- an effect, not music
			local is_music_found, problem = pcall(game_sound.debug_check_names)
			go.get = get

			assert_true(is_found)
			assert_false(is_music_found)
			assert_not_nil(problem:find('no music named "click"', 1, true))
			assert_not_nil(problem:find("test_game_sound", 1, true))
		end)

		test("plays one piece of music at a time", function()
			game_sound.play_music("a")
			game_sound.play_music("a") -- a scene that starts over asks again
			assert_equal(1, #calls)

			game_sound.play_music("b")
			assert_equal(3, #calls)
			assert_equal("stop", calls[2][1])
			assert_equal(hash("a"), calls[2][2])
			assert_equal(hash("b"), calls[3][2])
		end)

		test("keeps music going during a pause, but quieter", function()
			game_sound.play_music("theme")
			game_sound.set_paused(true)
			assert_nil(paused[hash("theme")])
			assert_true(volume.music > 0 and volume.music < 1)
			assert_equal(1, volume.effects)

			game_sound.set_paused(false)
			assert_equal(1, volume.music)
		end)

		test("turns music and effects off separately", function()
			game_sound.set_group_on(game_sound.MUSIC, false)
			assert_false(game_sound.is_group_on(game_sound.MUSIC))
			assert_true(game_sound.is_group_on(game_sound.EFFECTS))
			assert_equal(0, volume.music)
			assert_equal(1, volume.effects)

			game_sound.set_paused(true) -- a pause doesn't turn it on again
			game_sound.set_paused(false)
			assert_equal(0, volume.music)
		end)
	end)
end
