function openAura:SetupPlayerVisibility(player)
	local ragdollEntity = player:GetRagdollEntity();
	local curTime = CurTime();
	if (ragdollEntity) then
		AddOriginToPVS( ragdollEntity:GetPos() );
	end;
	if ( player:HasInitialized() ) then
		if (!player.nextThink) then
			player.nextThink = curTime + 0.5;
		end;
		if (!player.nextSetSharedVars) then
			player.nextSetSharedVars = curTime + 3;
		end;
		if (curTime >= player.nextThink) then
			self.player:CallThinkHook(player, (curTime >= player.nextSetSharedVars), {}, curTime);
		end;
	end;
end;