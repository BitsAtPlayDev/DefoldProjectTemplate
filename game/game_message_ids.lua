--
-- game_message_ids.lua
--
---@enum game_msg_id
return {
  GAME_OVER = hash("game_over"),            -- nil
  PLAYER_DAMAGED = hash("player_damaged")   -- {damage_amount:integer}
}
