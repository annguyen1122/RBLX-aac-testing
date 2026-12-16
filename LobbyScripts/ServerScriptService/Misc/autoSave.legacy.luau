local modulePreCampaignData = require(game.ServerScriptService.ModuleScripts.PreCampaignData)

game:GetService("Players").PlayerRemoving:Connect(function(leavingPlayer)
	modulePreCampaignData.SaveDataStore(leavingPlayer.UserId)
end)