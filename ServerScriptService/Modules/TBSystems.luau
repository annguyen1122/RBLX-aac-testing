
local HttpService = game:GetService("HttpService")
local PlayersService = game:GetService("Players")

local moduleUnitDatabase = require(game.ServerScriptService.Modules.unitDatabase)
local moduleActionsCode = require(game.ServerScriptService.Modules.actionsCode)
local moduleEnemyAi = require(game.ServerScriptService.Modules.enemyAI)
local moduleActionsData = require(game.ReplicatedStorage.Modules.ReplicatedData.actionsData)
local moduleTurnHelper = require(game.ReplicatedStorage.Modules.helpers.turnHelper)
local moduleAnimationFunctions = require(game.ServerScriptService.Modules.animationFunctions)
local moduleItemsData = require(game.ServerScriptService.Modules.ItemsData)
local moduleMapHandler = require(game.ServerScriptService.Modules.MapHandler)
local modulePlayerStats = require(game.ServerScriptService.Modules.playerStats)
local moduleEventsList = require(game.ServerScriptService.Modules.EventsList)

local TBSystems = {}
--todo, split the encounter data storage from this system thing to a different module script
TBSystems.encounterData = {}

function TBSystems.startEncounter(encounterListId)
	
	local baseUnits = loadEncounterBaseUnits(encounterListId)
	local encounterID = createEncounterDatabase(baseUnits)
	
	local mapCategory = moduleEventsList.CombatEncounter[encounterListId].MapCategory
	local mapName = moduleEventsList.CombatEncounter[encounterListId].MapName
	moduleMapHandler.loadMap(mapCategory,mapName)
	local songName = moduleEventsList.CombatEncounter[encounterListId].SongName -- TODO: we'll add a thing here later to randomize it probably
	game.ReplicatedStorage.RemoteEvents.ServerSignal.PlaySong:FireAllClients("PlaySong",songName)
	
	moduleMapHandler.setPlayersCamera(TBSystems.encounterData[encounterID]["Units"])
	createTurnOrder(encounterID)
	assignTeams(encounterID)
	summonUnits(encounterID) -- do after teams are assigned
	loadPlayerGUI(encounterID)
	
	--print(TBSystems.encounterData[encounterID])
	
	turnLoop(encounterID)

	local isVictory = endEncounter(encounterID)
	print("ENCOUNTER END")
	return isVictory
end

function turnLoop(encounterID)
	beginNextTurn(encounterID)
	
	local isEnd = false
	while isEnd == false do
		wait(0.5) -- TODO: remove later when more stable, safeguard just incase of infinite loops. -- new note: remove this when you add a turn transition.
		
		--after death check, check if encounter ended
		isEnd = checkVictory(encounterID)
		if isEnd == false then
			beginNextTurn(encounterID)
		end
	end
end

function loadPlayerGUI(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	for i, unitID in thisEncounter.Teams.Playerside do
		local playerId = thisEncounter.Units[unitID]["UnitData"]["PlayerID"]
		local playerInstance = PlayersService:GetPlayerByUserId(playerId)
		
		game.ReplicatedStorage.RemoteEvents.Gui.encounterStart:FireClient(playerInstance)
	end
end

function loadEncounterBaseUnits(encounterListId)
	local returningBaseUnits = {}
	local encounterList = moduleEventsList.CombatEncounter[encounterListId].EnemyUnits
	
	for unitName, unitData in encounterList do
		returningBaseUnits[unitName] = moduleUnitDatabase.newUnit(unitData["SideType"], unitData["UnitID"]) --TODO: add a warn if the encounter list unit doesnt have an id or sidetype
	end
	
	for playerID, playerData in modulePlayerStats.SavedPlayerStats do
		returningBaseUnits[playerID] = modulePlayerStats.GetPlayerUnitStats(playerID)
	end
	
	--print(returningBaseUnits)
	return returningBaseUnits
end

function createEncounterDatabase(baseUnits)
	local newUUID = HttpService:GenerateGUID() 
	TBSystems.encounterData[newUUID] = {}
	local thisEncounter = TBSystems.encounterData[newUUID]

	thisEncounter["Units"] = {}
	local unitID = 1
	--individual unit loop
	-- creates copies of data for the encounter, so it doesnt affect base stats
	for unitName, storedUnitData in baseUnits do

		-- set default stats to replace, also in case there's a missing stat from the base unit data
		thisEncounter["Units"][unitID] = {}
		local dataTemplate = moduleUnitDatabase.DefaultData
		local newUnitData = thisEncounter["Units"][unitID]
		
		
		-- replacement for the other copy system, with also expected categories so i can catch when there's a missing or extra category
		local expectedCategories = {"UnitData", "Stats", "Actions", "Animations", "Equipment", "AbilityScores", "DamageCalcStats"}	
		
		local expectedUnitData = {}
		for i, category in expectedCategories do
			newUnitData[category] = {}
			if storedUnitData[category] then
				for j, k in storedUnitData[category] do
					newUnitData[category][j] = k
				end
			else
				warn("ERROR: Base unit ", unitName," does not have ", category, " data.") -- TODO: later figure out exceptions instead of this faulty print statement
			end
		end
		
		--bodged
		--["UnitType"]
		--["EnemyAI"]
		--["Model"]
		-- and "WorkspaceInstance"
		if not storedUnitData["UnitData"]["DeathStatus"] then
			warn("Error: Default death status missing for ", unitName, ", falling back to alive.") -- TODO: fix this, make alive the default and not make it a unit setting. cause when would you ever have a unit be dead when spawning?
			newUnitData["UnitData"]["DeathStatus"] = "Alive"
		end
		if not storedUnitData["UnitData"]["UnitName"] then
			warn("Error: Default name missing for ", unitName, ", falling back to 'MissingName'.") -- TODO: combine these two, make it like better. similar to the thing above.
			newUnitData["UnitData"]["UnitName"] = "MissingName"
		end	
		--to have a serial unitID so identical unit types dont overlap with each other
		unitID += 1
	end
	return newUUID
end




function TBSystems.playerTurn(encounterID, encounterUnitID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	local unitWhoseTurn = thisEncounter["Units"][encounterUnitID]
	
	local thisPlayer = PlayersService:GetPlayerByUserId(unitWhoseTurn["UnitData"]["PlayerID"])
	

	game.ReplicatedStorage.RemoteEvents.Gui.actionMenu:FireClient(thisPlayer, "openActionMenu", unitWhoseTurn.Actions, thisEncounter)
	
	-- TODO: need some code here to make sure the event doesnt get assigned twice so that turns dont happen twice when it loops back around
	--local playerActionMenuInput --defines variable before, so the line below can use it inside -- i think this is not needed anymore, delete later if it doesnt cause any issues.
	
	
	local firedPlayer, RE_request, arg1, arg2
	firedPlayer, RE_request, arg1, arg2 = game.ReplicatedStorage.RemoteEvents.Gui.actionMenu.OnServerEvent:Wait()
	
	--print(firedPlayer.UserId, thisPlayer.UserId, RE_request)
	
	--usually doesnt fire if things go right
	while firedPlayer.UserId ~= thisPlayer.UserId and RE_request ~= "performAction" do -- check for if it's the same player, so multiple players don't conflict with this
		firedPlayer, RE_request, arg1, arg2 = game.ReplicatedStorage.RemoteEvents.Gui.actionMenu.OnServerEvent:Wait()
	end
	
	
	local actionInternalName = arg1
	local targetID = arg2
	
	local actionFunction = moduleActionsData["generalActions"][actionInternalName]["actionFunction"]
	
	moduleActionsCode[actionFunction](encounterID, unitWhoseTurn, thisEncounter["Units"][targetID]) --TODO: add code here to validate if the selections are valid from player input.
	
	TBSystems.endPlayerTurn(thisPlayer, encounterID)
	endTurn(encounterID)
	
end
--TODO: need some code to make sure exploiters dont attack out of turn, validate inputs to only work if during turn.


function TBSystems.endPlayerTurn(thisPlayer, encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	game.ReplicatedStorage.RemoteEvents.Gui.actionMenu:FireClient(thisPlayer, "closeActionMenu", thisEncounter)
	
end


function enemyTurn(encounterID, encounterUnitID)
	
	local thisEncounter = TBSystems.encounterData[encounterID]
	local unitWhoseTurn = thisEncounter["Units"][encounterUnitID]
	
	local enemyAIType = unitWhoseTurn["UnitData"]["EnemyAI"]
	if enemyAIType == nil then
		warn("ERROR: Enemy AI type missing for ", unitWhoseTurn, ", falling back to random.")
		enemyAIType = "randomChoice"
	end --TODO: probably combine all these fallback into one function, there's a couple. look up the 'warn' in the search all for all of them. combine them n all
	
	--local enemyOptions = getValidTargets(encounterID, encounterUnitID, )
	
	local potentialActions = unitWhoseTurn["Actions"]
	local potentialTargets = moduleTurnHelper.getAllAliveTeamUnits("Playerside", thisEncounter)
	
	local enemyAction = moduleEnemyAi[enemyAIType](potentialActions, potentialTargets)
	
	local actionInternalName = enemyAction[1]
	local enemyTargetID = enemyAction[2]

	print(enemyAction)
	print(actionInternalName)
	
	local actionFunction = moduleActionsData["generalActions"][actionInternalName]["actionFunction"]
	
	--print(actionFunction, encounterID, unitWhoseTurn, thisEncounter["Units"][enemyTargetID])
	if moduleActionsCode[actionFunction] == nil then
		error("Invalid Action Function")
	end
	moduleActionsCode[actionFunction](encounterID, unitWhoseTurn, thisEncounter["Units"][enemyTargetID])
	
	
	endTurn(encounterID)
end

function assignTeams(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	thisEncounter["Teams"] = {}
	thisEncounter["Teams"]["Playerside"] = {}
	thisEncounter["Teams"]["Enemyside"] = {}
	
	for unitID, unit in thisEncounter["Units"] do
		if unit["UnitData"]["UnitType"] == "Player" or unit["UnitData"]["UnitType"] == "FriendlyAI" then
			table.insert(thisEncounter["Teams"]["Playerside"], unitID) 
		elseif unit["UnitData"]["UnitType"] == "EnemyAI" then
			table.insert(thisEncounter["Teams"]["Enemyside"], unitID)
		end
	end
end


function TBSystems.debugDisplayEncounter(encounterUID)
	
	local encounterData = TBSystems.encounterData[encounterUID]
	
	print(encounterData)
	
end

function createTurnOrder(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	thisEncounter["TurnData"] = {}
	thisEncounter["TurnData"]["TurnOrder"] = {} 
	
	--placeholder turn order until speed stats are implemented, do turn order based off unit ID's chronologically
	--this code below is temp
	local turnNum = 0
	for unitID, unitData in thisEncounter["Units"] do
		thisEncounter["TurnData"]["TurnOrder"][turnNum] = unitID
		turnNum += 1
	end
	
	thisEncounter["TurnData"]["CurrentTurn"] = 0
end

function getNextTurnNumber(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]

	local turnData = thisEncounter["TurnData"]

	turnData["CurrentTurn"] += 1

	--print(turnData["CurrentTurn"], turnData["TurnOrder"][turnData["CurrentTurn"]])

	-- resets turn order once reaches end
	if turnData["TurnOrder"][turnData["CurrentTurn"]] == nil then
		turnData["CurrentTurn"] = 0
	end
	return turnData["CurrentTurn"]
end

function beginNextTurn(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	local turnData = thisEncounter["TurnData"]
	
	local currentTurnNumber = getNextTurnNumber(encounterID)
	
	--sorts the turn so it'll run the proper code for if it's a player or AI
	
	local encounterUnitID = turnData["TurnOrder"][currentTurnNumber]
	local unitWhoseTurn = thisEncounter["Units"][encounterUnitID]

	if unitWhoseTurn["UnitData"]["DeathStatus"] == "Dead" then
		print("DEAD, SKIP TURN")
		endTurn(encounterID)
	else
		if unitWhoseTurn["UnitData"]["UnitType"] == "Player" then
			TBSystems.playerTurn(encounterID, encounterUnitID)
		elseif unitWhoseTurn["UnitData"]["UnitType"] == "EnemyAI" then
			enemyTurn(encounterID, encounterUnitID)
		elseif unitWhoseTurn["UnitData"]["UnitType"] == "FriendlyAI" then
			print("unimplemented")
		else
			error("ERROR: Invalid Unit Type / Missing Unit Type") -- can't really make a fallback for this, cause i can't just guess what side they're supposed to be on.
		end
	end
end

--TODO: make a system just in case the checkvictory fails, cause enemys will infinitly loop their turn if it gets to that point
function endTurn(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	-- TODO add an info thing here for what enemy did.
	--maybe add a wait for any long turn anims. oh wait that should be put in the actions themselves. 
	
	-- update death status for all units in the encounter
	for unitID, unitData in thisEncounter["Units"] do
		deathCheck(encounterID, unitID)
	end
	
	updateAllStatDisplay(encounterID)
	--after death check, check if encounter ended
	--local isEncounterEnd = checkVictory(encounterID)
	--if isEncounterEnd == false then
	--	beginNextTurn(encounterID)
	--end

	return --THIS IS THE END OF THE LOOP
end

--probably split this function later, but it both returns death status, and updates death status.
function deathCheck(encounterID, unitID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	local thisUnit = thisEncounter["Units"][unitID]
	
	if thisUnit["UnitData"]["DeathStatus"] == "Dead" then
		return "Dead"
	end
	
	if thisUnit["Stats"]["Health"] <= 0 and thisUnit["UnitData"]["DeathStatus"] == "Alive" then -- checks if they're under 0hp, and if they're not already marked dead
		doDeath(encounterID, unitID)
		return "Dead"
	end
	return "Alive"
end

function doDeath(encounterID, unitID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	local thisUnit = thisEncounter["Units"][unitID]
	
	local workspaceInstance = thisUnit["UnitData"]["WorkspaceInstance"]
	local deathAnimationFunction = moduleItemsData[thisEncounter["Units"][unitID]["Equipment"]["PrimaryWeapon"]].Animations.Downed
	local success, error = pcall(function() moduleAnimationFunctions[deathAnimationFunction](workspaceInstance.Humanoid.Animator) end)
	if error then
		print("pcall Error: ANIMATION NOT FOUND", error)
	end
	
	thisUnit["UnitData"]["DeathStatus"] = "Dead"
	print("UNIT ", unitID, " is dead")
end

-- used to both check if the encounter is ended, and whether or not win or loss. probably split this later to make it so that there isnt a check every time.
function checkVictory(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	local alivePlayerside = moduleTurnHelper.getAllAliveTeamUnits("Playerside", thisEncounter)
	local aliveEnemyside = moduleTurnHelper.getAllAliveTeamUnits("Enemyside", thisEncounter)
	
	local isEncounterEnd = false
	local isVictory
	
	if not next(aliveEnemyside) then
		isVictory = true
		isEncounterEnd = true
	elseif not next(alivePlayerside) then
		print("OH NOOOES YOU LOOSSTT")
		isVictory = false
		isEncounterEnd = true
	end
	
	return isEncounterEnd, isVictory
end


--this function only runs after teams are assigned, TODO: add a failsafe for this if it's not the case
function summonUnits(encounterID)
	
	local unitsStorage = Instance.new("Folder")
	unitsStorage.Name = "Units"
	unitsStorage.Parent = game.Workspace

	
	loadingPlayerUnits(encounterID)
	loadingEnemyUnits(encounterID)
end

function loadingPlayerUnits(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	local unitsStorage = game.Workspace:FindFirstChild("Units")
	
	local playerSpawn = game.Workspace.combatPlate.basePlate.playerLine

	local playerUnitsStorage = Instance.new("Folder")
	playerUnitsStorage.Name = "PlayerUnits"
	playerUnitsStorage.Parent = unitsStorage
	
	local rotationDegrees = 270
	
	local spawnIndex = 1
	for nameUnitID, unitID in thisEncounter["Teams"]["Playerside"] do
		local thisUnit = thisEncounter["Units"][unitID]
		if thisEncounter["Units"][unitID]["UnitData"]["UnitType"] == "Player" then
			local thisPlayer = PlayersService:GetPlayerByUserId(thisUnit["UnitData"]["PlayerID"])

			--print(thisPlayer, "Spawn"..spawnIndex)

			-- creates player copy
			local playerCopy = game.ServerStorage.Models.UnitModels.placeholderUnit:Clone()
			local humanoidDescription = thisPlayer.Character.Humanoid:GetAppliedDescription()
			playerCopy.Parent = playerUnitsStorage
			playerCopy.Humanoid:ApplyDescriptionAsync(humanoidDescription)

			loadSingleUnit(encounterID, playerCopy, spawnIndex, playerSpawn, playerUnitsStorage, unitID, rotationDegrees)

			spawnIndex += 1
		end
	end

end

function loadingEnemyUnits(encounterID)

	local thisEncounter = TBSystems.encounterData[encounterID]
	local unitsStorage = game.Workspace:FindFirstChild("Units")
	
	local enemySpawn = game.Workspace.combatPlate.basePlate.enemyLine

	local enemyUnitsStorage = Instance.new("Folder")
	enemyUnitsStorage.Name = "EnemyUnits"
	enemyUnitsStorage.Parent = unitsStorage
	
	local rotationDegrees = 90
	
	local spawnIndex = 1
	for nameUnitID, unitID in thisEncounter["Teams"]["Enemyside"] do
		local thisUnit = thisEncounter["Units"][unitID]
		if thisEncounter["Units"][unitID]["UnitData"]["UnitType"] == "EnemyAI" then
			local unitModel
			local modelReference = thisUnit["UnitData"]["Model"] 
			if modelReference == nil then
				warn("ERROR: Unit Model Missing for ", thisUnit, ", using TestUnit model as fallback.")
				modelReference = "TestUnit"
			end
			unitModel = game.ServerStorage.Models.UnitModels:FindFirstChild(modelReference)
			if not unitModel then
				warn("ERROR: Unit Model Missing, using TestUnit model as fallback.")
				unitModel = game.ServerStorage.Models.UnitModels:FindFirstChild("TestUnit")
			end
			local physicalUnit = unitModel:Clone()

			loadSingleUnit(encounterID, physicalUnit, spawnIndex, enemySpawn, enemyUnitsStorage, unitID, rotationDegrees)

			spawnIndex += 1
		end
	end

end

-- puts the common parts of both enemy and player unit loading into one function so i dont have to constantly change both. helps with the extra stuff to load i'm about to add.
function loadSingleUnit(encounterID, unitCopy, spawnIndex, spawnPlatform, storageLocation, unitID, rotationDegrees)
	
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	-- for placing the workspace instance in the right spot
	unitCopy:PivotTo(spawnPlatform["Spawn"..spawnIndex].WorldCFrame * CFrame.Angles(0, math.rad(rotationDegrees), 0))
	unitCopy.Parent = storageLocation
	unitCopy.HumanoidRootPart.Anchored = true
	
	-- update encounter data to reference to this unit
	thisEncounter["Units"][unitID]["UnitData"]["WorkspaceInstance"] = unitCopy

	-- set idle animation
	local animationFunctionName = moduleItemsData[thisEncounter["Units"][unitID]["Equipment"]["PrimaryWeapon"]].Animations.IdleStance
	--print(animationFunctionName)
	if animationFunctionName then
		
		--mirror if enemy
		if thisEncounter["Units"][unitID]["UnitData"]["UnitType"] == "EnemyAI" then
			moduleAnimationFunctions[animationFunctionName](unitCopy.Humanoid.Animator, true)
		else
			moduleAnimationFunctions[animationFunctionName](unitCopy.Humanoid.Animator)
		end
	else
		warn("ERROR: Invalid Animation Name")
	end
	
	-- loading equipment models if specified in unitdata
	if thisEncounter["Units"][unitID]["Equipment"] and thisEncounter["Units"][unitID]["Equipment"]["PrimaryWeapon"] then
		
		-- primary weapon
		local primaryWeaponID = thisEncounter["Units"][unitID]["Equipment"]["PrimaryWeapon"]
		local primaryWeaponData = moduleItemsData[primaryWeaponID]
		local primaryWeaponModelCopy, holdType = primaryWeaponData["ModelData"]["WorkspaceModel"]:Clone(), primaryWeaponData["ModelData"]["HoldType"]
		
		if holdType == "DualHold" then
			print("Doesthis")
			local leftM6d = Instance.new("Motor6D")
			leftM6d.Parent = unitCopy.Torso
			leftM6d.Part0 = unitCopy.Torso
			leftM6d.Part1 = primaryWeaponModelCopy.LeftHeld
			
			local rightM6d = Instance.new("Motor6D")
			rightM6d.Parent = unitCopy.Torso
			rightM6d.Part0 = unitCopy.Torso
			rightM6d.Part1 = primaryWeaponModelCopy.RightHeld			
			
			primaryWeaponModelCopy.LeftHeld.Parent = unitCopy
			primaryWeaponModelCopy.RightHeld.Parent = unitCopy
		else
			primaryWeaponModelCopy.Name = holdType
			primaryWeaponModelCopy.Parent = unitCopy
			
			local m6d = Instance.new("Motor6D")
			m6d.Parent = unitCopy.Torso
			m6d.Part0 = unitCopy.Torso
			m6d.Part1 = primaryWeaponModelCopy
		end
	else
		warn("ERROR: Encounter unit does not have equipment data")
	end
	
	loadStatDisplay(unitCopy)
	
end

function loadStatDisplay(workspaceInstance)
	local statDisplay = game.ReplicatedStorage.Gui.StatDisplay:Clone()
	statDisplay:PivotTo(workspaceInstance:GetPivot())
	statDisplay.Parent = workspaceInstance
end

function updateAllStatDisplay(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	for unitID, unitData in thisEncounter["Units"] do
		local indivStatDisplay = unitData["UnitData"]["WorkspaceInstance"]:FindFirstChild("StatDisplay")
		
		--update Health
		local unitHealth = unitData["Stats"]["Health"]
		local unitMaxHealth = unitData["Stats"]["MaxHealth"]
		indivStatDisplay.BillboardGui.Frame.Health.Value.Text = unitHealth
		indivStatDisplay.BillboardGui.Frame.Health.barColor.Size = UDim2.new((unitHealth/unitMaxHealth), 0, 1, 0)
	end
end

function unloadAllUnits()
	game.Workspace:FindFirstChild("Units"):Destroy()
end

function endEncounter(encounterID)
	local thisEncounter = TBSystems.encounterData[encounterID]
	
	
	local _, isVictory = checkVictory(encounterID)
	
	if isVictory then
		print("victory")
	elseif not isVictory then
		print("loss")
	end

	-- updates persistent stats for all players, e.g. health n stuff.
	for _, unitID in thisEncounter.Teams.Playerside do
		local playerID = thisEncounter.Units[unitID].UnitData.PlayerID
		modulePlayerStats.updatePersistentStats(playerID, thisEncounter.Units[unitID])
	end
	
	--needs to be after, cause the victory status doesnt exist after you delete it.
	--cleanup code, to not leave loose encounter data. idk if its necessary, but probably for the best.
	moduleMapHandler.unloadCurrentMap()
	TBSystems.encounterData[encounterID] = nil
	unloadAllUnits()
	
	return isVictory
end

return TBSystems

-- maybe in the future revamp this whole system to allow for multiple simultaneous encounters, let parties split up or something along those lines. some groundwork for it it there, but only like 10% of it, adjust to make it work if you do plan on doing that
-- lots of the stuff i just did now with the rendering map, camera, and unit spawning, needs to be changed if you do want to do that
-- they assume that the stuff are in the one consistent place at 0,0 and in the same workspace spots.

--TODO: fix the reliance of humanoid instances in animators, and checks for player model since humanoid is required for that