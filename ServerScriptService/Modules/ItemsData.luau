local ItemsData = {}


ItemsData = {
	
	["LinkedSword"] = {
		["ItemType"] = "PrimaryWeapon",
		["EquipmentAbilities"] = {
			["Sword Lunge"] = "SwordLunge"
		},
		["Animations"] = {
			["IdleStance"] = "swordIdle",
			["Downed"] = "swordDowned"
		},
		
		["ModelData"] = {
			["WorkspaceModel"] = game.ServerStorage.Equipment.Weapons.LinkedSword, 
			["HoldType"] = "RightHeld"
		},
		
		["Tags"] = {"Sword"} -- im thinking maybe swords tagged with sword can be swapped by the blademaster in combat. might be complicated tho to add.
	},
	
	["DebugItem"] = {
		["ItemType"] = "Consumable",
		
		["ConsumableFunction"] = testFunction
	},
	["DebugPrimaryWeapon"] = {
		["ItemType"] = "PrimaryWeapon",
		
		["EquipmentAbilities"] = {
			["Sword Lunge"] = "SwordLunge"
		},
		["Animations"] = {
			["IdleStance"] = "swordIdle"

		},

		["ModelData"] = {
			["WorkspaceModel"] = game.ServerStorage.Equipment.Weapons.DebugPrimaryWeapon, 
			["HoldType"] = "RightHeld"
		},

		["Tags"] = {"Sword"}
		
	},
	["DebugHeadArmor"] = {
		["ItemType"] = "Head",
		
		["Modifiers"] = {
			["Constitution"] = 1,
			["Armor"] = 10,
		}
	},
	
	["RedcliffShield"] = {
		["ItemType"] = "PrimaryWeapon",
		
		["Animations"] = {
			["IdleStance"] = "shieldIdle"
		},
		
		["ModelData"] = {
			["WorkspaceModel"] = game.ServerStorage.Equipment.Weapons.RedcliffShield,
			["HoldType"] = "DualHold"
		}
	},
	["Trowel"] = {
		["ItemType"] = "PrimaryWeapon",
		
		["Animations"] = {
			["IdleStance"] = "trowelIdle"
		},
		
		["ModelData"] = {
			["WorkspaceModel"] = game.ServerStorage.Equipment.Weapons.Trowel,
			["HoldType"] = "RightHeld"
		},
		
	}
	
}

function testFunction()
	print("IT RAN")
end

return ItemsData
