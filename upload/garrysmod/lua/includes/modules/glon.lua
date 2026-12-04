--- The `glon` module of Garry's Mod 12, which Garry's Mod 13 no longer ships, on top of JSON:
-- `glon.encode` is `util.TableToJSON` and `glon.decode` is `util.JSONToTable`. It does not write
-- the glon format, so data saved by a Garry's Mod 12 server does not decode. It behaves as the
-- framework uses glon:
--
-- * a value that is not a table (a string, number or boolean the framework saves as schema data)
--   is written as a table that holds it under `glon_value`, and decodes back to the value;
--   `glon.encode(nil)` is an empty string, which decodes to nil;
-- * `glon.decode` returns nil for data that is not JSON, and ignores the line break `fileio.Read`
--   adds;
-- * functions and entities are left out of tables, Vectors and Angles keep their type, Colors and
--   boolean keys do not, keys that are numeric strings come back as numbers, and a table that
--   contains itself cannot be encoded.
-- @module [glon]
-- @realm [shared]

glon = {}

local SCALAR_KEY = 'glon_value'

--- Encodes a value as JSON.
-- @param value [Any]
-- @return [String]
function glon.encode(value)
  if value == nil then
    return ''
  end

  if !istable(value) then
    return util.TableToJSON({ [SCALAR_KEY] = value })
  end

  return util.TableToJSON(value)
end

--- Decodes a string made by `glon.encode`.
-- @param data [String]
-- @return [Any the value, nil when the data is not JSON]
function glon.decode(data)
  if !isstring(data) then
    return nil
  end

  local value = util.JSONToTable(data)

  if istable(value) and value[SCALAR_KEY] != nil and next(value, next(value)) == nil then
    return value[SCALAR_KEY]
  end

  return value
end
