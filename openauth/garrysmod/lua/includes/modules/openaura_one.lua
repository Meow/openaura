--- The `openaura_one` module: the `fileio` library the framework saves its data with, on top of the
-- gmsv_file binary module (`require('file')`, the `File` global). Paths are relative to the
-- `garrysmod` folder, as `openAura:SetupFullDirectory` builds them.
-- ```
-- fileio.Write('settings/openaura/example.aura', glon.encode(data))
-- local contents = fileio.Read('settings/openaura/example.aura')
-- ```
-- @module [fileio]
-- @realm [server]

if !pcall(require, 'file') then
  error('[fileio] The gmsv_file module is missing from garrysmod/lua/bin.')
end

fileio = {}

--- Writes a string to a file, replacing its contents and creating the folders it is in.
-- @param path [String relative to the garrysmod folder]
-- @param contents [String]
-- @return [Boolean whether the file was written]
function fileio.Write(path, contents)
  return File.write(path, contents)
end

--- Reads a file. The contents end in a line break the file itself may not have.
-- @param path [String relative to the garrysmod folder]
-- @return [String/Boolean the contents, false when the file cannot be read]
function fileio.Read(path)
  local contents = File.read(path)

  if !contents then
    return false
  end

  return contents..'\n'
end

--- Deletes a file.
-- @param path [String relative to the garrysmod folder]
-- @return [Boolean whether the file was deleted]
function fileio.Delete(path)
  return File.delete(path)
end

--- Creates a folder and the folders it is in.
-- @param path [String relative to the garrysmod folder]
-- @return [Boolean whether the folder was created, false when it exists]
function fileio.MakeDirectory(path)
  return File.mkdir(path)
end
