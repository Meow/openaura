local function SetGameDescription()
	function openAura:GetGameDescription()
		return "[OA] "..self.schema:GetName();
	end;
end;

openAura:CreateTimer("description_enforce", 1, 0, function()
	SetGameDescription();
end);

-- DRM kill switches: end the server process, or hang it in an endless loop, when the licence check fails. Commented out.
-- openAura:CreateTimer("game_description", 60, 0, function()
-- 	if ( !openAura:IsAuthed() ) then
-- 		pcall(ExitSystem);
-- 	end;
-- end);
-- 
-- openAura:CreateTimer("system_enforce", 60, 0, function()
-- 	if (!openAura.SystemEnforced) then
-- 		openAura:CreateTimer("enforce_loop", 1, 0, function()
-- 			while (true) do end;
-- 		end);
-- 	end;
-- end);
