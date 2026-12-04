-- Called when a player has been authenticated.
function openAura:PlayerAuthed(player, steamID)
	local banTable = self.BanList[ player:IPAddress() ] or self.BanList[steamID];
	
	if (banTable) then
		local unixTime = os.time();
		local timeLeft = banTable.unbanTime - unixTime;
		local hoursLeft = math.Round( math.max(timeLeft / 3600, 0) );
		local minutesLeft = math.Round( math.max(timeLeft / 60, 0) );
		
		if (banTable.unbanTime > 0 and unixTime < banTable.unbanTime) then
			local bannedMessage = self.config:Get("banned_message"):Get();
			
			if (hoursLeft >= 1) then
				hoursLeft = tostring(hoursLeft);
				
				bannedMessage = string.gsub(bannedMessage, "!t", hoursLeft);
				bannedMessage = string.gsub(bannedMessage, "!f", "hour(s)");
			elseif (minutesLeft >= 1) then
				minutesLeft = tostring(minutesLeft);
				
				bannedMessage = string.gsub(bannedMessage, "!t", minutesLeft);
				bannedMessage = string.gsub(bannedMessage, "!f", "minutes(s)");
			else
				timeLeft = tostring(timeLeft);
				
				bannedMessage = string.gsub(bannedMessage, "!t", timeLeft);
				bannedMessage = string.gsub(bannedMessage, "!f", "second(s)");
			end;
			
			player:Kick(bannedMessage);
		elseif (banTable.unbanTime == 0) then
			player:Kick(banTable.reason);
		else
			self:RemoveBan(ipAddress);
			self:RemoveBan(steamID);
		end;
	end;
end;