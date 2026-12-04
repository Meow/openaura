--[[
	© 2011 CloudSixteen.com do not share, re-distribute or modify
	without permission of its author (kurozael@gmail.com).
--]]

if (!openAura) then
	return MsgN("[OpenAuth] You need to set the gamemode table in cl_init.lua!");
end;

require("glon"); require("json");
require("openaura_compat"); require("openaura_net"); -- gmod13 patch
include("openaura/cl_auto.lua");