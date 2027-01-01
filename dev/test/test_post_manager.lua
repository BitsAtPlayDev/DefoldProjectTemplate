--
-- test_post_manager.lua
--
local mock = require "deftest.mock.mock"
local post_manager = require "game_api.post_manager"

-- IDs used only by these tests
local IDS = { TEST_EVENT = hash("test_event") }
local EVENT = IDS.TEST_EVENT

return function()
	describe("post_manager", function()
		local sent -- what post_manager passed to msg.post

		before(function()
			post_manager.init(IDS) -- empties the receiver list
			sent = {}
			mock.mock(msg)
			msg.post.replace(function(url, msg_id, data)
				sent[#sent + 1] = { url = url, msg_id = msg_id, data = data }
			end)
		end)

		after(function()
			mock.unmock(msg)
		end)

		test("sends the ID and data to a receiver", function()
			post_manager.add_receiver(EVENT, "a")
			post_manager.msg(EVENT, { amount = 7 })

			assert_equal(1, #sent)
			assert_equal("a", sent[1].url)
			assert_equal(EVENT, sent[1].msg_id)
			assert_equal(7, sent[1].data.amount)
		end)

		test("sends to every receiver, in the order added", function()
			post_manager.add_receiver(EVENT, "a")
			post_manager.add_receiver(EVENT, "b")
			post_manager.msg(EVENT)

			assert_equal(2, #sent)
			assert_equal("a", sent[1].url)
			assert_equal("b", sent[2].url)
		end)

		test("uses the calling script when no URL is given", function()
			post_manager.add_receiver(EVENT)
			post_manager.msg(EVENT)

			assert_equal(msg.url(), sent[1].url)
		end)

		test("stops sending to a removed receiver", function()
			post_manager.add_receiver(EVENT, "a")
			post_manager.add_receiver(EVENT, "b")
			post_manager.remove_receiver(EVENT, "a")
			post_manager.msg(EVENT)

			assert_equal(1, #sent)
			assert_equal("b", sent[1].url)
		end)

		test("sends nothing when nobody is listening", function()
			post_manager.msg(EVENT)

			assert_equal(0, #sent)
		end)

		test("rejects a duplicate receiver", function()
			post_manager.add_receiver(EVENT, "a")

			assert_error(function() post_manager.add_receiver(EVENT, "a") end)
		end)

		test("rejects removing a receiver that was never added", function()
			assert_error(function() post_manager.remove_receiver(EVENT, "a") end)
		end)

		test("rejects an unknown message ID", function()
			local unknown = hash("not_registered")

			assert_error(function() post_manager.add_receiver(unknown, "a") end)
			assert_error(function() post_manager.msg(unknown) end)
		end)
	end)
end
