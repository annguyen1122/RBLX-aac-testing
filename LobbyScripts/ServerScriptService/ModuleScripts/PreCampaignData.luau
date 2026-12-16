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
	PreCampaignData.PartyData[partyUID]["FriendsOnly"] = true -- TODO: because im lazy im making this default on, and toggle off when lobby created. no lobby settings menu lol. add later if you want.
	table.insert(PreCampaignData.PartyData[partyUID]["Members"], HostPlayerID)
	PreCampaignData.AssignedParty[HostPlayerID] = partyUID
	local hostPlayer = PlayerService:GetPlayerByUserId(HostPlayerID)
	hostPlayer.PlayerGui.PartyRoom.Frame.Frame.Visible = true
	hostPlayer.PlayerGui.PartyRoom.Frame.StartCampaign.Visible = true
	hostPlayer.PlayerGui.PartyRoom.PartyUID.Value = partyUID --same as below in party add
	refreshGUIForAllPartyMembers(partyUID)
end

function refreshGUIForAllPartyMembers(partyUID)
	local partyMembers = getPlayersFromParty(partyUID)
	print(partyMembers)
	for i, member in partyMembers do
		game.ReplicatedStorage.RemoteEvents.toClient.refreshGUI:FireClient(member)
	end
end

-- adds player to the party
-- TODO: add a check later to make sure the host is inviting, etc. cause if not there'd potentially a bug of joining a different party after sending out an invite and then the invite leads to the new party. not a high priority for me tho.
--function PreCampaignData.PartyAdd(HostPlayerID, AddPlayerID)
--	local partyUID = PreCampaignData.AssignedParty[HostPlayerID]
	
--	table.insert(PreCampaignData.PartyData[partyUID]["Members"], AddPlayerID)
--	PreCampaignData.AssignedParty[AddPlayerID] = partyUID
--	PlayerService:GetPlayerByUserId(AddPlayerID).PlayerGui.PartyRoom.PartyUID.Value = partyUID -- TODO: might be an issue cause teleport uses the same id, and making it in clientside could let exploiters tp to other parties and stuff. eh its given in the party list too, i'll fix it later, add security measures n stuff.
--	refreshGUIForAllPartyMembers(partyUID)
--end

function PreCampaignData.PartyLeave(playerLeavingID)
	local partyUID = PreCampaignData.AssignedParty[playerLeavingID]
	
	-- if the leaving player is the host then disband party
	if PreCampaignData.PartyData[partyUID]["HostPlayer"] == playerLeavingID then
		PreCampaignData.PartyData[partyUID] = nil
		print("party disband")
		-- TODO: add some code to make everyone go back to lobby when party disbanded
	else
		table.remove(PreCampaignData.PartyData[partyUID]["Members"], table.find(PreCampaignData.PartyData[partyUID]["Members"], playerLeavingID)) -- two functions into one line, just find the leaving player in the members list, then remove at that index, cause APPARENTLY LUA CANT DO IT. yeah. find index then remove basically.
		--PreCampaignData.PartyData[partyUID]["Members"][playerLeavingID] = nil
		print("partyleft")
	end
	
	refreshGUIForAllPartyMembers(partyUID)
	print(PreCampaignData.PartyData)
end

--returns whether joining the party was successful
function PreCampaignData.PartyAddByPartyId(partyUID, AddPlayerID)

	local partyData = PreCampaignData.PartyData[partyUID]
	local joiningPlayer = PlayerService:GetPlayerByUserId(AddPlayerID)

	-- if the party is friends only, and the player is not friends with them, end the function. i mean return.
	local hostPlayerId = partyData["HostPlayer"]
	if partyData["FriendsOnly"] and not joiningPlayer:IsFriendsWithAsync(hostPlayerId) then
		print("not friends with")
		return false -- TODO: probably add a reason to it later, so ppl know why joining failed. 
	end
	--TODO: add a player cap for party size here. this seems like a good spot to put it. 

	--if the flag above isnt raised, add to party as usual.
	print(partyUID)
	table.insert(PreCampaignData.PartyData[partyUID]["Members"], AddPlayerID)
	PreCampaignData.AssignedParty[AddPlayerID] = partyUID
	
	
	joiningPlayer.PlayerGui.PartyRoom.PartyUID.Value = partyUID --same as above in create party. -- TODO probably move this later to be its own seperate function so there's not two identical joins, one for create party and one for party add, combine them. will fix some issues later on in development, cause i just had an issue come up because of this.
	refreshGUIForAllPartyMembers(partyUID)
	return true
end

function PreCampaignData.ToggleFriendsOnly(partyUID, callingPlayerID)
	local partyData = PreCampaignData.PartyData[partyUID]
	local hostPlayerUID = partyData["HostPlayer"]
	
	if callingPlayerID == hostPlayerUID then
		if partyData["FriendsOnly"] == false then
			partyData["FriendsOnly"] = true
		elseif partyData["FriendsOnly"] == true then
			partyData["FriendsOnly"] = false
		end
		local callingPlayer = PlayerService:GetPlayerByUserId(callingPlayerID)
		game.ReplicatedStorage.RemoteEvents.toClient.refreshGUI:FireClient(callingPlayer)
	end
	print(partyData["FriendsOnly"])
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

--function PreCampaignData.inviteParty(HostPlayerId, InvitePlayerId)
--	local partyData = PreCampaignData.GetParty(HostPlayerId)
--	if HostPlayerId == partyData.HostPlayer then
--		local invitePlayer = PlayerService:GetPlayerByUserId()
--		local partyUid = partyData.PartyUid
--		game.ReplicatedStorage.RemoteEvents.partyInvite:FireClient(invitePlayer, partyUid)
		
--		local timeInviteSent = os.clock() -- NEXT
--		local inviteReader
--		inviteReader = game.ReplicatedStorage.RemoteEvents.partyInvite.OnClientEvent:Connect(function(playerWhoCalled, responsePartyUid) -- TODO: add some check to make sure people dont join private lobbies without permmission, i.e exploiters
--			if playerWhoCalled.UserId == InvitePlayerId and responsePartyUid == partyUid then
--				PreCampaignData.PartyAdd(HostPlayerId, InvitePlayerId)
--			elseif os.clock() - timeInviteSent > 60 then -- if invite expires. 60s probably enough.
--				inviteReader:Disconnect()
--			end
--		end)
--	end
--end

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
		
		
		teleportPlayers(partyData["Members"], partyData.PartyUid)
		
	else
		print("not party leader")
	end
end


return PreCampaignData


