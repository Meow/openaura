--- The `openaura_compat` module: the parts of the Garry's Mod 12 API that OpenAura calls and Garry's
-- Mod 13 removed or changed, put back on top of their replacements. It runs on both realms before
-- the framework loads, and only adds the old forms: calls in the Garry's Mod 13 form behave as they
-- do without it.
-- @module [openaura_compat]
-- @realm [shared]

if OPENAURA_COMPAT then return end

OPENAURA_COMPAT = true

local file_find = file.Find
local file_exists = file.Exists
local file_is_dir = file.IsDir
local file_read = file.Read
local file_write = file.Write

local function translate_path(path, base)
  if isstring(base) then
    return path, base
  end

  if base == true then
    return path, 'GAME'
  end

  if string.sub(path, 1, 3) == '../' then
    path = string.sub(path, 4)

    if string.sub(path, 1, 9) == 'lua_temp/' then
      return string.sub(path, 10), 'LUA'
    end

    return path, 'GAME'
  end

  return path, 'DATA'
end

local function find_all(path, search_path)
  local files, folders = file_find(path, search_path)
  local found = {}

  for _, name in ipairs(files or {}) do
    found[#found + 1] = name
  end

  for _, name in ipairs(folders or {}) do
    found[#found + 1] = name
  end

  return found
end

function file.Find(path, base, ...)
  if isstring(base) then
    return file_find(path, base, ...)
  end

  return find_all(translate_path(path, base))
end

function file.FindInLua(path)
  return find_all(path, 'LUA')
end

function file.Exists(path, base)
  return file_exists(translate_path(path, base))
end

function file.IsDir(path, base)
  return file_is_dir(translate_path(path, base))
end

function file.Read(path, base)
  return file_read(translate_path(path, base))
end

function file.Write(path, contents, ...)
  local folder = string.GetPathFromFilename(path)

  if folder != '' and !file_is_dir(folder, 'DATA') then
    file.CreateDir(folder)
  end

  return file_write(path, contents, ...)
end

local entity_meta = FindMetaTable('Entity')
local set_color = entity_meta.SetColor

function entity_meta:SetColor(r, g, b, a)
  if !isnumber(r) then
    return set_color(self, r)
  end

  a = a or 255

  if a < 255 and self:GetRenderMode() == RENDERMODE_NORMAL then
    self:SetRenderMode(RENDERMODE_TRANSALPHA)
  end

  return set_color(self, Color(r, g or 255, b or 255, a))
end

for _, kind in ipairs({ 'Int', 'Float', 'Bool', 'String', 'Entity', 'Vector', 'Angle' }) do
  for _, prefix in ipairs({ 'GetDT', 'SetDT' }) do
    local original = entity_meta[prefix..kind]

    if original then
      entity_meta[prefix..kind] = function(self, key, ...)
        if !isnumber(key) then
          key = tonumber(key) or 0
        end

        return original(self, key, ...)
      end
    end
  end
end

if CLIENT then
  local set_model_scale = entity_meta.SetModelScale

  function entity_meta:SetModelScale(scale, ...)
    if !isvector(scale) then
      return set_model_scale(self, scale, ...)
    end

    if scale == Vector(0, 0, 0) then
      self:DisableMatrix('RenderMultiply')

      return
    end

    local matrix = Matrix()

    matrix:Scale(scale)
    self:EnableMatrix('RenderMultiply', matrix)
  end
end

if !entity_meta.SetNetworkedVar then
  local networked_setters = {
    string = 'SetNWString',
    number = 'SetNWFloat',
    boolean = 'SetNWBool',
    Vector = 'SetNWVector',
    Angle = 'SetNWAngle'
  }

  function entity_meta:SetNetworkedVar(key, value)
    local setter = networked_setters[type(value)]

    if setter then
      return self[setter](self, key, value)
    elseif isentity(value) then
      return self:SetNWEntity(key, value)
    end
  end

  function entity_meta:GetNetworkedVar(key, fallback)
    return self:GetNWVarTable()[key] or fallback
  end
end

ValidEntity = ValidEntity or IsValid
SinglePlayer = SinglePlayer or game.SinglePlayer
MaxPlayers = MaxPlayers or game.MaxPlayers
_R = _R or debug.getregistry()

timer.IsTimer = timer.IsTimer or timer.Exists
isDedicatedServer = isDedicatedServer or game.IsDedicated
WorldSound = WorldSound or sound.Play
math.Deg2Rad = math.Deg2Rad or math.rad
math.Rad2Deg = math.Rad2Deg or math.deg

local physobj_meta = FindMetaTable('PhysObj')
physobj_meta.SetAngle = physobj_meta.SetAngle or physobj_meta.SetAngles
physobj_meta.GetAngle = physobj_meta.GetAngle or physobj_meta.GetAngles

local effect_data_meta = FindMetaTable('CEffectData')
effect_data_meta.SetAngle = effect_data_meta.SetAngle or effect_data_meta.SetAngles
effect_data_meta.GetAngle = effect_data_meta.GetAngle or effect_data_meta.GetAngles

local player_meta = FindMetaTable('Player')
player_meta.SnapEyeAngles = player_meta.SnapEyeAngles or player_meta.SetEyeAngles

local function ignore()
end

if SERVER then
  local weapon_meta = FindMetaTable('Weapon')

  for _, name in ipairs({ 'SetNPCMinBurst', 'SetNPCMaxBurst', 'SetNPCFireRate' }) do
    weapon_meta[name] = weapon_meta[name] or ignore
  end

  local npc_meta = FindMetaTable('NPC')
  npc_meta.SetMaxYawSpeed = npc_meta.SetMaxYawSpeed or ignore
end

function hook.Run(name, ...)
  return hook.Call(name, gmod and gmod.GetGamemode() or nil, ...)
end

if CLIENT then
  SetMaterialOverride = SetMaterialOverride or function(material)
    render.MaterialOverride(material or nil)
  end

  local material_meta = FindMetaTable('IMaterial')

  for _, kind in ipairs({ 'Float', 'Int', 'Vector', 'String', 'Texture' }) do
    material_meta['SetMaterial'..kind] = material_meta['SetMaterial'..kind] or material_meta['Set'..kind]
  end

  local menu_table = vgui.GetControlTable('DMenu')
  local add_option = menu_table.AddOption

  function menu_table:AddOption(...)
    local option = add_option(self, ...)

    self.Panels = self.Panels or {}
    self.Panels[#self.Panels + 1] = option

    return option
  end

  local spawn_icon_table = vgui.GetControlTable('SpawnIcon')
  local spawn_icon_init = spawn_icon_table.Init

  function spawn_icon_table:Init(...)
    spawn_icon_init(self, ...)

    self.Icon = self.Icon or self
  end

  local create_font = surface.CreateFont

  function surface.CreateFont(font, size, weight, antialias, additive, name, shadow, outline, blur_size)
    if !isnumber(size) then
      return create_font(font, size)
    end

    return create_font(name, {
      font = font,
      size = size,
      weight = weight,
      antialias = antialias,
      additive = additive,
      shadow = shadow,
      outline = outline,
      blursize = blur_size
    })
  end

  surface.CreateFont('TabLarge', { font = 'Tahoma', size = 13, weight = 700 })
end
