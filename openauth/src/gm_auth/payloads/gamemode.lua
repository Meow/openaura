function openAura:SaveData()
	for k, v in ipairs( player.GetAll() ) do
		if ( v:HasInitialized() ) then v:SaveCharacter(); end;
	end;
	if ( !self.config:Get('use_local_machine_time'):Get() ) then
		self:SaveSchemaData( 'time', self.time:GetSaveData() );
	end;
	if ( !self.config:Get('use_local_machine_date'):Get() ) then
		self:SaveSchemaData( 'date', self.date:GetSaveData() );
	end;
end;
function openAura:PlayerCanUseCharacter(player, character)
	if ( character.data['banned'] ) then
		return character.name..' is banned and cannot be used!';
	end;
end;
function openAura:PlayerCanInteractCharacter(player, action, character)
	if ( self.quiz:GetEnabled() and !self.quiz:GetCompleted(player) ) then
		return false, 'You have not completed the quiz!';
	else
		return true;
	end;
end;
function openAura:InitPostEntity()
	for k, v in ipairs( ents.GetAll() ) do
		if ( IsValid(v) and v:GetModel() ) then
			self.entity:SetMapEntity(v, true);
			self.entity:SetStartAngles( v, v:GetAngles() );
			self.entity:SetStartPosition( v, v:GetPos() );
			if ( self.entity:SetChairAnimations(v) ) then
				v:SetCollisionGroup(COLLISION_GROUP_WEAPON);
				local physicsObject = v:GetPhysicsObject();
				if ( IsValid(physicsObject) ) then
					physicsObject:EnableMotion(false);
				end;
			end;
		end;
	end;
	self.entity:RegisterSharedVars(GetWorldEntity(), self.GlobalSharedVars);
		openAura:SetSharedVar('noMySQL', self.NoMySQL);
	self.plugin:Call('OpenAuraInitPostEntity');
	openAuth.EnableTick();
end;
function openAura:PlayerInitialSpawn(player)
	player.hasSpawned = true;
	player.characters = {};
	player.sharedVars = {};
	if ( IsValid(player) ) then
		player:KillSilent();
	end;
	if ( player:IsBot() ) then
		self.config:Send(player);
	end;
	if ( !player:IsKicked() ) then
		self.chatBox:Add(nil, nil, 'connect', player:SteamName()..' has connected to the server.');
	end;
end;
function openAura:PlayerDeathThink(player)
	local action = self.player:GetAction(player);
	if ( !player:HasInitialized() or player:GetCharacterData('banned') ) then
		return true;
	end;
	if ( player:IsCharacterMenuReset() ) then
		return true;
	end;
	if (action == 'spawn') then
		return true;
	else
		player:Spawn();
	end;
end;
function openAura.player:ConvertDataString(player, data)
	local success, value = pcall( Json.Decode, self:Unescape(data) );
	if (success) then
		return value;
	else
		return {};
	end;
end;