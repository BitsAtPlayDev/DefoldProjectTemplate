--
-- test_game_pause.lua
--
local game_pause = require "util.game_pause"

return function()
	describe("game_pause", function()
		local real_post = msg.post
		local factors -- the time steps sent to the game
		local posted  -- which messages went to which address

		before(function()
			factors, posted = {}, {}
			game_pause.init("game", "proxy")
			msg.post = function(url, message_id, message)
				posted[message_id] = url
				if message_id == "set_time_step" then factors[#factors + 1] = message.factor end
			end
		end)

		after(function()
			game_pause.set("menu", false)
			game_pause.set("ad", false)
			msg.post = real_post
		end)

		test("pauses and resumes", function()
			game_pause.set("menu", true)
			assert_true(game_pause.is_paused())

			game_pause.set("menu", false)
			assert_false(game_pause.is_paused())
			assert_same({ 0, 1 }, factors)
		end)

		test("sends the messages to the addresses it was given", function()
			game_pause.set("menu", true)
			game_pause.set("menu", false)

			assert_same({ set_time_step = "proxy", release_input_focus = "game", acquire_input_focus = "game" }, posted)
		end)

		test("stays paused until every reason is gone", function()
			game_pause.set("menu", true)
			game_pause.set("ad", true)
			game_pause.set("ad", false)
			assert_true(game_pause.is_paused())

			game_pause.set("menu", false)
			assert_false(game_pause.is_paused())
			assert_same({ 0, 1 }, factors)
		end)

		test("ignores the same reason twice", function()
			game_pause.set("menu", true)
			game_pause.set("menu", true)
			game_pause.set("menu", false)

			assert_false(game_pause.is_paused())
		end)

		test("ignores resuming a game that isn't paused", function()
			game_pause.set("ad", false)

			assert_same({}, factors)
		end)

		test("toggles one reason and leaves the others", function()
			game_pause.set("ad", true)
			game_pause.toggle("menu")
			game_pause.toggle("menu")
			assert_true(game_pause.is_paused())

			game_pause.set("ad", false)
			assert_false(game_pause.is_paused())
		end)
	end)
end
