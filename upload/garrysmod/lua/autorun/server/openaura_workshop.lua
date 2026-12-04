--- Sends OpenAura's content to players as its Steam Workshop addon, and turns the framework's,
-- schemas' and addons' own `resource.AddFile` calls into no-ops, since the addon holds everything
-- they would send. It sorts before the addons' autorun files, so their calls are covered too.
-- @realm [server]

local workshop_id = '3850546872'

resource.AddWorkshop(workshop_id)

local function skip_download()
end

resource.AddFile = skip_download
resource.AddSingleFile = skip_download
