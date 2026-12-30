--
-- gui_text.lua
--  Text for the debug displays (log_view, diag_info and pause_info in main), sized in screen
--  points: pixels times the display scale or density. It stays the same size, and sharp, however big
--  the window is. The GUI scene needs the fonts "default" (log_view.font) and "large"
--  (log_view_large.font).
--
local M = {}

local FONT_SIZE = 12       -- the size of text on screen
local LARGE_FONT_SIZE = 32 -- log_view_large.font, for dense screens

local SYSTEM_NAME = sys.get_sys_info().system_name
M.IS_PHONE_APP = SYSTEM_NAME == "Android" or SYSTEM_NAME == "iPhone OS"

-- screen pixels in a point
function M.pixels_per_point()
	-- phone apps report a display scale of 1, so go by the density; 160 dpi is one point
	if M.IS_PHONE_APP then return window.get_display_density_scale(160) end
	return window.get_display_scale()
end

-- the sizes for laying out a GUI in this window, for the script that draws it:
--   unit    GUI units in a point; multiply sizes in points by this
--   points  screen pixels in a point
--   fit     screen pixels in a GUI unit: how much the engine enlarges the GUI to fit the window
function M.get_sizes(window_width, window_height)
	local fit = math.min(window_width / gui.get_width(), window_height / gui.get_height())
	local points = M.pixels_per_point()
	return points / fit, points, fit
end

-- a text node whose position is its top left corner. unit is GUI units per point.
function M.new_node(position, unit, points)
	local node = gui.new_text_node(position, "")
	gui.set_pivot(node, gui.PIVOT_NW)
	-- the small font would blur if enlarged much, so dense screens use the large one
	local scale = unit
	if points > 1.5 then
		gui.set_font(node, "large")
		scale = unit * FONT_SIZE / LARGE_FONT_SIZE
	else
		gui.set_font(node, "default")
	end
	gui.set_scale(node, vmath.vector3(scale, scale, 1))
	return node
end

return M
