local modulePreCampaignData = require(game.ServerScriptService.ModuleScripts.PreCampaignData)

game.ReplicatedStorage.RemoteEvents.inputParty.OnServerEvent:Connect(function(playerWhoCalled, param1, param2)
	
	if param1 == "CreateParty" then
		-- TODO: a check if they're already in one
		
		modulePreCampaignData.CreateParty(playerWhoCalled.UserId)
	end
	
	if param1 == "ToggleFriendsOnly" then
		local partyUID = param2
		modulePreCampaignData.ToggleFriendsOnly(partyUID, playerWhoCalled.UserId)
	end
end)

game.ReplicatedStorage.RemoteEvents.startCampaign.OnServerEvent:Connect(function(playerWhoCalled)
	
	modulePreCampaignData.startCampaign(playerWhoCalled)
end)

-- since the first var is the player itself i dont really need a check to make sure the player is actually requesting it, cause ofc they are.
game.ReplicatedStorage.RemoteFunctions.joinParty.OnServerInvoke = (function(player, partyId)
	local response = modulePreCampaignData.PartyAddByPartyId(partyId, player.UserId)
	return response
end)

game.ReplicatedStorage.RemoteFunctions.getAvaliableParties.OnServerInvoke = (function(player)
	return (modulePreCampaignData.PartyData)
end)

game.ReplicatedStorage.RemoteEvents.leaveParty.OnServerEvent:Connect(function(player)
	
	modulePreCampaignData.PartyLeave(player.UserId)
	
end)