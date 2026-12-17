--seperate module to have information on the actions, and the function name that's associated in actionsCode

--TODO: get rid of this unintuitve method, fix this into actionscode
local actionsData = {}

actionsData.generalActions = {
	
	["DebugAttack"] = {
		["actionFunction"] = "debugAttack",
		["actionTargeting"] = "enemyTargeting"
		
	},
	["SkipTurn"] = {
		["actionFunction"] = "skipTurn"
	},
	["DebugInstantKill"] = {
		["actionFunction"] = "debugInstantKill",
		["actionTargeting"] = "enemyTargeting"
	},
	["SwordLunge"] = {
		["actionFunction"] = "swordLunge",
		["actionTargeting"] = "enemyTargeting"
	},
	["ParryStance"] = {
		["actionFunction"] = "parryStance",
		["actionTargeting"] = "None",
		["actionType"] = "Buff"
	},
	["trowelKick"] = {
		["actionFunction"] = "trowelKick",
	},
	["trowelBuild"] = {
		["actionFunction"] = "trowelBuild"
	}
	
	
}




return actionsData
