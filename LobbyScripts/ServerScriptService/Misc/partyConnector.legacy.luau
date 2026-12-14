local modulePreCampaignData = require(game.ServerScriptService.ModuleScripts.PreCampaignData)

game.ReplicatedStorage.RemoteEvents.inputParty.OnServerEvent:Connect(function(playerWhoCalled, param1, param2)
	
	if param1 == "CreateParty" then
		-- TODO: a check if they're already in one
		
		modulePreCampaignData.CreateParty(playerWhoCalled.UserId)
	end
	
end)

game.ReplicatedStorage.RemoteEvents.startCampaign.OnServerEvent:Connect(function(playerWhoCalled)
	
	modulePreCampaignData.startCampaign(playerWhoCalled)
end)

game.ReplicatedStorage.RemoteFunctions.joinParty.OnServerInvoke = (function(player, partyId)
	
	print(player, partyId)
	
	modulePreCampaignData.PartyAddByPartyId(partyId, player.UserId)
	
	
end)

game.ReplicatedStorage.RemoteFunctions.getAvaliableParties.OnServerInvoke = (function(player)
	return (modulePreCampaignData.PartyData)
end)

game.ReplicatedStorage.RemoteEvents.leaveParty.OnServerEvent:Connect(function(player)
	
	modulePreCampaignData.PartyLeave(player.UserId)
	
end)