local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

if GetLocale() ~= "enUS" then
	return
end

ww_classDisplayNames = {
	["DEATHKNIGHT"] = "Death Knight",
	["DRUID"] = "Druid",
	["HUNTER"] = "Hunter",
	["MAGE"] = "Mage",
	["PALADIN"] = "Paladin",
	["PRIEST"] = "Priest",
	["ROGUE"] = "Rogue",
	["SHAMAN"] = "Shaman",
	["WARLOCK"] = "Warlock",
	["WARRIOR"] = "Warrior",
}

ww_specNames = {
	["Affliction"] = "Affliction",
	["Arcane"] = "Arcane",
	["Arms"] = "Arms",
	["Assassination"] = "Assassination",
	["Balance"] = "Balance",
	["Beast Mastery"] = "Beast Mastery",
	["Blood DPS"] = "Blood DPS",
	["Blood Tank"] = "Blood Tank",
	["Combat"] = "Combat",
	["Demonology"] = "Demonology",
	["Destruction"] = "Destruction",
	["Discipline"] = "Discipline",
	["Elemental"] = "Elemental",
	["Enhancement"] = "Enhancement",
	["Feral DPS"] = "Feral DPS",
	["Feral Tank"] = "Feral Tank",
	["Fire"] = "Fire",
	["Frost"] = "Frost",
	["Frost DPS"] = "Frost DPS",
	["Frost Tank"] = "Frost Tank",
	["Fury"] = "Fury",
	["Holy"] = "Holy",
	["Marksmanship"] = "Marksmanship",
	["Protection"] = "Protection",
	["Restoration"] = "Restoration",
	["Retribution"] = "Retribution",
	["Shadow"] = "Shadow",
	["Subtlety"] = "Subtlety",
	["Survival"] = "Survival",
	["Unholy DPS"] = "Unholy DPS",
}
