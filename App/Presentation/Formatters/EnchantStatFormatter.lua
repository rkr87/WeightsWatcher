local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local displayNames = {
	["attack power"] = "AP", ["critical strike rating"] = "crit rating",
	["armor penetration rating"] = "armor penetration rating", ["hit rating"] = "hit rating",
	["spell hit rating"] = "spell hit rating", ["expertise rating"] = "expertise rating",
	["haste rating"] = "haste rating", ["defense rating"] = "defense rating",
	["dodge rating"] = "dodge rating", ["resilience rating"] = "resilience rating",
	["spell power"] = "spell power", ["all stats"] = "all stats", mp5 = "mana per 5 sec",
	agility = "agility", armor = "armor", intellect = "intellect", spirit = "spirit",
	stamina = "stamina", strength = "strength", ["arcane resistance"] = "arcane resistance", ["shadow resistance"] = "shadow resistance",
	["spell penetration"] = "spell penetration", ["ranged weapon damage"] = "ranged weapon damage",
}

function FormatIdealEnchantStats(stats)
	local parts = {}
	for stat, value in pairs(stats or {}) do
		if type(value) == "number" and value ~= 0 then
			parts[#parts + 1] = string.format("%+g %s", value, displayNames[stat] or stat)
		end
	end
	table.sort(parts)
	return table.concat(parts, ", ")
end
