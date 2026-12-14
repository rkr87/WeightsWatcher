local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

Domain = Domain or {}
local armorLimit = {
	WARRIOR = 4, PALADIN = 4, DEATHKNIGHT = 4, HUNTER = 3, SHAMAN = 3,
	ROGUE = 2, DRUID = 2, MAGE = 1, PRIEST = 1, WARLOCK = 1,
}
local armorRank = { Cloth = 1, Leather = 2, Mail = 3, Plate = 4 }
local shieldClasses = { WARRIOR = true, PALADIN = true, SHAMAN = true }
local relicClasses = { Idol = "DRUID", Libram = "PALADIN", Totem = "SHAMAN", Sigil = "DEATHKNIGHT" }
local classWeapons = {
	WARRIOR = "Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Daggers|Staves|Polearms|Fist Weapons|Bows|Guns|Crossbows|Thrown",
	PALADIN = "Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Polearms",
	DEATHKNIGHT = "Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Polearms",
	HUNTER = "Axes|Two-Handed Axes|Swords|Two-Handed Swords|Daggers|Staves|Polearms|Fist Weapons|Bows|Guns|Crossbows",
	SHAMAN = "Axes|Two-Handed Axes|Maces|Two-Handed Maces|Daggers|Staves|Fist Weapons",
	ROGUE = "Axes|Maces|Swords|Daggers|Fist Weapons|Bows|Guns|Crossbows|Thrown",
	DRUID = "Maces|Two-Handed Maces|Daggers|Staves|Polearms|Fist Weapons",
	PRIEST = "Maces|Daggers|Staves|Wands", MAGE = "Swords|Daggers|Staves|Wands",
	WARLOCK = "Swords|Daggers|Staves|Wands",
}
local weaponSkills = {
	["One-Handed Axes"] = "Axes", ["Two-Handed Axes"] = "Two-Handed Axes",
	["One-Handed Maces"] = "Maces", ["Two-Handed Maces"] = "Two-Handed Maces",
	["One-Handed Swords"] = "Swords", ["Two-Handed Swords"] = "Two-Handed Swords",
	Daggers = "Daggers", Staves = "Staves", Polearms = "Polearms", ["Fist Weapons"] = "Fist Weapons",
	Bows = "Bows", Guns = "Guns", Crossbows = "Crossbows", Wands = "Wands", Thrown = "Thrown",
}

function Domain.IsKnownWeaponSubtype(subtype)
	return weaponSkills[subtype] ~= nil
end

function Domain.CanEquipItem(class, level, loc, subtype, minimumLevel)
	if minimumLevel and minimumLevel > level then return false, "level-restricted" end
	local rank = armorRank[subtype]
	if rank then
		if rank > (armorLimit[class] or 0) then return false, "armor-proficiency" end
		if (class == "HUNTER" or class == "SHAMAN") and level < 40 and rank > 2 then return false, "armor-level-restricted" end
		if (class == "WARRIOR" or class == "PALADIN") and level < 40 and rank > 3 then return false, "armor-level-restricted" end
	end
	if loc == "INVTYPE_SHIELD" and not shieldClasses[class] then return false, "shield-proficiency" end
	if loc == "INVTYPE_RELIC" and relicClasses[subtype] ~= class then return false, "relic-proficiency" end
	local skill = weaponSkills[subtype]
	if skill and not ("|" .. (classWeapons[class] or "") .. "|"):find("|" .. skill .. "|", 1, true) then
		return false, "weapon-proficiency"
	end
	return true
end
