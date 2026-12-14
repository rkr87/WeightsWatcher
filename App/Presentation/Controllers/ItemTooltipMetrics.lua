local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local L = ww_localization

local function checkForTitansGrip()
	if WeightsWatcher.playerClass ~= "WARRIOR" then
		return false
	end
	local name, _, _, _, rank = GetTalentInfo(2, 27, false, false)
	if name == L["Titan's Grip"] then
		return rank == 1
	end
	-- Minor rearranging of the tree
	for i = 1, GetNumTalents(2, false, false) do
		name, _, _, _, rank = GetTalentInfo(2, i, false, false)
		if name == L["Titan's Grip"] then
			return rank == 1
		end
	end
	-- Major rearranging of the tree
	for i = 1, GetNumTalentTabs(false, false) do
		for j = 1, GetNumTalents(2, false, false) do
			name, _, _, _, rank = GetNumTalents(i, j, false, false)
			if name == L["Titan's Grip"] then
				return rank == 1
			end
		end
	end
	return false
end

local function checkForDualWield()
	local function checkForDualWield()
		local name, _, _, _, rank = GetTalentInfo(2, 20, false, false)
		if name == L["Dual Wield"] then
			return rank == 1
		end
		-- Minor rearranging of the tree
		for i = 1, GetNumTalents(2, false, false) do
			name, _, _, _, rank = GetTalentInfo(2, i, false, false)
			if name == L["Dual Wield"] then
				return rank == 1
			end
		end
		-- Major rearranging of the tree
		for i = 1, GetNumTalentTabs(false, false) do
			for j = 1, GetNumTalents(i, false, false) do
				name, _, _, _, rank = GetNumTalents(i, j, false, false)
				if name == L["Dual Wield"] then
					return rank == 1
				end
			end
		end
		return false
	end

	local class = WeightsWatcher.playerClass
	if class == "ROGUE" or class == "DEATHKNIGHT" then
		return true
	elseif (class == "HUNTER" or class == "WARRIOR") and UnitLevel("player") >= 20 then
		return true
	elseif class == "SHAMAN" then
		return checkForDualWield()
	end
	return false
end

function WeightsWatcher.DetermineCompareMethod(currentSlot, compareSlot, compareSlot2, currentSubslot, compareSubslot, compareSubslot2)
	if not compareSlot and not compareSlot2 then
		return "empty"
	end

	if checkForTitansGrip() and (compareSubslot == ww_localizedSlotNames["axe"] or compareSubslot == ww_localizedSlotNames["mace"] or compareSubslot == ww_localizedSlotNames["sword"]) then
		if currentSlot == ww_localizedSlotNames["two-hand"] then
			currentSlot = ww_localizedSlotNames["one-hand"]
		end
		if compareSlot == ww_localizedSlotNames["two-hand"] then
			compareSlot = ww_localizedSlotNames["one-hand"]
		end
		if compareSlot2 == ww_localizedSlotNames["two-hand"] then
			compareSlot2 = ww_localizedSlotNames["one-hand"]
		end
	end

	if currentSlot == ww_localizedSlotNames["two-hand"] then
		return "both"
	elseif currentSlot == ww_localizedSlotNames["main hand"] then
		return "1"
	elseif currentSlot == ww_localizedSlotNames["off hand"] or currentSlot == ww_localizedSlotNames["held in off-hand"] then
		if compareSlot == ww_localizedSlotNames["two-hand"] then
			return "1"
		else
			return "2"
		end
	elseif currentSlot == ww_localizedSlotNames["one-hand"] then
		if compareSlot == ww_localizedSlotNames["two-hand"] then
			return "1"
		elseif checkForDualWield() then
			return "worst"
		else
			return "1"
		end
	elseif currentSlot == ww_localizedSlotNames["finger"] or currentSlot == ww_localizedSlotNames["trinket"] then
		return "worst"
	else
		return "1"
	end
end

function WeightsWatcher.ComputeDifference(compareMethod, compareScore, compareScore2, currentScore)
	if compareMethod == "empty" then
		return currentScore
	elseif compareMethod == "1" then
		return currentScore - (compareScore or 0)
	elseif compareMethod == "2" then
		return currentScore - (compareScore2 or 0)
	elseif compareMethod == "both" then
		return currentScore - ((compareScore or 0) + (compareScore2 or 0))
	elseif compareMethod == "worst" then
		return currentScore - math.min(compareScore or 0, compareScore2 or 0)
	end
end

function WeightsWatcher.ColorizeDifferences(difference)
	if difference then
		if difference < 0 then
			return "%.2f (|cffff0000%+.3f|r)"
		elseif difference > 0 then
			return "%.2f (|cff00ff00%+.3f|r)"
		else
			return "%.2f (%+.3f)"
		end
	else
		return "%.2f"
	end
end

local slotConversion = {
	[ww_localizedSlotNames["head"]] = "HeadSlot",
	[ww_localizedSlotNames["shoulder"]] = "ShoulderSlot",
	[ww_localizedSlotNames["chest"]] = "ChestSlot",
	[ww_localizedSlotNames["wrist"]] = "WristSlot",
	[ww_localizedSlotNames["hands"]] = "HandsSlot",
	[ww_localizedSlotNames["waist"]] = "WaistSlot",
	[ww_localizedSlotNames["legs"]] = "LegsSlot",
	[ww_localizedSlotNames["feet"]] = "FeetSlot",
	[ww_localizedSlotNames["main hand"]] = {"MainHandSlot", "SecondaryHandSlot"},
	[ww_localizedSlotNames["off hand"]] = {"MainHandSlot", "SecondaryHandSlot"},
	[ww_localizedSlotNames["one-hand"]] = {"MainHandSlot", "SecondaryHandSlot"},
	[ww_localizedSlotNames["two-hand"]] = {"MainHandSlot", "SecondaryHandSlot"},
	[ww_localizedSlotNames["relic"]] = "RangedSlot",
	[ww_localizedSlotNames["ranged"]] = "RangedSlot",
	[ww_localizedSlotNames["thrown"]] = "RangedSlot",
	[ww_localizedSlotNames["projectile"]] = "AmmoSlot",
	[ww_localizedSlotNames["neck"]] = "NeckSlot",
	[ww_localizedSlotNames["back"]] = "BackSlot",
	[ww_localizedSlotNames["shirt"]] = "ShirtSlot",
	[ww_localizedSlotNames["tabard"]] = "TabardSlot",
	[ww_localizedSlotNames["finger"]] = {"Finger0Slot", "Finger1Slot"},
	[ww_localizedSlotNames["trinket"]] = {"Trinket0Slot", "Trinket1Slot"},
	[ww_localizedSlotNames["held in off-hand"]] = {"MainHandSlot", "SecondaryHandSlot"},
}

