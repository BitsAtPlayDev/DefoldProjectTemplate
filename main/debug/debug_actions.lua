--
-- debug_actions.lua
--  The names of the inputs for debugging, for on_input: if action_id == DEBUG_ACTION.RESTART then
--  To rename one, change the text here and in game/game.input_binding.
--  The inputs for playing are in game/game_actions.lua.
--
---@enum debug_action
local actions = {
  RESTART = hash("debug_restart"),                   -- R, starts the scene over
  STEP_FAR = hash("debug_step_far"),                 -- slash, runs a paused game for several frames
  QUICK_EXIT = hash("debug_quick_exit"),             -- Esc, closes the game
  STEP_FRAME = hash("debug_step_frame"),             -- period, runs a paused game for one frame
  CYCLE_LOG_MODE = hash("debug_cycle_log_mode"),     -- backslash, the on-screen log
  CYCLE_DIAG_INFO = hash("debug_cycle_diag_info")    -- backquote, the frame rate and memory
}

-- A mistyped name would be nil, and so is the action of a mouse movement, so stop with an error.
return setmetatable(actions, {
  __index = function(_, name) error("no debug action named " .. tostring(name), 2) end
})
