--- The `openaura_core` module in Lua, in place of `gm_openaura_core.dll`. A schema loads it with
-- `require('openaura_core')` at the top of its `init.lua`: it makes the `GM` table of the schema the
-- `openAura` global, derives the schema from the OpenAura gamemode, defines the gamemode functions
-- the framework expects from the module and the `openAuth` table the framework calls. It makes no
-- network requests and has no licensing checks. `openAuth.LoadDLC` runs a readable, patched copy from
-- `lua/openauth_dlc/` in place of the encoded chunks of the gamemode that end or hang the server or
-- run remote commands, and refuses unknown chunks that do. It also loads the modules that stand in
-- for the parts of Garry's Mod 12 the framework needs, and creates the database and its tables.
-- ```
-- require('openaura_core')
-- ```
-- @module [openAuth]
-- @realm [server]

openAuth = {}

--- The version of the authentication module, as `openAura:GetAuthVersion` reports it.
local auth_version = 3

--- The patched copies `openAuth.LoadDLC` runs in place of encoded chunks, by the SHA-256 of the
-- decoded chunk: the licensing timers with their kill switches commented out, and the remote
-- console command commented out.
local patched_chunks = {
  ['7bae31ad61b9d9940e7638d45bcd3848d5eb03648616d880c2464b0f3d828462'] = 'openauth_dlc/sv_auto_line3005.lua',
  ['3daece9e9762bca27816b201d346a2efc8015681fb24429718dea26ae80c702b'] = 'openauth_dlc/sv_auto_line3844.lua'
}

--- Plain-text markers of the encoded chunks `openAuth.LoadDLC` refuses to run: the remote console
-- command, and the licensing timers that end the server process or hang it in an endless loop.
local refused_markers = {
  'aura_netmsg',
  'ExitSystem',
  'SystemEnforced'
}

--- The digit substitution of the encoded chunks, from the encoded character to the plain one.
local digit_map = {
  ['0'] = '|',
  ['1'] = '8',
  ['2'] = '5',
  ['3'] = '1',
  ['4'] = '6',
  ['5'] = '7',
  ['6'] = '9',
  ['7'] = '4',
  ['8'] = '3',
  ['9'] = '2',
  ['-'] = '0'
}

local function find_refused_marker(source)
  for _, marker in ipairs(refused_markers) do
    if string.find(source, marker, 1, true) then
      return marker
    end
  end
end

--- Decodes an encoded chunk. The first character is the key digit; the rest, once every character
-- goes through the digit substitution, is a list of numbers separated by `|`, each of them a byte
-- of the source plus the key.
-- @param encoded [String]
-- @return [String the Lua source]
function openAuth.decode(encoded)
  local key = tonumber(string.sub(encoded, 1, 1))
  local values = string.gsub(string.sub(encoded, 2), '[%d%-]', digit_map)
  local bytes = {}

  for value in string.gmatch(values, '%d+') do
    bytes[#bytes + 1] = string.char(tonumber(value) - key)
  end

  return table.concat(bytes)
end

--- Decodes an encoded chunk and runs it as `openAuth_loadDLC`, or runs its patched copy when it has
-- one. A chunk without one that contains a refused marker is reported in the console and not run.
-- @param encoded [String]
function openAuth.LoadDLC(encoded)
  local source = openAuth.decode(encoded)
  local patched = patched_chunks[util.SHA256(source)]

  if patched then
    include(patched)

    return
  end

  local marker = find_refused_marker(source)

  if marker then
    MsgN('[openAuth] Refused to run an encoded chunk that contains "'..marker..'".')

    return
  end

  RunString(source, 'openAuth_loadDLC')
end

--- Turns on the checks the framework runs every tick. Called by `openAura:InitPostEntity`.
function openAuth.EnableTick()
  openAura.ShouldTick = true
end

do
  local function quote_identifier(name)
    return '`'..string.gsub(name, '`', '``')..'`'
  end

  local function run_query(database, sql)
    local query = database:query(sql)

    query:start()
    query:wait()

    local error_message = query:error()

    if error_message and error_message != '' then
      MsgN('[openAuth] '..error_message..' in the query: '..sql)

      return false
    end

    return true
  end

  local function create_database(host, username, password, database_name)
    if !pcall(require, 'mysqloo') or !mysqloo then
      return false
    end

    local database = mysqloo.connect(host, username, password, '', 3306)

    database:connect()
    database:wait()

    if database:status() != mysqloo.DATABASE_CONNECTED then
      return false
    end

    run_query(database, 'CREATE DATABASE IF NOT EXISTS '..quote_identifier(database_name))
    database:disconnect(true)

    return true
  end

  local function create_tables(config)
    local characters_table = quote_identifier(config:Get('mysql_characters_table'):Get())
    local players_table = quote_identifier(config:Get('mysql_players_table'):Get())

    run_query(tmysql.database, 'CREATE TABLE IF NOT EXISTS '..characters_table..[[ (
  `_Key` smallint(11) unsigned NOT NULL AUTO_INCREMENT,
  `_Data` text NOT NULL,
  `_Name` varchar(150) NOT NULL,
  `_Ammo` text NOT NULL,
  `_Cash` varchar(150) NOT NULL,
  `_Model` varchar(250) NOT NULL,
  `_Flags` text NOT NULL,
  `_Schema` text NOT NULL,
  `_Gender` varchar(50) NOT NULL,
  `_Faction` varchar(50) NOT NULL,
  `_SteamID` varchar(60) NOT NULL,
  `_SteamName` varchar(150) NOT NULL,
  `_Inventory` text NOT NULL,
  `_OnNextLoad` text NOT NULL,
  `_Attributes` text NOT NULL,
  `_LastPlayed` varchar(50) NOT NULL,
  `_TimeCreated` varchar(50) NOT NULL,
  `_CharacterID` varchar(50) NOT NULL,
  `_RecognisedNames` text NOT NULL,
  PRIMARY KEY (`_Key`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1 AUTO_INCREMENT=1]])

    run_query(tmysql.database, 'CREATE TABLE IF NOT EXISTS '..players_table..[[ (
  `_Key` smallint(11) unsigned NOT NULL AUTO_INCREMENT,
  `_Data` text NOT NULL,
  `_Schema` text NOT NULL,
  `_SteamID` varchar(60) NOT NULL,
  `_Donations` text NOT NULL,
  `_UserGroup` text NOT NULL,
  `_IPAddress` varchar(50) NOT NULL,
  `_SteamName` varchar(150) NOT NULL,
  `_OnNextPlay` text NOT NULL,
  `_LastPlayed` varchar(50) NOT NULL,
  `_TimeJoined` varchar(50) NOT NULL,
  PRIMARY KEY (`_Key`)
) ENGINE=MyISAM DEFAULT CHARSET=latin1 AUTO_INCREMENT=1]])
  end

  local function connect_database(config)
    local host = config:Get('mysql_host'):Get()
    local username = config:Get('mysql_username'):Get()
    local password = config:Get('mysql_password'):Get()
    local database_name = config:Get('mysql_database'):Get()

    if !create_database(host, username, password, database_name) then
      MsgN('[openAuth] Could not connect to the MySQL server at '..host..'.')
      openAura.NoMySQL = true

      return
    end

    local success = pcall(tmysql.initialize, host, username, password, database_name, 3306, 6, 6)

    openAura.NoMySQL = !success

    if success then
      create_tables(config)
    end
  end

  local function restore_time(date_info, default_days, use_local_time)
    if use_local_time then
      local real_day = date_info.wday - 1

      if real_day == 0 then
        real_day = #default_days
      end

      table.Merge(openAura.time, {
        minute = date_info.min,
        hour = date_info.hour,
        day = real_day
      })

      openAura.NextDateTimeThink = SysTime() + (60 - date_info.sec)
    else
      table.Merge(openAura.time, openAura:RestoreSchemaData('time'))
    end
  end

  local function restore_date(date_info, default_date, use_local_date)
    if use_local_date then
      table.Merge(openAura.time, {
        month = date_info.month,
        year = default_date.year,
        day = date_info.yday
      })
    else
      table.Merge(openAura.date, openAura:RestoreSchemaData('date'))
    end
  end

  --- Starts the server side of the framework: imports `mysql.cfg` and `owner.cfg` into the config,
  -- connects to the database, restores the in-game time and date, creates the `aura_log` console
  -- variable, loads the bans and marks the server as authorized. Called by `openAura:Initialize`.
  function openAuth.Initialize()
    local config = openAura.config

    config:Import('../gamemodes/openaura/mysql.cfg')
    config:Import('../gamemodes/openaura/owner.cfg')
    openAura.plugin:Call('OpenAuraCoreLoaded')

    local use_local_date = config:Get('use_local_machine_date'):Get()
    local use_local_time = config:Get('use_local_machine_time'):Get()
    local default_date = openAura.option:GetKey('default_date')
    local default_time = openAura.option:GetKey('default_time')
    local default_days = openAura.option:GetKey('default_days')
    local date_info = os.date('*t')

    connect_database(config)

    if use_local_time then
      config:Get('minute_time'):Set(60)
    end

    config:SetInitialized(true)

    table.Merge(openAura.time, default_time)
    table.Merge(openAura.date, default_date)
    math.randomseed(os.time())

    restore_time(date_info, default_days, use_local_time)
    restore_date(date_info, default_date, use_local_date)

    AURA_CONVAR_LOG = openAura:CreateConVar('aura_log', 1)

    for key, value in pairs(config.stored) do
      openAura.plugin:Call('OpenAuraConfigInitialized', key, value.value)
    end

    openAura.plugin:Call('OpenAuraInitialized')
    openAura:LoadBans()

    openAura:SetAuthed(true)
    openAura.SystemEnforced = true
    openAura.plugin:Call('OpenAuthInitialized', true)
  end
end

if openAura == nil then
  openAura = GM
  openAura.AuthVersion = auth_version

  require('glon')
  require('openaura_compat')
  require('openaura_net')

  AddCSLuaFile('includes/modules/glon.lua')
  AddCSLuaFile('includes/modules/openaura_compat.lua')
  AddCSLuaFile('includes/modules/openaura_net.lua')
  AddCSLuaFile('includes/modules/nfs.lua')
  AddCSLuaFile('includes/modules/cable.lua')
  AddCSLuaFile(string.gsub(GM.Folder, '^gamemodes/', '')..'/gamemode/cl_init.lua')
  DeriveGamemode('openaura')
end

--- Runs every tick once `openAuth.EnableTick` is called; there is nothing to check.
function openAura:ManageThinkChecks()
end

--- Called when a player spawns. A player with a loaded character is reset to the defaults of the
-- config, unless the spawn is a light spawn; a player without one is killed silently.
-- @param target [Player]
function openAura:PlayerSpawn(target)
  if !target:HasInitialized() then
    target:KillSilent()

    return
  end

  target:ShouldDropWeapon(false)

  if !target.lightSpawn then
    self.player:SetWeaponRaised(target, false)
    self.player:SetRagdollState(target, RAGDOLL_RESET)
    self.player:SetAction(target, false)
    self.player:SetDrunk(target, false)

    self.attributes:ClearBoosts(target)
    self.limb:ResetDamage(target)

    self:PlayerSetModel(target)
    self:PlayerLoadout(target)

    if target:FlashlightIsOn() then
      target:Flashlight(false)
    end

    target:SetForcedAnimation(false)
    target:SetCollisionGroup(COLLISION_GROUP_PLAYER)
    target:SetMaxHealth(100)
    target:SetMaxArmor(100)
    target:SetMaterial('')
    target:SetMoveType(MOVETYPE_WALK)
    target:Extinguish()
    target:UnSpectate()
    target:GodDisable()
    target:RunCommand('-duck')
    target:SetColor(255, 255, 255, 255)

    target:SetCrouchedWalkSpeed(self.config:Get('crouched_speed'):Get())
    target:SetWalkSpeed(self.config:Get('walk_speed'):Get())
    target:SetJumpPower(self.config:Get('jump_power'):Get())
    target:SetRunSpeed(self.config:Get('run_speed'):Get())

    if target.firstSpawn then
      local ammo = target:QueryCharacter('ammo')

      for ammo_type, amount in pairs(ammo) do
        if !string.find(ammo_type, 'p_') and !string.find(ammo_type, 's_') then
          target:GiveAmmo(amount, ammo_type)
          ammo[ammo_type] = nil
        end
      end
    else
      target:UnLock()
    end
  end

  if target.lightSpawn and target.lightSpawnCallback then
    target.lightSpawnCallback(target, true)
    target.lightSpawnCallback = nil
  end

  self.plugin:Call('PostPlayerSpawn', target, target.lightSpawn, target.changeClass, target.firstSpawn)
  self.player:SetRecognises(target, target, RECOGNISE_TOTAL)

  target.changeClass = false
  target.lightSpawn = false
end

hook.OpenAuraCall = hook.Call

--- Runs a hook through the plugins of the framework first, with `openAura` as the gamemode when none
-- is given, and through the hook library when no plugin returns a value. Damage hooks get the
-- arguments of Garry's Mod 12 (entity, inflictor, attacker, amount, damage info) and go through
-- `openAura:DoEntityTakeDamageHook`, disconnects of invalid players are dropped and `~` in chat
-- becomes a double quote.
-- @param name [String]
-- @param gamemode [Map]
-- @param ... [Vararg the arguments of the hook]
-- @return [Vararg the values of the first handler that returns any]
function hook.Call(name, gamemode, ...)
  local arguments = { ... }
  local hook_call = hook.OpenAuraCall

  if !gamemode then
    gamemode = openAura
  end

  if name == 'EntityTakeDamage' and type(arguments[2]) == 'CTakeDamageInfo' then
    local damage_info = arguments[2]

    arguments = { arguments[1], damage_info:GetInflictor(), damage_info:GetAttacker(), damage_info:GetDamage(), damage_info }
  end

  if name == 'EntityTakeDamage' and openAura:DoEntityTakeDamageHook(gamemode, arguments) then
    return
  end

  if name == 'PlayerDisconnected' and !IsValid(arguments[1]) then
    return
  end

  if name == 'PlayerSay' then
    arguments[2] = string.Replace(arguments[2], '~', '"')
  end

  local value = openAura.plugin:CallCachedHook(name, nil, unpack(arguments))

  if value == nil then
    return hook_call(name, gamemode, unpack(arguments))
  end

  return value
end

--- Called every frame; runs the timers of the framework.
function openAura:Think()
  self:CallTimerThink(CurTime())
end

--- Saves the characters of every player with a loaded character, and the in-game time and date
-- unless they follow the clock of the server.
function openAura:SaveData()
  for _, target in ipairs(player.GetAll()) do
    if target:HasInitialized() then
      target:SaveCharacter()
    end
  end

  if !self.config:Get('use_local_machine_time'):Get() then
    self:SaveSchemaData('time', self.time:GetSaveData())
  end

  if !self.config:Get('use_local_machine_date'):Get() then
    self:SaveSchemaData('date', self.date:GetSaveData())
  end
end

--- Called when a player tries to use a character; a banned character cannot be used.
-- @param _actor [Player]
-- @param character [Map]
-- @return [String the reason the character cannot be used]
function openAura:PlayerCanUseCharacter(_actor, character)
  if character.data['banned'] then
    return character.name..' is banned and cannot be used!'
  end
end

--- Called when a player tries to create, use or delete a character; denied while the player has
-- not completed the quiz.
-- @param actor [Player]
-- @param _action [String]
-- @param _character [Map]
-- @return [Boolean whether the player may, String the reason when not]
function openAura:PlayerCanInteractCharacter(actor, _action, _character)
  if self.quiz:GetEnabled() and !self.quiz:GetCompleted(actor) then
    return false, 'You have not completed the quiz!'
  end

  return true
end

--- Called once every entity of the map exists. Records the start position and angles of every map
-- entity, freezes chairs, registers the global shared variables and turns on the tick checks.
function openAura:InitPostEntity()
  for _, entity in ipairs(ents.GetAll()) do
    if IsValid(entity) and entity:GetModel() then
      self.entity:SetMapEntity(entity, true)
      self.entity:SetStartAngles(entity, entity:GetAngles())
      self.entity:SetStartPosition(entity, entity:GetPos())

      if self.entity:SetChairAnimations(entity) then
        entity:SetCollisionGroup(COLLISION_GROUP_WEAPON)

        local physics_object = entity:GetPhysicsObject()

        if IsValid(physics_object) then
          physics_object:EnableMotion(false)
        end
      end
    end
  end

  self.entity:RegisterSharedVars(GetWorldEntity(), self.GlobalSharedVars)
  self:SetSharedVar('noMySQL', self.NoMySQL)
  self.plugin:Call('OpenAuraInitPostEntity')

  openAuth.EnableTick()
end

--- Called when a player spawns for the first time. Prepares the tables of the player, kills it until
-- a character is chosen and announces the connection in the chat.
-- @param target [Player]
function openAura:PlayerInitialSpawn(target)
  target.hasSpawned = true
  target.characters = {}
  target.sharedVars = {}

  if IsValid(target) then
    target:KillSilent()
  end

  if target:IsBot() then
    self.config:Send(target)
  end

  if !target:IsKicked() then
    self.chatBox:Add(nil, nil, 'connect', target:SteamName()..' has connected to the server.')
  end
end

--- Called every frame a player is dead. A player respawns at once unless it has no character, a
-- banned one, the character menu open, or a spawn action running.
-- @param target [Player]
-- @return [Boolean true to keep the player dead]
function openAura:PlayerDeathThink(target)
  if !target:HasInitialized() or target:GetCharacterData('banned') then
    return true
  end

  if target:IsCharacterMenuReset() then
    return true
  end

  if self.player:GetAction(target) == 'spawn' then
    return true
  end

  target:Spawn()
end

--- Decodes the data column of a player, an escaped JSON string.
-- @param _target [Player]
-- @param data [String]
-- @return [Map the data, empty when it cannot be decoded]
function openAura.player:ConvertDataString(_target, data)
  local success, value = pcall(Json.Decode, self:Unescape(data))

  if success then
    return value
  end

  return {}
end
