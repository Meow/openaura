--[[
	© 2011 CloudSixteen.com do not share, re-distribute or modify
	without permission of its author (kurozael@gmail.com).
--]]

local PANEL = {}

Derma_Hook(PANEL, "Paint", "Paint", "VoiceNotify");
Derma_Hook(PANEL, "PerformLayout", "Layout", "VoiceNotify");
Derma_Hook(PANEL, "ApplySchemeSettings", "Scheme", "VoiceNotify");
	
-- Called when the panel is initialized.
function PANEL:Init()
	self.LabelName = vgui.Create("DLabel", self);
	self:Dock(BOTTOM); -- gmod13 patch
	self:DockMargin(0, 2, 50, 2);
end;

-- A function to set up the panel.
function PANEL:Setup(player)
	self.ply = player; -- gmod13 patch
	self.plyIndex = player:EntIndex();
	
	if ( !openAura.player:DoesRecognise(player, RECOGNISE_TOTAL) ) then
		local unrecognisedName, usedPhysDesc = openAura.player:GetUnrecognisedName(player);
		
		if (usedPhysDesc and string.len(unrecognisedName) > 24) then
			unrecognisedName = string.sub(unrecognisedName, 1, 21).."...";
		end;
		
		self.Recognises = false;
		self.LabelName:SetText("["..unrecognisedName.."]");
		self.Avatar = vgui.Create("DImage", self);
	else
		self.Recognises = true;
		self.LabelName:SetText( player:Name() );
		self.Avatar = vgui.Create("AvatarImage", self);
	end;
	
	self.Color = _team.GetColor( player:Team() );
	
	if (self.Recognises) then
		self.Avatar:SetPlayer(player);
	else
		self.Avatar:SetImage("openaura/unknown");
	end;
	
	self:InvalidateLayout();
end;

function PANEL:Think() -- gmod13 patch
	if (self.fadeAnim) then
		self.fadeAnim:Run();
	end;
end;

function PANEL:FadeOut(animation, delta, data) -- gmod13 patch
	self:Remove();
end;

derma.DefineControl("VoiceNotify", "", PANEL, "DPanel");