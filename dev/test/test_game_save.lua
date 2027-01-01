--
-- test_game_save.lua
--
return function()
	describe("game_save", function()
		local real = {}
		local file      -- what is in the save file
		local saves     -- how many times it was saved
		local game_save

		-- a fresh copy of the module, as after starting the game again
		local function restart()
			package.loaded["game_api.game_save"] = nil
			game_save = require("game_api.game_save")
		end

		before(function()
			file, saves = {}, 0
			real.module, real.load, real.save = package.loaded["game_api.game_save"], sys.load, sys.save
			sys.load = function() return file end
			sys.save = function(_, data)
				saves = saves + 1
				file = { settings = {}, progress = {} }
				for section, values in pairs(data) do
					for key, value in pairs(values) do file[section][key] = value end
				end
				return true
			end
			restart()
		end)

		after(function()
			package.loaded["game_api.game_save"], sys.load, sys.save = real.module, real.load, real.save
		end)

		test("gives the default until something is set", function()
			assert_equal(5, game_save.get("progress", "level", 5))
			game_save.set("progress", "level", 2)
			assert_equal(2, game_save.get("progress", "level", 5))

			game_save.set("settings", "music_on", false) -- false is a value too
			assert_false(game_save.get("settings", "music_on", true))
		end)

		test("remembers values after a restart", function()
			game_save.set("progress", "level", 3)
			game_save.new_frame(100)
			restart()
			assert_equal(3, game_save.get("progress", "level", 1))
		end)

		test("saves only after a change, and at most once a second", function()
			game_save.new_frame(100)
			assert_equal(0, saves)

			for i = 1, 60 do
				game_save.set("progress", "score", i)
				game_save.new_frame(100 + i / 100)
			end
			assert_equal(1, saves)

			game_save.new_frame(102) -- the last change isn't lost
			game_save.new_frame(104)
			assert_equal(2, saves)
			assert_equal(60, file.progress.score)

			game_save.set("progress", "score", 60) -- the same value
			game_save.new_frame(106)
			assert_equal(2, saves)
		end)

		test("clears one section and keeps the other", function()
			game_save.set("progress", "level", 3)
			game_save.set("settings", "music_on", false)
			game_save.clear("progress")
			game_save.save()
			restart()
			assert_equal(1, game_save.get("progress", "level", 1))
			assert_false(game_save.get("settings", "music_on", true))
		end)

		test("goes on without a save that can't be read or written", function()
			sys.load = function() error("damaged") end
			sys.save = function() error("no room") end
			assert_equal(1, game_save.get("progress", "level", 1))
			game_save.set("progress", "level", 2)
			game_save.new_frame(100)
			assert_equal(2, game_save.get("progress", "level", 1))

			file = "not a table"
			sys.load = function() return file end
			restart()
			assert_equal(1, game_save.get("progress", "level", 1))
		end)

		test("stops on a section that doesn't exist", function()
			assert_error(function() game_save.get("progres", "level", 1) end)
		end)
	end)
end
