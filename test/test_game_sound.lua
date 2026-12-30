--
-- test_game_sound.lua
--
local game_sound = require "util.game_sound"

return function()
	describe("game_sound", function()
		local real = {}
		local gain   -- the last volume set for all sounds
		local paused -- for each sound, whether it was paused last

		before(function()
			gain, paused = nil, {}
			for _, name in ipairs({ "play", "pause", "set_group_gain" }) do real[name] = sound[name] end
			sound.play = function() end
			sound.pause = function(url, is_on) paused[url.fragment] = is_on end
			sound.set_group_gain = function(_, value) gain = value end
			game_sound.init(msg.url("main:/game_sounds"))
		end)

		after(function()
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
			game_sound.play("music")
			game_sound.set_paused(true)
			assert_true(paused[hash("music")])

			game_sound.set_paused(false)
			assert_false(paused[hash("music")])
		end)

		test("leaves a sound started during a pause alone", function()
			game_sound.set_paused(true)
			game_sound.play("menu_click")
			game_sound.set_paused(true) -- main.script calls it every frame

			assert_nil(paused[hash("menu_click")])
		end)
	end)
end
