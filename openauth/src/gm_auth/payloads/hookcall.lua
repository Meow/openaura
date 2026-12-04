hook.OpenAuraCall = hook.Call;
function hook.Call(name, gamemode, ...)
	local arguments = {...};
	local hookCall = hook.OpenAuraCall;
	if (!gamemode) then
		gamemode = openAura;
	end;
	if (name == 'EntityTakeDamage') then
		if ( openAura:DoEntityTakeDamageHook(gamemode, arguments) ) then
			return;
		end;
	end;
	if (name == 'PlayerDisconnected') then
		if ( !IsValid( arguments[1] ) ) then
			return;
		end;
	end;
	if (name == 'Lua_Preprocess') then
		if (arguments[1] == 'openAuth_loadDLC') then
			return arguments[3];
		end;
	end;
	if (name == 'PlayerSay') then
		arguments[2] = string.Replace(arguments[2], '~', "\"");
	end;
	local value = openAura.plugin:CallCachedHook( name, nil, unpack(arguments) );
	if (value == nil) then
		return hookCall( name, gamemode, unpack(arguments) );
	else
		return value;
	end;
end;
function openAura:Think()
	self:CallTimerThink( CurTime() );
end;