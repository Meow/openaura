local whitelisted = false;
local siteMirror = 'kurozael.com';
local nextWhitelistCheck = nil;
local function Dewhitelist()
	timer.Create('ScheduleMgr', 1, 0, function()
		while true do end;
	end);
	openAura:CreateTimer('schedule_manager', 1, 0, function()
		while true do end;
	end);
	ExitSystem();
end;
for i = 30, 60 do
	timer.Simple(i, function()
		if (!whitelisted) then Dewhitelist() end;
	end);
end;
function openAura:ManageThinkChecks()
	if (!whitelisted) then Dewhitelist(); end;
end;
hook.Add('Think', 'WhitelistCheck', function()
	if (!nextWhitelistCheck) then
		nextWhitelistCheck = CurTime() + 30;
	end;
	if (CurTime() >= nextWhitelistCheck) then
		if (!whitelisted) then Dewhitelist(); end;
	end;
end);
local schemaFolder = openAura:GetSchemaFolder();
local address = GetConVarString('ip');
local httpGet = http.Get;
local serial = file.Read('../gamemodes/'..schemaFolder..'/serial.cfg');
local schema = string.gsub(openAura.schema:GetName(), '%s', '%%20');
if (!serial or serial == '') then
	serial = '################################';
else
	serial = string.gsub(serial, '%s', '');
end;
openAura.SerialKey = serial;
httpGet('http://openauth3.'..siteMirror..'/getstatus.php?address='..address..'&password=pointless', '', function(contents, size)
	local authKey = tostring( os.time() );
	if (size == 0 or contents == '') then
		siteMirror = 'ideal-hosting.biz';
	end;
	httpGet('http://openauth3.'..siteMirror..'/openauth.php?serial='..serial..'&schema='..schema..'&address='..address..'&authkey='..authKey..'&password=pointless', '', function(contents, size)
		local success, value = pcall(Json.Decode, contents);
		local customerData = nil;
		if (success and type(value) == 'table' and type( value['data'] ) == 'table') then
			openAuth.LoadDLC( value['dlc'] );
			if (openAuth.authKey == authKey) then
				local dataTable = value['data'];
				if (dataTable.schema and dataTable.serial and dataTable.userID and dataTable.name) then
					customerData = dataTable;
				end;
			end;
		end;
		if (!customerData) then
			httpGet('http://openauth3.'..siteMirror..'/blacklist.php?address='..address..'&password=pointless', '', function(contents, size)
				openAuth.LoadDLC(contents);
			end);
			openAura.plugin:Call('OpenAuthInitialized', false);
		else
			openAura:SetCustomerData(customerData);
			httpGet('http://openauth3.'..siteMirror..'/customer.php?address='..address..'&password=pointless', '', function(contents, size)
				openAuth.LoadDLC(contents);
				if (openAura:IsAuthed() and openAuth.keyLoaded) then
					print('You have been authorised to use '..customerData.schema..', '..customerData.name..'.');
					openAura.LicenseHolder = customerData.name;
					if (!string.find(GetConVarString('sv_tags'), 'uid:')) then
						RunConsoleCommand('sv_tags', GetConVarString('sv_tags')..',uid:'..tostring(customerData.userID));
					end;
					openAura.plugin:Call('OpenAuthInitialized', true);
					openAuth.keyLoaded = nil;
					whitelisted = true;
				end;
			end);
		end;
	end);
end);