--- The `openaura_four` module: the `relative` library `openAura:SetupFullDirectory` builds the paths
-- of `fileio` with. `fileio` takes paths relative to the `garrysmod` folder, so the prefix is empty.
-- @module [relative]
-- @realm [server]

relative = {}

--- Returns the prefix of the paths of `fileio`.
-- @return [String]
function relative.Get()
  return ''
end
