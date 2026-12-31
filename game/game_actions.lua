--
-- game_actions.lua
--  The names of the game's inputs, for on_input: if action_id == GAME_ACTION.TOUCH then
--  To rename one, change the text here and in game/game.input_binding.
--
---@enum game_action
local actions = {
  UP = hash("up"),                  -- up arrow, W, left stick or D-pad
  DOWN = hash("down"),              -- down arrow, S, left stick or D-pad
  LEFT = hash("left"),              -- left arrow, A, left stick or D-pad
  RIGHT = hash("right"),            -- right arrow, D, left stick or D-pad
  TOUCH = hash("touch"),            -- left mouse button or a finger
  PAUSE = hash("pause"),            -- P
  PRIMARY = hash("primary"),        -- Space, left mouse button, a finger or the bottom gamepad button
  MULTITOUCH = hash("multitouch")   -- all fingers together
}

-- A mistyped name would be nil, and so is the action of a mouse movement, so stop with an error.
return setmetatable(actions, {
  __index = function(_, name) error("no game action named " .. tostring(name), 2) end
})
