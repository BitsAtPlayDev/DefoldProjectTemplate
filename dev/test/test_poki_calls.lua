--
-- test_poki_calls.lua
--
return function()
	describe("poki_calls", function()
		local NAMES = { "main.poki_calls", "main.game_pause", "game_api.game_sound" }
		local real = {}
		local calls     -- what Poki was told, in order
		local answer    -- call it with a status, as Poki does
		local is_paused, is_silent
		local poki_calls

		before(function()
			for _, name in ipairs(NAMES) do real[name] = package.loaded[name] end
			calls, answer, is_paused, is_silent = {}, nil, false, false
			package.loaded["main.game_pause"] = { set = function(_, is_on) is_paused = is_on end }
			package.loaded["game_api.game_sound"] = { set_silent = function(_, is_on) is_silent = is_on end }
			package.loaded["main.poki_calls"] = nil

			local function add(name) calls[#calls + 1] = name end
			_G.poki_sdk = {
				COMMERCIAL_BREAK_START = 1, COMMERCIAL_BREAK_SUCCESS = 2,
				REWARDED_BREAK_START = 3, REWARDED_BREAK_SUCCESS = 4, REWARDED_BREAK_ERROR = 5,
				gameplay_start = function() add("start") end,
				gameplay_stop = function() add("stop") end,
				commercial_break = function(callback) add("ad"); answer = function(status) callback(nil, status) end end,
				rewarded_break = function(callback) add("reward"); answer = function(status) callback(nil, status) end end,
			}
			poki_calls = require("main.poki_calls")
		end)

		after(function()
			_G.poki_sdk = nil
			for _, name in ipairs(NAMES) do package.loaded[name] = real[name] end
		end)

		local function get_calls() return table.concat(calls, " ") end

		test("reports a pause, and an ad before play goes on", function()
			local is_resumed = false
			poki_calls.start_gameplay()
			poki_calls.pause_gameplay()
			poki_calls.resume_gameplay(function() is_resumed = true end)
			assert_equal("start stop ad", get_calls())
			assert_false(is_resumed)
			assert_true(poki_calls.is_ad_break_on())
			assert_true(is_paused)
			assert_false(is_silent) -- no ad yet, and perhaps there won't be one

			answer(poki_sdk.COMMERCIAL_BREAK_START)
			assert_true(is_silent)
			answer(poki_sdk.COMMERCIAL_BREAK_SUCCESS)
			assert_true(is_resumed)
			assert_false(is_paused or is_silent or poki_calls.is_ad_break_on())
			assert_equal("start stop ad start", get_calls())
		end)

		test("has no ad for a pause before play starts", function()
			local is_resumed = false
			poki_calls.pause_gameplay()
			poki_calls.resume_gameplay(function() is_resumed = true end)
			assert_true(is_resumed)
			assert_equal("", get_calls())
		end)

		test("restarts after a death, and from the pause menu", function()
			poki_calls.start_gameplay()
			poki_calls.stop_gameplay()
			poki_calls.end_scene()
			poki_calls.commercial_break(function() end)
			answer(poki_sdk.COMMERCIAL_BREAK_SUCCESS)
			poki_calls.start_gameplay()
			assert_equal("start stop ad start", get_calls())

			poki_calls.pause_gameplay()
			poki_calls.end_scene()
			poki_calls.commercial_break(function() end)
			answer(poki_sdk.COMMERCIAL_BREAK_SUCCESS)
			poki_calls.start_gameplay()
			assert_equal("start stop ad start stop ad start", get_calls())
		end)

		test("gives an error for the wrong order, and doesn't tell Poki", function()
			assert_error(function() poki_calls.stop_gameplay() end)
			assert_equal("", get_calls())

			poki_calls.start_gameplay()
			assert_error(function() poki_calls.start_gameplay() end)
			assert_error(function() poki_calls.end_scene() end)
			assert_error(function() poki_calls.rewarded_break(function() end) end)
			assert_equal("start", get_calls())

			poki_calls.stop_gameplay()
			assert_error(function() poki_calls.stop_gameplay() end)
			poki_calls.commercial_break(function() end)
			assert_error(function() poki_calls.start_gameplay() end) -- during an ad
			assert_equal("start stop ad", get_calls())
		end)

		test("puts the wrong order right in a release build", function()
			local was_debug = IS_DEBUG
			_G.IS_DEBUG = false
			poki_calls.stop_gameplay()
			poki_calls.start_gameplay()
			poki_calls.start_gameplay()
			poki_calls.end_scene()
			poki_calls.commercial_break(function() end)
			_G.IS_DEBUG = was_debug
			assert_equal("start stop ad", get_calls())
		end)

		test("gives the reward only after the whole ad", function()
			local rewards = {}
			for _, status in ipairs({ "REWARDED_BREAK_SUCCESS", "REWARDED_BREAK_ERROR" }) do
				poki_calls.rewarded_break(function(is_rewarded) rewards[#rewards + 1] = is_rewarded end)
				answer(poki_sdk.REWARDED_BREAK_START)
				answer(poki_sdk[status])
			end
			assert_equal(2, #rewards)
			assert_true(rewards[1])
			assert_false(rewards[2])
		end)
	end)
end
