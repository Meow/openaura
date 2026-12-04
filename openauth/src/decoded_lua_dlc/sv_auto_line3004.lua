openAura.LicenseHolder = 'Unknown';
function openAura:GetSerialKey()
	return self.SerialKey;
end;
function openAura:GetLicenseHolder()
	return self.LicenseHolder;
end;
function openAura:GetShouldTick()
	return self.ShouldTick;
end;
function openAura:IsAuthed()
	return self.isAuthed;
end;
function openAura:SetAuthed(isAuthed)
	self.isAuthed = isAuthed;
end;
function openAura:SetCustomerData(customerData)
	self.customerData = customerData;
end;
function openAura:GetCustomerData()
	return self.customerData;
end;