--
-- main_message_ids.lua
--  System messages, useful in any game. Messages for one game go in game/game_message_ids.lua.
--
---@enum main_msg_id
return {
  CHANGE_SCENE = hash("change_scene"),                  -- {scene:string, data:table?}, goes to another scene
  SCENE_STARTED = hash("scene_started"),                -- {scene:string, data:table}, sent to the new scene, after init
  RESTART_GAME = hash("restart_game"),                  -- nil, starts the current scene over, with the same data
  INPUT_DEVICE_CHANGED = hash("input_device_changed")   -- {device:string}, see util/input_device.lua
}
