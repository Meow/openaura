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

local player_meta = FindMetaTable('Player')
local anim_restart_gesture = player_meta.AnimRestartGesture

function player_meta:AnimRestartGesture(slot, activity, ...)
  if activity == nil then
    return
  end

  return anim_restart_gesture(self, slot, activity, ...)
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

  local function add_bone_callback(entity)
    entity:AddCallback('BuildBonePositions', function(this, bone_count)
      local build_bone_positions = this.BuildBonePositions

      if isfunction(build_bone_positions) then
        build_bone_positions(this, bone_count, this:GetPhysicsObjectCount())
      end
    end)
  end

  hook.Add('OnEntityCreated', 'openaura_compat_bones', function(entity)
    if isfunction(entity.BuildBonePositions) then
      add_bone_callback(entity)
    end
  end)

  local clientside_model = ClientsideModel

  function ClientsideModel(...)
    local entity = clientside_model(...)

    if IsValid(entity) then
      add_bone_callback(entity)
    end

    return entity
  end

  local view_model_frame, view_model_origin, view_model_angles

  hook.Add('PostGamemodeLoaded', 'openaura_compat_view_model', function()
    local calc_view = GAMEMODE.CalcView

    if !calc_view then return end

    function GAMEMODE:CalcView(...)
      local view = calc_view(self, ...)

      if istable(view) then
        view_model_frame = FrameNumber()
        view_model_origin = view.vm_origin
        view_model_angles = view.vm_angles
      end

      return view
    end
  end)

  hook.Add('CalcViewModelView', 'openaura_compat_view_model', function(_, _, _, _, origin, angles)
    if view_model_frame != FrameNumber() or (!view_model_origin and !view_model_angles) then
      return
    end

    return view_model_origin or origin, view_model_angles or angles
  end)

  local menu_table = vgui.GetControlTable('DMenu')
  local add_option = menu_table.AddOption

  function menu_table:AddOption(...)
    local option = add_option(self, ...)

    self.Panels = self.Panels or {}
    self.Panels[#self.Panels + 1] = option

    return option
  end

  local category_table = vgui.GetControlTable('DCollapsibleCategory')
  local category_layout = category_table.PerformLayout

  function category_table:PerformLayout(...)
    local old_tall = self:GetTall()
    local result = category_layout(self, ...)
    local parent = self:GetParent()
    local padding = self.Items and self:GetExpanded() and self:GetPadding()

    if isnumber(padding) then
      self:SetTall(self:GetTall() + padding)
    end

    if self:GetTall() != old_tall and IsValid(parent) then
      parent:InvalidateLayout()
    end

    return result
  end

  local size_to_contents_table = vgui.GetControlTable('DSizeToContents')
  local size_to_contents_layout = size_to_contents_table.PerformLayout

  function size_to_contents_table:PerformLayout(...)
    local old_tall = self:GetTall()
    local result = size_to_contents_layout(self, ...)
    local parent = self:GetParent()

    if self:GetTall() != old_tall and IsValid(parent) then
      parent:InvalidateLayout()
    end

    return result
  end

  local property_sheet_table = vgui.GetControlTable('DPropertySheet')
  local property_sheet_layout = property_sheet_table.PerformLayout
  local property_sheet_add_sheet = property_sheet_table.AddSheet
  local stretch_to_parent = FindMetaTable('Panel').StretchToParent

  function property_sheet_table:PerformLayout(...)
    local active_tab = self:GetActiveTab()
    local active_panel = IsValid(active_tab) and active_tab:GetPanel()

    if IsValid(active_panel) then
      active_panel:SetPos(self:GetPadding(), 20 + self:GetPadding())
    end

    return property_sheet_layout(self, ...)
  end

  function property_sheet_table:AddSheet(label, panel, ...)
    local sheet = property_sheet_add_sheet(self, label, panel, ...)

    if sheet then
      local property_sheet = self

      function panel:StretchToParent(...)
        local result = stretch_to_parent(self, ...)

        property_sheet:InvalidateLayout()

        return result
      end
    end

    return sheet
  end

  local form_table = vgui.GetControlTable('DForm')
  local form_add_item = form_table.AddItem

  function form_table:AddItem(left, right, ...)
    local result = form_add_item(self, left, right, ...)

    if IsValid(left) and IsValid(right) then
      local row = left:GetParent()
      local row_layout = row.PerformLayout

      function row:PerformLayout(...)
        local padding_left, _, padding_right = self:GetDockPadding()

        left:SetWide(math.floor((self:GetWide() - padding_left - padding_right) * 0.5))

        return row_layout(self, ...)
      end
    end

    return result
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

  local dead_images = {
    ['http://kurozael.com/openaura/icons/added.gif'] = 'asset://garrysmod/materials/icon16/add.png',
    ['http://kurozael.com/openaura/icons/fixed.gif'] = 'asset://garrysmod/materials/icon16/wrench.png',
    ['http://kurozael.com/openaura/icons/removed.gif'] = 'asset://garrysmod/materials/icon16/delete.png',
    ['http://kurozael.com/openaura/icons/tip.gif'] = 'asset://garrysmod/materials/icon16/lightbulb.png'
  }

  local panel_meta = FindMetaTable('Panel')
  local set_html = panel_meta.SetHTML

  function panel_meta:SetHTML(html, ...)
    if isstring(html) then
      for url, replacement in pairs(dead_images) do
        html = string.Replace(html, url, replacement)
      end
    end

    return set_html(self, html, ...)
  end

  local set_expensive_shadow = panel_meta.SetExpensiveShadow

  function panel_meta:SetExpensiveShadow(distance, ...)
    return set_expensive_shadow(self, distance or 0, ...)
  end

  local silkicon_renames = {
    check_on = 'tick',
    check_off = 'cross'
  }

  local material = Material

  function Material(name, ...)
    local icon = isstring(name) and string.match(name, '^gui/silkicons/([%w_]+)$')

    if icon then
      name = 'icon16/'..(silkicon_renames[icon] or icon)..'.png'
    end

    return material(name, ...)
  end

  local vgui_create = vgui.Create

  function vgui.Create(class_name, parent, ...)
    if parent != nil and !ispanel(parent) then
      parent = nil
    end

    return vgui_create(class_name, parent, ...)
  end
end
