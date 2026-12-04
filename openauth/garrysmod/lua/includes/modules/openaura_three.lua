--- The `openaura_three` module. The framework only uses its networking library to close the
-- connection of a kicked player, with `CNetChan(index):Shutdown(reason)` in `playerMeta:Kick`; this
-- module offers that one call on top of the kick of the engine, which it keeps before the framework
-- replaces `Player.Kick`.
-- @module [CNetChan]
-- @realm [server]

local engine_kick = FindMetaTable('Player').Kick

--- The network channel of a player, which can only be shut down.
local channel_meta = {}
channel_meta.__index = channel_meta

--- Disconnects the player of the channel with a reason.
-- @param reason [String]
function channel_meta:Shutdown(reason)
  local target = Entity(self.index)

  if !IsValid(target) or !target:IsPlayer() then return end

  engine_kick(target, reason)
end

--- Returns the network channel of the player with an entity index.
-- @param index [Number]
-- @return [Map the channel]
function CNetChan(index)
  return setmetatable({ index = index }, channel_meta)
end
