function openAura:DistributeGeneratorCash()
	local generatorEntities = {};
	
	for k, v in pairs(self.generator.stored) do
		table.Add( generatorEntities, ents.FindByClass(k) );
	end;
	
	for k, v in pairs(generatorEntities) do
		local generator = self.generator:Get( v:GetClass() );
		local player = v:GetPlayer();
		
		if ( IsValid(player) ) then
			if (v:GetPower() != 0) then
				local info = {
					generator = generator,
					entity = v,
					cash = generator.cash,
					name = "Generator"
				};
				
				v:SetDTInt( "power", math.max(v:GetPower() - 1, 0) );
				
				self.plugin:Call("PlayerAdjustEarnGeneratorInfo", player, info);
				
				if ( self.plugin:Call("PlayerCanEarnGeneratorCash", player, info, info.cash) ) then
					if (v.OnEarned) then
						local result = v:OnEarned(player, info.cash);
						
						if (type(result) == "number") then
							info.cash = result;
						end;
						
						if (result != false) then
							if (result != true) then
								self.player:GiveCash(k, info.cash, info.name);
							end;
							
							self.plugin:Call("PlayerEarnGeneratorCash", player, info, info.cash);
						end;
					else
						self.player:GiveCash(k, info.cash, info.name);
						
						self.plugin:Call("PlayerEarnGeneratorCash", player, info, info.cash);
					end;
				end;
			end;
		end;
	end;
end;