--
-- main_message_ids.lua
--  System messages, useful in any game. Messages for one game go in game/game_message_ids.lua.
--
---@enum main_msg_id
return {
  RESTART_GAME = hash("restart_game"),                  -- nil, starts the game over, see main.script
  INPUT_DEVICE_CHANGED = hash("input_device_changed")   -- {device:string}, see util/input_device.lua
}
