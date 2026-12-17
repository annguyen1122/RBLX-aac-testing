local GuiHandler = {}

local moduleTurnHelper = require(game.ReplicatedStorage.Modules.helpers.turnHelper)
local moduleActionsData = require(game.ReplicatedStorage.Modules.ReplicatedData.actionsData)

function GuiHandler.actionMenu(actionOptions, encounterData)
	
	
	print(encounterData)
	
	local newActionGui = game.ReplicatedStorage.Gui.prototypeActionSelect:Clone()
	
	for actionName,actionInternalName in actionOptions do
		local actionButton = newActionGui.Frame.ScrollingFrame.TemplateButton:Clone()
		actionButton.Text = actionName
		actionButton.Visible = true
		actionButton.Parent = newActionGui.Frame.ScrollingFrame
		actionButton.Activated:Connect(function()
			if newActionGui.Frame:FindFirstChild("submenuTargeting") then
				GuiHandler.closeSubmenuTargeting()
				GuiHandler.closeHighlightTargeting(encounterData)
			else
				local targetOptions
				if moduleActionsData.generalActions[actionInternalName]["actionTargeting"] == "enemyTargeting" then
					targetOptions = moduleTurnHelper.getAllAliveTeamUnits("Enemyside", encounterData)
					print(targetOptions)
				end
				openSubmenuTargeting(targetOptions, actionInternalName)
				openHighlightTargeting(targetOptions, actionInternalName)
			end
		end)
	end
	newActionGui.Parent =  game.Players.LocalPlayer.PlayerGui
	
end


function openSubmenuTargeting(validTargets, actionInternalName)

	local newSubmenu = game.ReplicatedStorage.Gui.prototypeActionSelect.Frame.TemplateSubmenu:Clone()
	

	
	for targetId,targetData in validTargets do
		local actionButton = newSubmenu.ScrollingFrame.TemplateButton:Clone()
		actionButton.Text = targetData["UnitData"]["UnitName"]
		actionButton.Visible = true
		actionButton.Parent = newSubmenu.ScrollingFrame
		actionButton.Activated:Connect(function()
			game.ReplicatedStorage.RemoteEvents.Gui.actionMenu:FireServer("performAction", actionInternalName, targetId)--remember this for later, but sending the validtarget data through this doesnt send the original reference to these values, instead use the targetID to call from the original dictionary
		end)
	end
	
	newSubmenu.Visible = true
	newSubmenu.Name = "submenuTargeting"
	newSubmenu.Parent =  game.Players.LocalPlayer.PlayerGui.prototypeActionSelect.Frame --make this more safe, cause rn it's assuming there is a prototypeactionselect
end
function GuiHandler.closeSubmenuTargeting()
	local submenu = game.Players.LocalPlayer.PlayerGui.prototypeActionSelect.Frame["submenuTargeting"]
	submenu:Destroy()
end
-- later rewrite this, maybe a better approach might be to instead call the server for validtargets data and handle the gui locally, instead of passing the values to server to pass back to client with more data.
-- oh and properly rename validtargets to be validenemytargets

--alternative to submenu targeting, click enemies directly.
--also added more code later for stat display on hover too. TODO: probably change this to an independent thing, so it's not dependent on unit targeting/needing an action hovered.


local clickEventList = {}
function openHighlightTargeting(validTargets, actionInternalName)
	--TODO: disconnect the highlight stuff when disabled since it keeps adding more events to the click detector.
	for targetId,targetData in validTargets do
		
		local targetWorkspaceInstance = targetData["UnitData"]["WorkspaceInstance"]
		
		local newHighlight = Instance.new("Highlight")
		newHighlight.FillTransparency = 1
		newHighlight.Parent = targetWorkspaceInstance
		
		local newClickDetector = targetWorkspaceInstance:FindFirstChild("ClickDetector") -- uses the same click detector from the stat display
		
		local clickEvent
		clickEvent = newClickDetector.MouseClick:Connect(function() 
			game.ReplicatedStorage.RemoteEvents.Gui.actionMenu:FireServer("performAction", actionInternalName, targetId)
			clickEvent:Disconnect()
		end)
		table.insert(clickEventList, clickEvent) -- event is saved outside the function
		--there must be a better way to handle this, it feels wrong. the issue of the event sticking around after, causing the player to be able to send multiple fires to the server causing their actions to be 'queued' in the serverside wait().
		
		newClickDetector.MouseHoverEnter:Connect(function()
			newHighlight.FillTransparency = 0.5
		end)
		
		newClickDetector.MouseHoverLeave:Connect(function()
			newHighlight.FillTransparency = 1
		end)
	end
end
function GuiHandler.closeHighlightTargeting(encounterData)
	for unitID,unitData in encounterData["Units"] do
		local targetWorkspaceInstance = unitData["UnitData"]["WorkspaceInstance"]

		if targetWorkspaceInstance:FindFirstChild("Highlight") then
			targetWorkspaceInstance:FindFirstChild("Highlight"):Destroy()
			for i, clickEvent in clickEventList do
				clickEvent:Disconnect()
			end
		end
	end
end


--assumes actionmenu exists
function GuiHandler.closeActionMenu()
	game.Players.LocalPlayer.PlayerGui.prototypeActionSelect:Destroy()
end


--[=[
choiceOptions - If first arguement is FALSE, then unload the route choices GUI.
]=]
function GuiHandler.loadRouteChoices(choiceOptions) 
	
	if choiceOptions == false then
		game.Players.LocalPlayer.PlayerGui:FindFirstChild("RouteChoices"):Destroy()
		return
	end
	
	local routeChoicesGUI = game.ReplicatedStorage.Gui.RouteChoices:Clone()
	routeChoicesGUI.Parent = game.Players.LocalPlayer.PlayerGui
	for choiceNum, eventId in choiceOptions do
		local newOptionButton = routeChoicesGUI.Frame.SubFrame.Option:Clone()
		
		
		newOptionButton.Text = eventId -- TODO: for now it's just the name, but later make it have the other info. 
		
		newOptionButton.Visible = true
		newOptionButton.Parent = routeChoicesGUI.Frame.SubFrame
		
		newOptionButton.Activated:Connect(function()
			game.ReplicatedStorage.RemoteEvents.playerInput.RouteChoices.VoteRouteChoice:FireServer(choiceNum)
			
		end)
		
	end
	
end

--this is for the hover display stuff
function GuiHandler.InitializeStatDisplay()
	local AllPlayerUnits = game.Workspace:FindFirstChild("Units"):FindFirstChild("PlayerUnits"):GetChildren()
	local AllEnemyUnits = game.Workspace:FindFirstChild("Units"):FindFirstChild("EnemyUnits"):GetChildren()
	
	local function linkStatDisplay(workspaceInstance)
		local newClickDetector = Instance.new("ClickDetector")
		newClickDetector.MaxActivationDistance = 999999
		newClickDetector.Parent = workspaceInstance

		local statDisplay = workspaceInstance:WaitForChild("StatDisplay", 5)

		newClickDetector.MouseHoverEnter:Connect(function()
			statDisplay.BillboardGui.Enabled = true
		end)
		newClickDetector.MouseHoverLeave:Connect(function()
			statDisplay.BillboardGui.Enabled = false
		end)
	end
	
	for i, workspaceInstance in AllEnemyUnits do
		linkStatDisplay(workspaceInstance)
	end
	
	for i, workspaceInstance in AllPlayerUnits do
		linkStatDisplay(workspaceInstance)
	end
end

function GuiHandler.openCloseCampInventory()
	local player = game.Players.LocalPlayer

	if player.PlayerGui.PlayerInventory.Enabled == true then
		player.PlayerGui.PlayerInventory.Enabled = false
		player.PlayerGui.PlayerEquipment.Enabled = false
	else
		player.PlayerGui.PlayerInventory.Enabled = true
		player.PlayerGui.PlayerEquipment.Enabled = true
	end

end

return GuiHandler
--later when you're not busy, go through each of these possible inputs and make sure exploits aren't possible