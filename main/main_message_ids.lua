--
-- main_message_ids.lua
--  System messages, useful in any game. Messages for one game go in game/game_message_ids.lua.
--
---@enum main_msg_id
return {
  CHANGE_SCENE = hash("change_scene"),                  -- {scene:string, data:table?, ad_break:boolean?}, goes to another scene; ad_break only on the way into play
  SCENE_STARTED = hash("scene_started"),                -- {scene:string, data:table}, sent to the new scene, after init
  RESTART_GAME = hash("restart_game"),                  -- nil, starts the current scene over, with the same data
  GAMEPLAY_STARTED = hash("gameplay_started"),          -- nil, from the game: the player starts to play, see main/poki_calls.lua
  GAMEPLAY_STOPPED = hash("gameplay_stopped"),          -- nil, from the game: the player died, finished the level or went to a menu
  SHOW_REWARD_AD = hash("show_reward_ad"),              -- nil, from the game: the player chose to watch an ad; answers with REWARD_AD_DONE
  REWARD_AD_DONE = hash("reward_ad_done"),              -- {is_rewarded:boolean}, give the reward only if this is true
  TOGGLE_PAUSE = hash("toggle_pause"),                  -- nil, pauses the game for the player, or ends that pause
  PAUSE_CHANGED = hash("pause_changed"),                -- {is_paused:boolean, is_stepping:boolean}, only the player's pause, not an ad's
  INPUT_DEVICE_CHANGED = hash("input_device_changed")   -- {device:string}, see game_api/input_device.lua
}
