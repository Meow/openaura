openAura:HookDataStream("RecogniseOption", function(player, data)
	if ( openAura.config:Get("recognise_system"):Get() ) then
		if (type(data) == "string") then
			local talkRadius = openAura.config:Get("talk_radius"):Get();
			local playSound = false;
			local position = player:GetPos();
			
			for k, v in ipairs( _player.GetAll() ) do
				if (v:HasInitialized() and player != v) then
					if ( !openAura.player:IsNoClipping(v) ) then
						local distance = v:GetPos():Distance(position);
						local recognise = false;
						
						if (data == "whisper") then
							if ( distance <= math.min(talkRadius / 3, 80) ) then
								recognise = true;
							end;
						elseif (data == "yell") then
							if (distance <= talkRadius * 2) then
								recognise = true;
							end;
						elseif (data == "talk") then
							if (distance <= talkRadius) then
								recognise = true;
							end;
						end;
						
						if (recognise) then
							openAura.player:SetRecognises(v, player, RECOGNISE_SAVE);
							
							if (!playSound) then
								playSound = true;
							end;
						end;
					end;
				end;
			end;
			
			if (playSound) then
				openAura.player:PlaySound(player, "buttons/button17.wav");
			end;
		end;
	end;
end);

openAura:HookDataStream("Door", function(player, data)
	if ( IsValid( data[1] ) and player:GetEyeTraceNoCursor().Entity == data[1] ) then
		if (data[1]:GetPos():Distance( player:GetPos() ) <= 192) then
			if (data[2] == "Purchase") then
				if ( !openAura.entity:GetOwner( data[1] ) ) then
					if ( hook.Call( "PlayerCanOwnDoor", openAura, player, data[1] ) ) then
						local doors = openAura.player:GetDoorCount(player);
						
						if ( doors == openAura.config:Get("max_doors"):Get() ) then
							openAura.player:Notify(player, "You cannot purchase another door!");
						else
							local doorCost = openAura.config:Get("door_cost"):Get();
							
							if ( doorCost == 0 or openAura.player:CanAfford(player, doorCost) ) then
								local doorName = openAura.entity:GetDoorName( data[1] );
								
								if (doorName == "false" or doorName == "hidden" or doorName == "") then
									doorName = "Door";
								end;
								
								if (doorCost > 0) then
									openAura.player:GiveCash(player, -doorCost, doorName);
								end;
								
								openAura.player:GiveDoor( player, data[1] );
							else
								local amount = doorCost - openAura.player:GetCash(player);
								openAura.player:Notify(player, "You need another "..FORMAT_CASH(amount, nil, true).."!");
							end;
						end;
					end;
				end;
			elseif (data[2] == "Access") then
				if ( openAura.player:HasDoorAccess(player, data[1], DOOR_ACCESS_COMPLETE) ) then
					if ( IsValid( data[3] ) and data[3] != player and data[3] != openAura.entity:GetOwner( data[1] ) ) then
						if (data[4] == DOOR_ACCESS_COMPLETE) then
							if ( openAura.player:HasDoorAccess(data[3], data[1], DOOR_ACCESS_COMPLETE) ) then
								openAura.player:GiveDoorAccess(data[3], data[1], DOOR_ACCESS_BASIC);
							else
								openAura.player:GiveDoorAccess(data[3], data[1], DOOR_ACCESS_COMPLETE);
							end;
						elseif (data[4] == DOOR_ACCESS_BASIC) then
							if ( openAura.player:HasDoorAccess(data[3], data[1], DOOR_ACCESS_BASIC) ) then
								openAura.player:TakeDoorAccess( data[3], data[1] );
							else
								openAura.player:GiveDoorAccess(data[3], data[1], DOOR_ACCESS_BASIC);
							end;
						end;
						
						if ( openAura.player:HasDoorAccess(data[3], data[1], DOOR_ACCESS_COMPLETE) ) then
							openAura:StartDataStream( player, "DoorAccess", {data[3], DOOR_ACCESS_COMPLETE} );
						elseif ( openAura.player:HasDoorAccess(data[3], data[1], DOOR_ACCESS_BASIC) ) then
							openAura:StartDataStream( player, "DoorAccess", {data[3], DOOR_ACCESS_BASIC} );
						else
							openAura:StartDataStream( player, "DoorAccess", { data[3] } );
						end;
					end;
				end;
			elseif (data[2] == "Unshare") then
				if ( openAura.entity:IsDoorParent( data[1] ) ) then
					if (data[3] == "Text") then
						openAura:StartDataStream(player, "SetSharedText", false);
						
						data[1].sharedText = nil;
					else
						openAura:StartDataStream(player, "SetSharedAccess", false);
						
						data[1].sharedAccess = nil;
					end;
				end;
			elseif (data[2] == "Share") then
				if ( openAura.entity:IsDoorParent( data[1] ) ) then
					if (data[3] == "Text") then
						openAura:StartDataStream(player, "SetSharedText", true);
						
						data[1].sharedText = true;
					else
						openAura:StartDataStream(player, "SetSharedAccess", true);
						
						data[1].sharedAccess = true;
					end;
				end;
			elseif (data[2] == "Text" and data[3] != "") then
				if ( openAura.player:HasDoorAccess(player, data[1], DOOR_ACCESS_COMPLETE) ) then
					if ( !string.find(string.gsub(string.lower( data[3] ), "%s", ""), "thisdoorcanbepurchased")
					and string.find(data[3], "%w") ) then
						openAura.entity:SetDoorText( data[1], string.sub(data[3], 1, 32) );
					end;
				end;
			elseif (data[2] == "Sell") then
				if (openAura.entity:GetOwner( data[1] ) == player) then
					if ( !openAura.entity:IsDoorUnsellable( data[1] ) ) then
						openAura.player:TakeDoor( player, data[1] );
					end;
				end;
			end;
		end;
	end;
end);

openAura:HookDataStream("DataStreamInfoSent", function(player, data)
	if (!player.dataStreamInfoSent) then
		openAura.plugin:Call("PlayerDataStreamInfoSent", player);
		
		timer.Simple(FrameTime() * 32, function()
			if ( IsValid(player) ) then
				umsg.Start("aura_DataStreamed", player);
				umsg.End();
			end;
		end);
		
		player.dataStreamInfoSent = true;
	end;
end);

openAura:HookDataStream("LocalPlayerCreated", function(player, data)
	if ( IsValid(player) and !player:HasConfigInitialized() ) then
		openAura:CreateTimer("send_cfg_"..player:UniqueID(), FrameTime() * 64, 1, function()
			if ( IsValid(player) ) then
				openAura.config:Send(player);
			end;
		end);
	end;
end);

openAura:HookDataStream("UnequipItem", function(player, data)
	local arguments = nil;
	local uniqueID = data;
	
	if (type(data) == "table") then
		arguments = data[2];
		uniqueID = data[1];
	end;
	
	if (type(uniqueID) == "string") then
		if ( player:Alive() and !player:IsRagdolled() ) then
			local itemTable = openAura.item:Get(uniqueID);
			
			if (itemTable and itemTable.OnPlayerUnequipped and itemTable.HasPlayerEquipped) then
				if ( itemTable:HasPlayerEquipped(player, arguments) ) then
					itemTable:OnPlayerUnequipped(player, arguments);
					
					player:RebuildInventory();
				end;
			end;
		end;
	end;
end);

openAura:HookDataStream("GetTargetRecognises", function(player, data)
	if ( ValidEntity(data) and data:IsPlayer() ) then
		player:SetSharedVar( "targetRecognises", openAura.player:DoesRecognise(data, player) );
	end;
end);

openAura:HookDataStream("EntityMenuOption", function(player, data)
	local entity = data[1];
	local option = data[2];
	local shootPos = player:GetShootPos();
	local arguments = data[3];
	
	if (IsValid(entity) and type(option) == "string") then
		if (entity:NearestPoint(shootPos):Distance(shootPos) <= 80) then
			if ( openAura.plugin:Call("PlayerUse", player, entity) ) then
				openAura.plugin:Call("EntityHandleMenuOption", player, entity, option, arguments);
			end;
		end;
	end;
end);

openAura:HookDataStream("CreateCharacter", function(player, data)
	if (!player.creatingCharacter) then
		local minimumPhysDesc = openAura.config:Get("minimum_physdesc"):Get();
		local attributesTable = openAura.attribute:GetAll();
		local factionTable = openAura.faction:Get(data.faction);
		local attributes;
		local info = {};
		
		if (table.Count(attributesTable) > 0) then
			for k, v in pairs(attributesTable) do
				if (v.characterScreen) then
					attributes = true;
					
					break;
				end;
			end;
		end;
		
		if (factionTable) then
			info.attributes = {};
			info.faction = factionTable.name;
			info.gender = data.gender;
			info.model = data.model;
			info.data = {};
			
			if (attributes and type(data.attributes) == "table") then
				local maximumPoints = openAura.config:Get("default_attribute_points"):Get();
				local pointsSpent = 0;
				
				if (factionTable.attributePointsScale) then
					maximumPoints = math.Round(maximumPoints * factionTable.attributePointsScale);
				end;
				
				if (factionTable.maximumAttributePoints) then
					maximumPoints = factionTable.maximumAttributePoints;
				end;
				
				for k, v in pairs(data.attributes) do
					local attributeTable = openAura.attribute:Get(k);
					
					if (attributeTable and attributeTable.characterScreen) then
						local uniqueID = attributeTable.uniqueID;
						local amount = math.Clamp(v, 0, attributeTable.maximum);
						
						info.attributes[uniqueID] = {
							amount = amount,
							progress = 0
						};
						
						pointsSpent = pointsSpent + amount;
					end;
				end;
				
				if (pointsSpent > maximumPoints) then
					return openAura.player:CreationError(player, "You have chosen more "..openAura.option:GetKey("name_attribute", true).." points than you can afford to spend!");
				end;
			elseif (attributes) then
				return openAura.player:CreationError(player, "You did not choose any "..openAura.option:GetKey("name_attributes", true).." or the ones that you did are not valid!");
			end;
			
			if (!factionTable.GetName) then
				if (!factionTable.useFullName) then
					if (data.forename and data.surname) then
						data.forename = string.gsub(data.forename, "^.", string.upper);
						data.surname = string.gsub(data.surname, "^.", string.upper);
						
						if ( string.find(data.forename, "[%p%s%d]") or string.find(data.surname, "[%p%s%d]") ) then
							return openAura.player:CreationError(player, "Your forename and surname must not contain punctuation, spaces or digits!");
						end;
						
						if ( !string.find(data.forename, "[aeiou]") or !string.find(data.surname, "[aeiou]") ) then
							return openAura.player:CreationError(player, "Your forename and surname must both contain at least one vowel!");
						end;
						
						if ( string.len(data.forename) < 2 or string.len(data.surname) < 2) then
							return openAura.player:CreationError(player, "Your forename and surname must both be at least 2 characters long!");
						end;
						
						if ( string.len(data.forename) > 16 or string.len(data.surname) > 16) then
							return openAura.player:CreationError(player, "Your forename and surname must not be greater than 16 characters long!");
						end;
					else
						return openAura.player:CreationError(player, "You did not choose a name, or the name that you chose is not valid!");
					end;
				elseif (!data.fullName or data.fullName == "") then
					return openAura.player:CreationError(player, "You did not choose a name, or the name that you chose is not valid!");
				end;
			end;
			
			if (openAura.command:Get("CharPhysDesc") != nil) then
				if (type(data.physDesc) != "string") then
					return openAura.player:CreationError(player, "You did not enter a physical description!");
				elseif (string.len(data.physDesc) < minimumPhysDesc) then
					return openAura.player:CreationError(player, "The physical description must be at least "..minimumPhysDesc.." characters long!");
				end;
				
				info.data["physdesc"] = openAura:ModifyPhysDesc(data.physDesc);
			end;
			
			if (!factionTable.GetModel and !info.model) then
				return openAura.player:CreationError(player, "You did not choose a model, or the model that you chose is not valid!");
			end;
			
			if ( !openAura.faction:IsGenderValid(info.faction, info.gender) ) then
				return openAura.player:CreationError(player, "You did not choose a gender, or the gender that you chose is not valid!");
			end;
			
			if ( factionTable.whitelist and !openAura.player:IsWhitelisted(player, info.faction) ) then
				return openAura.player:CreationError(player, "You are not on the "..info.faction.." whitelist!");
			elseif ( openAura.faction:IsModelValid(factionTable.name, info.gender, info.model) or (factionTable.GetModel and !info.model) ) then
				local charactersTable = openAura.config:Get("mysql_characters_table"):Get();
				local schemaFolder = openAura:GetSchemaFolder();
				local characterID = nil;
				local characters = player:GetCharacters();
				
				if ( openAura.faction:HasReachedMaximum(player, factionTable.name) ) then
					return openAura.player:CreationError(player, "You cannot create any more characters in this faction.");
				end;
				
				for i = 1, openAura.player:GetMaximumCharacters(player) do
					if ( !characters[i] ) then
						characterID = i; break;
					end;
				end;
				
				if (characterID) then
					if (factionTable.GetName) then
						info.name = factionTable:GetName(player, info, data);
					elseif (!factionTable.useFullName) then
						info.name = data.forename.." "..data.surname;
					else
						info.name = data.fullName;
					end;
					
					if (factionTable.GetModel) then
						info.model = factionTable:GetModel(player, info, data);
					else
						info.model = data.model;
					end;
					
					if (factionTable.OnCreation) then
						local fault = factionTable:OnCreation(player, info);
						
						if (fault == false or type(fault) == "string") then
							return openAura.player:CreationError(player, fault or "There was an error creating this character!");
						end;
					end;
					
					for k, v in pairs(characters) do
						if (v.name == info.name) then
							return openAura.player:CreationError(player, "You already have a character with the name '"..info.name.."'!");
						end;
					end;
					
					local fault = openAura.plugin:Call("PlayerAdjustCharacterCreationInfo", player, info, data);
					
					if (fault == false or type(fault) == "string") then
						return openAura.player:CreationError(player, fault or "There was an error creating this character!");
					end;
					
					tmysql.query("SELECT * FROM "..charactersTable.." WHERE _Schema = \""..schemaFolder.."\" AND _Name = \""..tmysql.escape(info.name).."\"", function(result)
						if ( IsValid(player) ) then
							if (result and type(result) == "table" and #result > 0) then
								openAura.player:CreationError(player, "A character with the name '"..info.name.."' already exists!");
								
								player.creatingCharacter = nil;
							else
								openAura.player:LoadCharacter( player, characterID, {
									attributes = info.attributes,
									faction = info.faction,
									gender = info.gender,
									model = info.model,
									name = info.name,
									data = info.data
								}, function()
									openAura:PrintLog(4, player:SteamName().." has created a "..info.faction.." character called '"..info.name.."'.");
									
									umsg.Start("aura_CharacterFinish", player)
										umsg.Bool(true);
									umsg.End();
									
									player.creatingCharacter = nil;
								end);
							end;
						end;
					end, 1);
					
					player.creatingCharacter = true;
				else
					return openAura.player:CreationError(player, "You cannot create any more characters!");
				end;
			else
				return openAura.player:CreationError(player, "You did not choose a model, or the model that you chose is not valid!");
			end;
		else
			return openAura.player:CreationError(player, "You did not choose a faction, or the faction that you chose is not valid!");
		end;
	end;
end);

openAura:HookDataStream("InteractCharacter", function(player, data)
	local characterID = data.characterID;
	local action = data.action;
	
	if (characterID and action) then
		local character = player:GetCharacters()[characterID];
		
		if (character) then
			local fault = openAura.plugin:Call("PlayerCanInteractCharacter", player, action, character);
			
			if (fault == false or type(fault) == "string") then
				return openAura.player:CreationError(fault or "You cannot interact with this character!");
			elseif (action == "delete") then
				local success, fault = openAura.player:DeleteCharacter(player, characterID);
				
				if (!success) then
					openAura.player:CreationError(player, fault);
				end;
			elseif (action == "use") then
				local success, fault = openAura.player:UseCharacter(player, characterID);
				
				if (!success) then
					openAura.player:CreationError(player, fault);
				end;
			else
				openAura.plugin:Call("PlayerSelectCustomCharacterOption", player, action, character);
			end;
		end;
	end;
end);

openAura:HookDataStream("QuizAnswer", function(player, data)
	if (!player.quizAnswers) then
		player.quizAnswers = {};
	end;
	
	local question = data[1];
	local answer = data[2];
	
	if ( openAura.quiz:GetQuestion(question) ) then
		player.quizAnswers[question] = answer;
	end;
end);

openAura:HookDataStream("QuizCompleted", function(player, data)
	if ( player.quizAnswers and !openAura.quiz:GetCompleted(player) ) then
		local questionsAmount = openAura.quiz:GetQuestionsAmount();
		local correctAnswers = 0;
		local quizQuestions = openAura.quiz:GetQuestions();
		
		for k, v in pairs(quizQuestions) do
			if ( player.quizAnswers[k] ) then
				if ( openAura.quiz:IsAnswerCorrect( k, player.quizAnswers[k] ) ) then
					correctAnswers = correctAnswers + 1;
				end;
			end;
		end;
		
		if ( correctAnswers < math.Round( questionsAmount * (openAura.quiz:GetPercentage() / 100) ) ) then
			openAura.quiz:CallKickCallback(player, correctAnswers);
		else
			openAura.quiz:SetCompleted(player, true);
		end;
	end;
end);

openAura:HookDataStream("GetQuizStatus", function(player, data)
	if ( !openAura.quiz:GetEnabled() or openAura.quiz:GetCompleted(player) ) then
		umsg.Start("aura_QuizCompleted", player);
			umsg.Bool(true);
		umsg.End();
	else
		umsg.Start("aura_QuizCompleted", player);
			umsg.Bool(false);
		umsg.End();
	end;
end);