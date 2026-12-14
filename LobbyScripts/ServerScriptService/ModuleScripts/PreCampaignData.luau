local DataStoreService = game:GetService("DataStoreService")
local playerDataStore = DataStoreService:GetDataStore("PlayerData")
local PlayerService = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local HTTPService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")

local PreCampaignData = {}

PreCampaignData.PlayerData = {
	LoadedDataStore = {}
}

local loadedPlayerDataStore = PreCampaignData.PlayerData.LoadedDataStore

PreCampaignData.PartyData = {}
PreCampaignData.AssignedParty = {}
--update player data on join
PlayerService.PlayerAdded:Connect(function(joiningPlayer)

end)

function PreCampaignData.CreatePlayerData()
	-- create the space for the data to be placed in later, store in playerID
end

function PreCampaignData.GetPlayerData(PlayerID)
	--gives the data that's selected
end

function PreCampaignData.UpdatePlayerData()
	--updates a value from the default
	
	--options are here, but first thing's first, do the class the player selects
end


-- not sure if this should be a seperate system, but putting it here
function PreCampaignData.CreateParty(HostPlayerID)
	--check if one already exists
	--TODO: add that check
	
	--set up the party data with the host
	local partyUID = HTTPService:GenerateGUID()
	PreCampaignData.PartyData[partyUID] = {}
	PreCampaignData.PartyData[partyUID]["HostPlayer"] = HostPlayerID
	PreCampaignData.PartyData[partyUID]["Members"] = {}
	PreCampaignData.PartyData[partyUID]["PartyUid"] = partyUID
	table.insert(PreCampaignData.PartyData[partyUID]["Members"], HostPlayerID)
	PreCampaignData.AssignedParty[HostPlayerID] = partyUID
	PlayerService:GetPlayerByUserId(HostPlayerID).PlayerGui.PartyRoom.PartyUID.Value = partyUID --same as below in party add
end

-- adds player to the party
-- TODO: add a check later to make sure the host is inviting, etc. cause if not there'd potentially a bug of joining a different party after sending out an invite and then the invite leads to the new party. not a high priority for me tho.
function PreCampaignData.PartyAdd(HostPlayerID, AddPlayerID)
	local partyUID = PreCampaignData.AssignedParty[HostPlayerID]
	
	table.insert(PreCampaignData.PartyData[partyUID]["Members"], AddPlayerID)
	PreCampaignData.AssignedParty[AddPlayerID] = partyUID
	PlayerService:GetPlayerByUserId(AddPlayerID).PlayerGui.PartyRoom.PartyUID.Value = partyUID -- TODO: might be an issue cause teleport uses the same id, and making it in clientside could let exploiters tp to other parties and stuff. eh its given in the party list too, i'll fix it later, add security measures n stuff.
	print(PlayerService:GetPlayerByUserId(AddPlayerID).PlayerGui.PartyRoom.PartyUID.Value)
end

function PreCampaignData.PartyLeave(playerLeavingID)
	local partyUID = PreCampaignData.AssignedParty[playerLeavingID]
	
	-- if the leaving player is the host then disband party
	if PreCampaignData.PartyData[partyUID]["HostPlayer"] == playerLeavingID then
		PreCampaignData.PartyData[partyUID] = nil
		print("party disband")
	else
		PreCampaignData.PartyData[partyUID]["Members"][playerLeavingID] = nil
	end
	
	print(PreCampaignData.PartyData)
end

function PreCampaignData.PartyAddByPartyId(partyUID, AddPlayerID)

	print(partyUID)
	table.insert(PreCampaignData.PartyData[partyUID]["Members"], AddPlayerID)
	PreCampaignData.AssignedParty[AddPlayerID] = partyUID
end

function PreCampaignData.GetParty(PlayerID)
	-- using the id, get all the party member's id.
	local partyUID = PreCampaignData.AssignedParty[PlayerID]
	
	local partyData = PreCampaignData.PartyData[partyUID]
	return partyData
end

function PreCampaignData.SetClass(PlayerID, ClassName)
	loadedPlayerDataStore[PlayerID]["ChosenClass"] = ClassName
end

function PreCampaignData.LoadDataStore(PlayerID)
	local success, joiningPlayerDataStore = pcall(function()
		return playerDataStore:GetAsync(PlayerID)
	end)
	if success then
		-- empty save
		if joiningPlayerDataStore == nil then
			local defaultSave = {
				["ChosenClass"] = "Blademaster"
			}
			print("Empty Save, Setting Default")
			joiningPlayerDataStore = defaultSave

			local success, result = pcall(function()
				playerDataStore:SetAsync(PlayerID, defaultSave)
			end)
			if not success then
				warn("Setting Default Save Failed", result)
			else
				print("Save Successful")
			end
		end
		print("Load Successful")
	else
		warn("Player Data Load Failed")
	end
	loadedPlayerDataStore[PlayerID] = joiningPlayerDataStore
end

function PreCampaignData.inviteParty(HostPlayerId, InvitePlayerId)
	local partyData = PreCampaignData.GetParty(HostPlayerId)
	if HostPlayerId == partyData.HostPlayer then
		local invitePlayer = PlayerService:GetPlayerByUserId()
		local partyUid = partyData.PartyUid
		game.ReplicatedStorage.RemoteEvents.partyInvite:FireClient(invitePlayer, partyUid)
		
		local timeInviteSent = os.clock() -- NEXT
		local inviteReader
		inviteReader = game.ReplicatedStorage.RemoteEvents.partyInvite.OnClientEvent:Connect(function(playerWhoCalled, responsePartyUid)
			if playerWhoCalled.UserId == InvitePlayerId and responsePartyUid == partyUid then
				PreCampaignData.PartyAdd(HostPlayerId, InvitePlayerId)
			elseif os.clock() - timeInviteSent > 60 then -- if invite expires. 60s probably enough.
				inviteReader:Disconnect()
			end
		end)
	end
end

function PreCampaignData.SaveDataStore(PlayerID)
	
	local success, result = pcall(function()
		playerDataStore:SetAsync(PlayerID, loadedPlayerDataStore[PlayerID])
	end)
	if not success then
		warn("Updating Player Save Failed", result)
	else
		print("Save Successful")
	end
end

function getPlayersFromParty(partyUID)
	local partyData = PreCampaignData.PartyData[partyUID]
	local playerIDs = partyData["Members"]
	
	local playerList = {}
	
	for i, indivPlayerId in playerIDs do
		local indivPlayer = PlayerService:GetPlayerByUserId(indivPlayerId)
		playerList[i] = indivPlayer
	end

	return playerList
end

function teleportPlayers(playerIdList, partyUID)

	local TeleportOptions = Instance.new("TeleportOptions")
	TeleportOptions.ReservedServerId = partyUID
	TeleportOptions:SetTeleportData(partyUID)
	--TeleportOptions:SetTeleportData("TEST") --FOR DEBUGGING PURPOSES
	
	local playerList = getPlayersFromParty(partyUID)
	
	local success, result = pcall(function()
		TeleportService:TeleportAsync(110918852730713, playerList, TeleportOptions)
	end)
	
	--TODO: potential issue with partyuid being here, since it's the same as like the teleport, ppl could use it from finding it running around clientside to teleport to other party's instances. so hope that doesnt happen lol. too lazy to fix.
	
	-- sends to the server a list of the players expected to join, using accessCode as the key to find it.
	local sentData = MemoryStoreService:GetHashMap("CampaignHashMap")
	sentData:SetAsync(partyUID, playerIdList, 180)
	--sentData:SetAsync("TEST", playerIdList, 180) --for debug, swap with above when live
end

function PreCampaignData.startCampaign(playerWhoCalled)
	
	local partyData = PreCampaignData.GetParty(playerWhoCalled.UserId)
	if partyData["HostPlayer"] == playerWhoCalled.UserId then
		
		print(partyData)
		teleportPlayers(partyData["Members"], partyData.PartyUid)
		
		
	else
		print("not party leader")
	end
end


return PreCampaignData


