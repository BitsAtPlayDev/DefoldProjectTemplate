--
-- lout.lua
--  logging with time stamps and frame indication
--
-- Time stamps are milliseconds since this module was first loaded.
--
local log_buffer = require("main.debug.log_buffer")
local gettime = socket.gettime
local stdout = io.stdout
local format = string.format
local concat = table.concat

local BOLD_ON = '•'
local BOLD_OFF = '·'

local bold_state = BOLD_OFF
local bold_toggle = false

local frame_count = 0
local prev_frame_count = 0

local start_time = gettime()


-- called during render script update()
_G._lout_new_frame = function()
  frame_count = frame_count + 1
end


return function(...)
  -- need to toggle bold state?
  if prev_frame_count ~= frame_count then
    prev_frame_count = frame_count
    bold_toggle = not bold_toggle
    bold_state = bold_toggle and BOLD_ON or BOLD_OFF
  end

  -- convert every argument to a string, including nil, booleans and tables
  local parts = {}
  for i = 1, select("#", ...) do
    parts[i] = tostring((select(i, ...)))
  end

  local timestamp = (gettime() - start_time) * 1000
  local text = concat(parts, " ")
  stdout:write(format("%s%05d %s\n", bold_state, timestamp, text))
  stdout:flush()

  -- keep it for the on-screen log
  if IS_DEBUG then
    log_buffer.add(log_buffer.shared, frame_count, bold_state, timestamp, text)
  end
end
