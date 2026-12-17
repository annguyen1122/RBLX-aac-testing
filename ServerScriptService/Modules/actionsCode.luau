local tweenService = game:GetService("TweenService")
local debrisService = game:GetService("Debris")

local moduleAnimationFunctions = require(game.ServerScriptService.Modules.animationFunctions)

local actionsCode = {}

-- PROBABLY split this into another module, but for now just having it here.
-- calculates all the modifiers n stuff for damage and whatnot for every attack
function dealDamage(attackerData, defenderData, baseDamage)
	
	local strengthMult = (attackerData["AbilityScores"]["Strength"] * 0.1)
	-- if have armor use but if not default to 1 mult
	local armorMult
	if defenderData["DamageCalcStats"] and defenderData["DamageCalcStats"]["Armor"] then
		armorMult = (100 / (100 + defenderData["DamageCalcStats"]["Armor"]))
	else
		armorMult = 1
	end
	local finalDamage = math.round((baseDamage * strengthMult * armorMult)) --damage calculation if want to change later lol. oh and rounds to nearest whole.
	
	
	defenderData["Stats"]["Health"] -= finalDamage
	
	return finalDamage
end


-- add later something to have data on the attacks, such as the targeting type and stuff.
function actionsCode.debugAttack(encounterID, attackerData, defenderData) --these parameters are at the unitID level, idk if i worded that right, but i will know what it means -- i in fact did not know what that means later.
	--attack intended to test debugging
	-- supposed to do the base damage to the defender based off attacker's stats.
	local baseDamage = 10
	
	local damageDealt = dealDamage(attackerData,defenderData,baseDamage)
	
	print("Debug Attack: resulting health = ", defenderData["Stats"]["Health"], "attacker: ", attackerData["UnitData"]["UnitName"], "defender: ", defenderData["UnitData"]["UnitName"], "Damage: ", damageDealt)
	--todo, add placeholder animation logic, vui, all that fancy stuff.
end

function actionsCode.skipTurn(encounterID)
	print("Turn skipped")
end

function actionsCode.debugInstantKill(encounterID, attackerData, defenderData)
	
	--attack intended to test debugging
	local baseDamage = 999

	local damageDealt = dealDamage(attackerData,defenderData,baseDamage)

	print("Instant Kill: resulting health = ", defenderData["Stats"]["Health"], "attacker: ", attackerData["UnitData"]["UnitName"], "defender: ", defenderData["UnitData"]["UnitName"])
	--todo, add placeholder animation logic, vui, all that fancy stuff.

	
end

function actionsCode.swordLunge(encounterID, attackerData, defenderData)
	local baseDamage = 10

	local damageDealt = dealDamage(attackerData,defenderData,baseDamage)

	if attackerData.UnitData.UnitType == "EnemyAI" then
		--mirrored varient
		moduleAnimationFunctions.swordLunge(attackerData["UnitData"]["WorkspaceInstance"].Humanoid.Animator,true)
	else
		moduleAnimationFunctions.swordLunge(attackerData["UnitData"]["WorkspaceInstance"].Humanoid.Animator)
	end
	
	print("Sword Lunge: resulting health = ", defenderData["Stats"]["Health"], "attacker: ", attackerData["UnitData"]["UnitName"], "defender: ", defenderData["UnitData"]["UnitName"])
	
end

function actionsCode.parryStance(encounterID, attackerData, defenderData)
	-- probably set this up so that it defends an ally dragging taunt for that one ally, reflecting one instance of damage?
	print("Parry Stance: Unfinished")
end

function actionsCode.trowelKick(encounterID, attackerData, defenderData)
	local baseDamage = 10
	local damageDealt = dealDamage(attackerData, defenderData, baseDamage)
	local animator = attackerData["UnitData"]["WorkspaceInstance"].Humanoid.Animator
	
	local animationTrack = moduleAnimationFunctions.trowelKick(animator)
	
	-- complicated brick animation
	local workspaceInstance = attackerData["UnitData"]["WorkspaceInstance"]
	local brick = Instance.new("Part")
	
	local relativeTo = workspaceInstance.HumanoidRootPart -- might cause problems if there isnt one
	
	local buildSound = Instance.new("Sound")
	buildSound.SoundId = "rbxasset://sounds//bass.wav"
	buildSound.Parent = game.Workspace
	debrisService:AddItem(buildSound, 10)
	local hitSound = Instance.new("Sound")
	hitSound.SoundId = "rbxassetid://103403576179378"
	hitSound.Parent = game.Workspace
	debrisService:AddItem(hitSound, 10)
	
	
	--game.ServerStorage.Models.UnitModels.TestUnit.PrimaryPart.CFrame
	brick:PivotTo(relativeTo.CFrame * CFrame.new(0, -4, -4) * CFrame.Angles(0, math.rad(0), 0))
	brick.Anchored = true
	brick.BrickColor = BrickColor.random()
	brick.Parent = workspaceInstance
	
	debrisService:AddItem(brick, 3)
	
	animationTrack:GetMarkerReachedSignal("DigPart"):Wait()
	buildSound:Play()
	
	local goal = {}
	goal.CFrame = (relativeTo.CFrame * CFrame.new(0, 2, -4) * CFrame.Angles(0, math.rad(0), 0))
	local tweenRaise = tweenService:Create(brick, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	tweenRaise:Play()
	
	tweenRaise.Completed:Wait()
	--pivot2
	local goal = {}
	goal.CFrame = (relativeTo.CFrame * CFrame.new(0, 0, -4) * CFrame.Angles(0, math.rad(0), 0))
	local tweenFall = tweenService:Create(brick, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), goal)
	tweenFall:Play()
	
	animationTrack:GetMarkerReachedSignal("KickPart"):Wait()
	hitSound:Play()
	
	local goal = {}
	goal.CFrame = (defenderData["UnitData"]["WorkspaceInstance"].PrimaryPart.CFrame * CFrame.new(0, 0, 0) * CFrame.Angles(0, math.rad(0), 0))
	local tweenKick = tweenService:Create(brick, TweenInfo.new(0.2, Enum.EasingStyle.Linear), goal)
	tweenKick:Play()
	tweenKick.Completed:Wait()
	hitSound:Play()
	
	brick.Anchored = false
	brick.AssemblyLinearVelocity = brick.CFrame.LookVector * 500 --physics
	
	
	print("Trowel Kick: resulting health =" , defenderData["Stats"]["Health"], "attacker: ", attackerData["UnitData"]["UnitName"], "defender: ", defenderData["UnitData"]["UnitName"])
end

function actionsCode.trowelBuild(encounterID, attackerData, defenderData)
	
	local animator = attackerData["UnitData"]["WorkspaceInstance"].Humanoid.Animator
	local animationTrack = moduleAnimationFunctions.trowelBuild(animator)
	
	local workspaceInstance = attackerData["UnitData"]["WorkspaceInstance"]

	local buildSound = Instance.new("Sound")
	buildSound.SoundId = "rbxasset://sounds//bass.wav"
	buildSound.Parent = game.Workspace
	debrisService:AddItem(buildSound, 10)
	
	animationTrack:GetMarkerReachedSignal("buildStart"):Wait()
	buildSound:Play()
	
	--TODO: next time add statuses and make this functional

	--lol took this from the original trowel tool
	local wallHeight = 4
	local brickSpeed = 0.04
	local wallWidth = 12

	local cf = workspaceInstance.HumanoidRootPart.CFrame * CFrame.new(0, -3, -5)
	local color = BrickColor.Random()

	assert(wallWidth>0)
	local y = 0
	while y < wallHeight do
		local p
		local x = -wallWidth/2
		while x < wallWidth/2 do
			local brick
			
			local pos = Vector3.new(x, y, 0)
			local brick = Instance.new("Part")
			brick.BrickColor = color
			brick.CFrame = cf * CFrame.new(pos + brick.Size / 2)
			brick.Parent = game.Workspace
			brick.Anchored = true
			debrisService:AddItem(brick, 5)
			p = pos +  brick.Size
			
			x = p.x
			wait(brickSpeed)
		end
		y = p.y
	end
	
end


return actionsCode
