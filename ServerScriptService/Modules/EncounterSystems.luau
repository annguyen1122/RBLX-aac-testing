-- the more general systems to hook everything up together
-- probably rename it to campaign systems
local MemoryStoreService = game:GetService("MemoryStoreService")
local CampaignHashMap = MemoryStoreService:GetHashMap("CampaignHashMap")

local DataStoreService = game:GetService("DataStoreService")
local playerDataStore = DataStoreService:GetDataStore("PlayerData")

local PlayerService = game:GetService("Players")

local moduleTBSystems = require(game.ServerScriptService.Modules.TBSystems)
local moduleRestSiteSystems = require(game.ServerScriptService.Modules.RestSiteSystems)
local moduleRouteHandler = require(game.ServerScriptService.Modules.RouteHandler)
local modulePlayerStats = require(game.ServerScriptService.Modules.playerStats)



local EncounterSystems = {}


function EncounterSystems.gameLaunch()
	
	--moduleRouteHandler.SetMapDebugDefault()
	
	moduleRouteHandler.generateRandomMap(2)
	EncounterSystems.JoiningPlayersPlayerList() -- for getting the playerlist in the system for the ready check
	LoadedCheck() -- wait for all players expected to join
	loadAllPlayerData() -- loads the data of the expected players
	
	campaignLoop()

end



local loadedPlayerDataStore = {}
function EncounterSystems.loadData(joiningPlayer)

	local success, joiningPlayerDataStore = pcall(function()
		return playerDataStore:GetAsync(joiningPlayer.UserId)
	end)
	
	-- just load the player's data
	if success then
		-- empty save
		if joiningPlayerDataStore == nil then
			local defaultSave = {
				["ChosenClass"] = "Blademaster"
			}
			print("Empty Save, Setting Default")
			joiningPlayerDataStore = defaultSave
			local success, result = pcall(function()
				playerDataStore:SetAsync(joiningPlayer.UserId, defaultSave)
			end)
			if not success then
				warn("Setting Default Save Failed", result)
			else
				print("Save Successful")
			end
		end
		print("Load Successful")
	else
		warn("Player Data Load Failed", joiningPlayerDataStore)
	end
	
	
	loadedPlayerDataStore[joiningPlayer.UserId] = joiningPlayerDataStore
	--print(loadedPlayerDataStore)
	local thisPlayerDataStore = loadedPlayerDataStore[joiningPlayer.UserId]
	
	-- assign player stats etc for the class chosen
	local succ, result = pcall(function()
		modulePlayerStats.CreateBaseStats(joiningPlayer.UserId)
	end)
	if succ then
		modulePlayerStats.AssignClassStats(joiningPlayer.UserId, thisPlayerDataStore["ChosenClass"])
	else
		warn(result)
	end
end



-- function to get the player list off of the first player that joins.
function EncounterSystems.JoiningPlayersPlayerList()
	--PlayerService.PlayerAdded:Connect(function(joiningPlayer)
		
	local joiningPlayer = PlayerService.PlayerAdded:Wait()
	-- sets the player list according to the teleport data of the first player's access code
	local joinData = joiningPlayer:GetJoinData()
	local accessCode = joinData.TeleportData
	--accessCode = "TEST" -- TODO: FOR TESTING THIS FOR NOW WILL HAVE SOMETHING PRESET, DEBUG FOR TELEPORT DATA
	
	local success, accessCodeData = pcall(function()
		return CampaignHashMap:GetAsync(accessCode)
	end)
	if success and accessCodeData then -- if roblox has no errors, then also check if there's data set in the first place.
		print(success, accessCodeData)
		EncounterSystems.PlayerList = accessCodeData
	else
		EncounterSystems.PlayerList = {22078642} -- TODO: FOR TESTING THIS FOR NOW WILL HAVE SOMETHING PRESET
		--EncounterSystems.PlayerList = {-1, -2, -3, -4} -- DEBUG FOR MULTIPLE PLAYERS, 2, IN GAME
		warn("ERROR: could not access the joining player list.", success, accessCodeData)
	end
	--print(EncounterSystems.PlayerList)
end

-- function to wait for all the players to ready up before continuing.
function LoadedCheck()
	--wait for the player list to be set
	local function isAllLoaded()
		local isAllLoadedBool = false
		if EncounterSystems.PlayerList then
			for i, userID in EncounterSystems.PlayerList do
				if PlayerService:GetPlayerByUserId(userID) == nil then
					isAllLoadedBool = false
					break
				end
				isAllLoadedBool = true
			end
			--print(isAllLoadedBool)
		else
			print("player list not found")
		end
		return isAllLoadedBool
	end
	
	-- for every player added, do the check if they're all loaded, make sure their character is loaded first too.
	while isAllLoaded() == false do
		print("loop")
		local newPlayer = PlayerService.PlayerAdded:Wait()
		local character = newPlayer.Character or newPlayer.CharacterAdded:Wait()
	end
	--print("ALL LOADED")
end

function loadAllPlayerData()
	for i, playerId in EncounterSystems.PlayerList do
		EncounterSystems.loadData(PlayerService:GetPlayerByUserId(playerId))
	end
end

function campaignLoop()
	
	while true do -- eventually add an end condition, or just break.
		wait(0.5) -- infinite loop safeguard
		local routeOption = restSite()
		
		local isVictory = EncounterSystems.LoadEncounter(routeOption)
		if isVictory == false then
			print("breaks campaign loop, campaign over")
			break
		elseif isVictory == true then
			--rewards screen TODO
			--distribute rewards
			for i, playerId in EncounterSystems.PlayerList do
				modulePlayerStats.addEventRewards(playerId, routeOption)
			end
		end
	end
	
end


function restSite()
	moduleRestSiteSystems.loadRestSiteMapAllPlayers()
	loadRestSiteCharModels()
	for playerID, playerData in modulePlayerStats.SavedPlayerStats do
		modulePlayerStats.updatePlayerInventory(playerID)
	end
	game.ReplicatedStorage.RemoteEvents.ServerSignal.PlaySong:FireAllClients("PlaySong","QuietGlade") -- optional, but if issues arise, maybe make it so the song only plays for people in game
	-- wait for all players ready -- need to actually test this lol
	local playersReady = false
	local readyList = {}
	for i, v in EncounterSystems.PlayerList do
		readyList[v] = false
	end
	while playersReady == false do -- wait loop on player input until all players are ready
		local player, isReady = game.ReplicatedStorage.RemoteEvents.playerInput.ReadyChecks.restSiteEnd.OnServerEvent:Wait()
		readyList[player.UserId] = isReady
		
		-- check all in readyList if true, assume true then if any are false set to false.
		playersReady = true
		for i, v in readyList do
			if v == false then
				playersReady = false
				break
			end
		end
	end
	
	local returnRouteOption = displayRouteOptions()
	
	clearRestSiteChars() -- clears loaded chars
	
	return returnRouteOption
end

function loadRestSiteCharModels()
	
	local unitsStorage = game.Workspace:FindFirstChild("RestSiteChars")
	local playerSpawn = game.Workspace.combatPlate.basePlate.playerLine

	local restSiteModel = game.Workspace.CurrentMap:FindFirstChildWhichIsA("Model")
	
	local restPointsContainer = restSiteModel.CharacterSpawns.reference
	
	for i, playerId in EncounterSystems.PlayerList do
		local thisPlayer = PlayerService:GetPlayerByUserId(playerId)
		
		local playerCopy = game.ServerStorage.Models.UnitModels.placeholderUnit:Clone()
		local humanoidDescription = thisPlayer.Character.Humanoid:GetAppliedDescription() --TODO: fix the bug here where the description is bugged into a black silhouette
		playerCopy.Parent = unitsStorage
		playerCopy.Humanoid:ApplyDescriptionAsync(humanoidDescription)
		
		local chosenRestPoint
		
		local playerClass = modulePlayerStats.SavedPlayerStats[playerId]["Class"]
		
		if playerCopy == "Blademaster" and restPointsContainer.Blademaster and restPointsContainer.Blademaster.Used == false then
			restPointsContainer.Blademaster.Used = true
			chosenRestPoint = restPointsContainer.Blademaster
		else
			--skims through all the rest points until it finds one not being used. use that
			print(restPointsContainer.DefaultRests:GetChildren())
			for i, defaultRestPoint in restPointsContainer.DefaultRests:GetChildren() do
				print(defaultRestPoint, defaultRestPoint.Used)
				if defaultRestPoint.Used.Value == false then
					defaultRestPoint.Used.Value = true
					chosenRestPoint = defaultRestPoint
					break
				end
			end
		end
		
		playerCopy:PivotTo(chosenRestPoint.WorldCFrame * CFrame.Angles(0, math.rad(270), 0))
		playerCopy.HumanoidRootPart.Anchored = true
		
		local animator = playerCopy.Humanoid.Animator
		local animation = Instance.new("Animation")
		animation.Name = "Idle"
		animation.AnimationId = chosenRestPoint.AnimationId.Value

		local animtrack = animator:LoadAnimation(animation)
		animtrack:Play()
		
		
	end
end

function clearRestSiteChars()
	
	local restSiteChars = game.Workspace.RestSiteChars
	
	for i, chars in restSiteChars:GetChildren() do
		chars:Destroy()
	end
	
end

function displayRouteOptions()
	
	local currentNode = moduleRouteHandler.CurrentNode
	local adjacentNodes = moduleRouteHandler.getAdjacentRoutes(currentNode)
	if adjacentNodes == nil then
		print("CAMPAIGN JOURNEY OVER, probably. no adjacent nodes.")
		return
	end
	local adjacentRoutes = moduleRouteHandler.getEventFromNodes(adjacentNodes)

	game.ReplicatedStorage.RemoteEvents.LoadGUI.AllPlayersLoadRouteChoices:FireAllClients(adjacentRoutes) -- load gui for routes
	
	local playerFired, choiceNum = game.ReplicatedStorage.RemoteEvents.playerInput.RouteChoices.VoteRouteChoice.OnServerEvent:Wait() -- TODO: right now it doesnt have vote functionality and assumes first player's choice. do that system later.

	local chosenNode = moduleRouteHandler.getNodeFromChoice(currentNode, choiceNum)
	local returnRouteOption = moduleRouteHandler.getEventFromNodes(chosenNode)

	moduleRouteHandler.UpdateCurrentNote(chosenNode)
	print("DESTINATION: NODE ", chosenNode)
	return returnRouteOption
end


function EncounterSystems.LoadEncounter(encounterListId)
	game.ReplicatedStorage.RemoteEvents.LoadGUI.AllPlayersLoadRouteChoices:FireAllClients(false) -- closes gui
	moduleRestSiteSystems.unloadRestSiteMap()
	local isVictory = moduleTBSystems.startEncounter(encounterListId)
	return isVictory
end

function EncounterSystems.GetAdjacentChoices(currentNode)
	
	local adjacentNodes = moduleRouteHandler.ActiveRouteMap.Connections[currentNode]
	
	if adjacentNodes == nil then
		print("NO MORE AVAILABLE ROUTES")
	end
	
	local returnedAdjacentChoices = {}
	
	for i, v in adjacentNodes do
		table.insert(returnedAdjacentChoices, moduleRouteHandler.ActiveRouteMap.Nodes[v])
	end
	
	return returnedAdjacentChoices
end

return EncounterSystems
