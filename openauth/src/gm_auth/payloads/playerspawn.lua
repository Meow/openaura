function openAura:PlayerSpawn(player)
	if ( player:HasInitialized() ) then
		player:ShouldDropWeapon(false);
		
		if (!player.lightSpawn) then
			self.player:SetWeaponRaised(player, false);
			self.player:SetRagdollState(player, RAGDOLL_RESET);
			self.player:SetAction(player, false);
			self.player:SetDrunk(player, false);
			
			self.attributes:ClearBoosts(player);
			self.limb:ResetDamage(player);
			
			self:PlayerSetModel(player);
			self:PlayerLoadout(player);
			
			if ( player:FlashlightIsOn() ) then
				player:Flashlight(false);
			end;
			
			player:SetForcedAnimation(false);
			player:SetCollisionGroup(COLLISION_GROUP_PLAYER);
			player:SetMaxHealth(100);
			player:SetMaxArmor(100);
			player:SetMaterial("");
			player:SetMoveType(MOVETYPE_WALK);
			player:Extinguish();
			player:UnSpectate();
			player:GodDisable();
			player:RunCommand("-duck");
			player:SetColor(255, 255, 255, 255);
			
			player:SetCrouchedWalkSpeed( self.config:Get("crouched_speed"):Get() );
			player:SetWalkSpeed( self.config:Get("walk_speed"):Get() );
			player:SetJumpPower( self.config:Get("jump_power"):Get() );
			player:SetRunSpeed( self.config:Get("run_speed"):Get() );
			
			if (player.firstSpawn) then
				local ammo = player:QueryCharacter("ammo");
				
				for k, v in pairs(ammo) do
					if ( !string.find(k, "p_") and !string.find(k, "s_") ) then
						player:GiveAmmo(v, k); ammo[k] = nil;
					end;
				end;
			else
				player:UnLock();
			end;
		end;
		
		if (player.lightSpawn and player.lightSpawnCallback) then
			player.lightSpawnCallback(player, true);
			player.lightSpawnCallback = nil;
		end;
		
		self.plugin:Call("PostPlayerSpawn", player, player.lightSpawn, player.changeClass, player.firstSpawn);
		self.player:SetRecognises(player, player, RECOGNISE_TOTAL);
		
		player.changeClass = false;
		player.lightSpawn = false;
	else
		player:KillSilent();
	end;
end;