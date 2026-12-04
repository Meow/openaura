--- The `openaura_net` module: OpenAura's networking on top of the net library, through Cable
-- (`cable.lua`) with NFS (`nfs.lua`) as its serializer. It runs on both realms before the framework
-- loads.
--
-- * Usermessages: `umsg.Start`/`umsg.*`/`umsg.End` on the server send one Cable message that holds
--   the name and the written values, and the client hands it to `usermessage.IncomingMessage` with a
--   reader that offers the `bf_read` methods, so `usermessage.Hook` handlers work unchanged and the
--   255-byte limit of usermessages is gone.
-- * OpenAura's data streams: once the gamemode has loaded, `openAura:StartDataStream` sends one
--   Cable message on either realm, received into `openAura.DataStreamHooks`, in place of chunks of
--   glon over usermessages and console commands. Functions and other values glon skipped are left
--   out of the data, and tables that contain themselves are cut at the repeat.
-- * The `datastream` library of Garry's Mod 12 (`StreamToClients`, `StreamToServer`, `Hook`), which
--   OpenAura itself does not call. Streams complete at once: the completion callback runs right after
--   sending, and the accept callback of `StreamToServer` is never called.
-- @module [openaura_net]
-- @realm [shared]

if OPENAURA_NET then return end

OPENAURA_NET = true

NFS = NFS or include('includes/modules/nfs.lua')
Cable = Cable or include('includes/modules/cable.lua')

local USERMESSAGE = 'openaura_umsg'
local DATA_STREAM = 'openaura_ds'
local DATASTREAM = 'openaura_datastream'

local sendable_types = {
  boolean = true,
  number = true,
  string = true,
  Entity = true,
  Player = true,
  Weapon = true,
  Vehicle = true,
  NPC = true,
  NextBot = true,
  Vector = true,
  Angle = true,
  VMatrix = true
}

local function sendable(value, seen)
  if !istable(value) then
    if sendable_types[type(value)] then
      return value
    end

    return nil
  end

  if seen[value] then
    return nil
  end

  seen[value] = true

  local copy = {}

  for k, v in pairs(value) do
    local key = sendable(k, seen)

    if key != nil then
      copy[key] = sendable(v, seen)
    end
  end

  seen[value] = nil

  return setmetatable(copy, getmetatable(value) == FindMetaTable('Color') and getmetatable(value) or nil)
end

local function to_sendable(value)
  return sendable(value, {})
end

local stream_id = 0

if SERVER then
  Cable.check_networked_string(USERMESSAGE)
  Cable.check_networked_string(DATA_STREAM)
  Cable.check_networked_string(DATASTREAM)

  local message

  local function writer(convert)
    return function(value)
      if !message then return end

      if convert then
        value = convert(value)
      end

      message.count = message.count + 1
      message.values[message.count] = value
    end
  end

  local function to_integer(value)
    value = tonumber(value) or 0

    if value < 0 then
      return math.ceil(value)
    end

    return math.floor(value)
  end

  local function to_bool(value)
    return value and true or false
  end

  function umsg.Start(name, filter)
    message = { name = name, filter = filter, values = {}, count = 0 }
  end

  umsg.String = writer(tostring)
  umsg.Char = writer(to_integer)
  umsg.Short = writer(to_integer)
  umsg.Long = writer(to_integer)
  umsg.Float = writer(tonumber)
  umsg.Bool = writer(to_bool)
  umsg.Entity = writer()
  umsg.Vector = writer()
  umsg.VectorNormal = writer()
  umsg.Angle = writer()

  function umsg.PoolString()
  end

  function umsg.End()
    local finished = message

    message = nil

    if !finished then return end

    Cable.send(finished.filter, USERMESSAGE, finished.name, unpack(finished.values, 1, finished.count))
  end

  Cable.receive(DATA_STREAM, function(sender, name, data)
    local callback = openAura and openAura.DataStreamHooks[name]

    if callback then
      callback(sender, data)
    end
  end)

  local function install_data_streams()
    function openAura:StartDataStream(player, name, data)
      if type(player) != 'table' then
        if !player then
          player = _player.GetAll()
        else
          player = { player }
        end
      end

      local players = {}

      for k, v in pairs(player) do
        if type(v) == 'Player' then
          players[#players + 1] = v
        elseif type(k) == 'Player' then
          players[#players + 1] = k
        end
      end

      Cable.send(players, DATA_STREAM, name, to_sendable(data))
    end
  end

  hook.Add('PostGamemodeLoaded', 'openaura_net', function()
    if openAura then
      install_data_streams()
    end
  end)

  datastream = datastream or {}
  datastream.hooks = datastream.hooks or {}

  function datastream.Hook(handler, callback)
    datastream.hooks[handler] = callback
  end

  function datastream.StreamToClients(target, handler, data, callback)
    stream_id = stream_id + 1

    if istable(target) then
      local players = {}

      for _, v in pairs(target) do
        players[#players + 1] = v
      end

      target = players
    end

    Cable.send(target, DATASTREAM, handler, stream_id, to_sendable(data))

    if callback then
      callback(stream_id)
    end

    return stream_id
  end

  Cable.receive(DATASTREAM, function(sender, handler, id, data)
    local callback = datastream.hooks[handler]

    if !callback or hook.Call('AcceptStream', GAMEMODE, sender, handler, id) == false then return end

    callback(sender, handler, id, glon and glon.encode(data) or '', data)
  end)
else
  local fallbacks = {
    ReadString = '',
    ReadChar = 0,
    ReadShort = 0,
    ReadLong = 0,
    ReadFloat = 0,
    ReadBool = false
  }

  local reader_meta = {}
  reader_meta.__index = reader_meta

  local function read_next(reader, check)
    reader.index = reader.index + 1

    local value = reader.values[reader.index]

    if value != nil and check(value) then
      return value
    end
  end

  local function scalar_reader(name, check)
    reader_meta[name] = function(self)
      local value = read_next(self, check)

      if value == nil then
        return fallbacks[name]
      end

      return value
    end
  end

  scalar_reader('ReadString', isstring)
  scalar_reader('ReadChar', isnumber)
  scalar_reader('ReadShort', isnumber)
  scalar_reader('ReadLong', isnumber)
  scalar_reader('ReadFloat', isnumber)
  scalar_reader('ReadBool', isbool)

  function reader_meta:ReadEntity()
    return read_next(self, isentity) or NULL
  end

  function reader_meta:ReadVector()
    return read_next(self, isvector) or Vector(0, 0, 0)
  end

  reader_meta.ReadVectorNormal = reader_meta.ReadVector

  function reader_meta:ReadAngle()
    return read_next(self, isangle) or Angle(0, 0, 0)
  end

  function reader_meta:Reset()
    self.index = 0
  end

  Cable.receive(USERMESSAGE, function(name, ...)
    usermessage.IncomingMessage(name, setmetatable({ values = { ... }, index = 0 }, reader_meta))
  end)

  Cable.receive(DATA_STREAM, function(name, data)
    local callback = openAura and openAura.DataStreamHooks[name]

    if callback then
      callback(data)
    end
  end)

  local function install_data_streams()
    function openAura:StartDataStream(name, data)
      Cable.send(DATA_STREAM, name, to_sendable(data))
    end
  end

  hook.Add('PostGamemodeLoaded', 'openaura_net', function()
    if openAura then
      install_data_streams()
    end
  end)

  datastream = datastream or {}
  datastream.hooks = datastream.hooks or {}

  function datastream.Hook(handler, callback)
    datastream.hooks[handler] = callback
  end

  function datastream.StreamToServer(handler, data, callback)
    stream_id = stream_id + 1

    Cable.send(DATASTREAM, handler, stream_id, to_sendable(data))

    if callback then
      callback(stream_id)
    end

    return stream_id
  end

  Cable.receive(DATASTREAM, function(handler, id, data)
    local callback = datastream.hooks[handler]

    if callback then
      callback(handler, id, glon and glon.encode(data) or '', data)
    end
  end)
end
