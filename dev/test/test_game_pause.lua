--
-- test_game_pause.lua
--
local game_pause = require "main.game_pause"

local FRAME = 1 / 60 -- seconds

return function()
	describe("game_pause", function()
		local real_post = msg.post
		local factors -- the time steps sent to the game
		local posted  -- which messages went to which address

		before(function()
			factors, posted = {}, {}
			game_pause.init("game")
			game_pause.set_proxy("proxy")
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

		test("takes a pause along to the next scene", function()
			game_pause.set("ad", true)
			local speeds = {}
			msg.post = function(url, message_id, message)
				if message_id == "set_time_step" then speeds[url] = message.factor end
			end
			game_pause.set_proxy("other proxy")
			assert_same({ ["proxy"] = 1, ["other proxy"] = 0 }, speeds)

			game_pause.set("ad", false)
			assert_same({ ["proxy"] = 1, ["other proxy"] = 1 }, speeds)
		end)

		test("changes no speed for a new scene when it isn't paused", function()
			game_pause.set_proxy("other proxy")
			assert_same({}, factors)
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

		test("steps for a single frame", function()
			game_pause.set("menu", true)
			game_pause.step(0)
			assert_same({ 0 }, factors)

			game_pause.new_frame(FRAME) -- the end of the frame with the key press
			assert_same({ 0, 1 }, factors)
			game_pause.new_frame(FRAME) -- the game has run one frame
			assert_same({ 0, 1, 0 }, factors)

			game_pause.new_frame(FRAME)
			assert_same({ 0, 1, 0 }, factors)
			assert_true(game_pause.is_paused())
		end)

		test("steps for the same time at any frame rate", function()
			for rate, frames_expected in pairs({ [30] = 8, [60] = 15, [90] = 23, [144] = 36 }) do
				game_pause.set("menu", true)
				game_pause.step(0.25)
				for _ = 1, 100 do game_pause.new_frame(1 / rate) end
				local _, frames = game_pause.get_info()
				assert_equal(frames_expected, frames)
				game_pause.set("menu", false)
			end
		end)

		test("steps for the time asked when the frame rate changes", function()
			game_pause.set("menu", true)
			game_pause.step(0.25)
			game_pause.new_frame(0.1) -- before the step starts, so it doesn't count
			for _, dt in ipairs({ 0.1, 0.02, 0.1, 0.01, 0.05, 0.1 }) do game_pause.new_frame(dt) end
			local _, frames = game_pause.get_info()
			assert_equal(5, frames) -- 0.23 seconds after four frames, 0.28 after five
		end)

		test("ignores a step while running or already stepping", function()
			game_pause.step(0)
			game_pause.new_frame(FRAME)
			assert_same({}, factors)

			game_pause.set("menu", true)
			game_pause.step(0)
			game_pause.new_frame(FRAME)
			game_pause.step(1) -- ignored
			game_pause.new_frame(FRAME)
			assert_same({ 0, 1, 0 }, factors)
		end)

		test("keeps running when resumed during a step", function()
			game_pause.set("menu", true)
			game_pause.step(0)
			game_pause.new_frame(FRAME)
			game_pause.set("menu", false)
			game_pause.new_frame(FRAME)
			game_pause.new_frame(FRAME)

			assert_same({ 0, 1, 1 }, factors)
		end)

		test("tells why it is paused and how far it was stepped", function()
			assert_nil(game_pause.get_info())

			game_pause.set("menu", true)
			game_pause.set("ad", true)
			game_pause.step(2 * FRAME)
			for _ = 1, 5 do game_pause.new_frame(FRAME) end
			local reasons, frames = game_pause.get_info()
			assert_equal("ad, menu", reasons)
			assert_equal(2, frames)

			game_pause.set("menu", false)
			game_pause.set("ad", false)
			game_pause.set("ad", true)
			reasons, frames = game_pause.get_info()
			assert_equal("ad", reasons)
			assert_equal(0, frames)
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
