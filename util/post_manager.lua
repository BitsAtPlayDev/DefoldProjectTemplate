--
-- post_manager.lua
--
local M = {}

M._receivers = {}

------------------------------------------------------------------------------ init
---@param msg_ids table
M.init = function( msg_ids )
  lout( "init post_manager" )

  assert( msg_ids, "message id table is nil" )

  for msg_name, msg_id in pairs( msg_ids ) do
    lout( " " .. msg_name .. " " .. msg_id )
    M._receivers[msg_id] = {}
  end
end


------------------------------------------------------------------------------- add_receiver
---@param msg_id any
---@param receiver_url any? defaults to the calling script
M.add_receiver = function( msg_id, receiver_url )
  assert( msg_id, "message id is nil" )
  receiver_url = receiver_url or msg.url()

  local urls = M._receivers[msg_id]
  assert( urls, "msg id not found: " .. msg_id )

  -- check for duplicates
  for i = 1, #urls do
    assert( urls[i] ~= receiver_url, "duplicate receiver url: " .. receiver_url )
  end

  urls[#urls + 1] = receiver_url
end


------------------------------------------------------------------------------- remove_receiver
---@param msg_id msg_id
---@param receiver_url url? defaults to the calling script
M.remove_receiver = function( msg_id, receiver_url )
  assert( msg_id, "message id is nil" )
  receiver_url = receiver_url or msg.url()

  local urls = M._receivers[msg_id]
  assert( urls, "message id not found: " .. msg_id )

  local was_found = false
  for i, url in ipairs( urls ) do
    if url == receiver_url then
      table.remove( urls, i )
      was_found = true;
      break
    end
  end
  assert( was_found, "receiver url not found: " .. receiver_url )
end


------------------------------------------------------------------------------- msg
---@param msg_id userdata
---@param data table?
M.msg = function( msg_id, data )
  assert( msg_id, "message id is nil" )

  local urls = M._receivers[msg_id]
  assert( urls, "message id not found: " .. msg_id )

  for i = 1, #urls do
    msg.post( urls[i], msg_id, data )
  end
end


return M
