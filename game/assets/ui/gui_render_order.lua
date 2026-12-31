--
-- gui_render_order.lua
--  Which GUI is drawn over which, from top to bottom. The highest number is on top; Defold allows
--  0 to 15. In a GUI script's init: gui.set_render_order(GUI_RENDER_ORDER.PAUSE_MENU)
--
---@enum gui_render_order
local orders = {
  LOG_VIEW = 15,      -- debug
  DIAG_INFO = 15,     -- debug, in the other corner
  PAUSE_INFO = 14,    -- debug
  SCREEN_FADE = 13,   -- covers the game and its menus while the scene changes
  PAUSE_MENU = 12
  -- 1 to 11 are free for the game's own GUIs, such as a score display
  -- 0 is what a GUI has when it doesn't set one
}

-- stop with an error on a mistyped name
return setmetatable(orders, {
  __index = function(_, name) error("no gui render order named " .. tostring(name), 2) end
})
