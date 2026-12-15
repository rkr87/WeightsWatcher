local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

local function parseLineUnchecked(textL, textR, link)
	for _, regex in ipairs(ww_IgnoredLines) do
		if string.find(textL, regex) then
			ww_ignored_lines[textL][regex] = true
			return
		end
	end
	for _, regex in ipairs(ww_TempIgnoredLines) do
		if string.find(textL, regex) then
			ww_temp_ignored_lines[textL][regex] = true
			return
		end
	end
	for _, regex in ipairs(ww_ItemInfoLines) do
		if string.find(textL, regex) then
			return {info = {[textL] = true}}
		end
	end
	for _, regex in ipairs(ww_DoubleSlotLines) do
		if string.find(textL, regex) then
			local nonStats = {}
			nonStats["slot"] = textL
			nonStats["subslot"] = textR
			return {info = nonStats}
		end
	end
	for _, regex in ipairs(ww_SingleSlotLines) do
		if string.find(textL, regex) then
			return {info = {["slot"] = textL}}
		end
	end
	local stats = WeightsWatcher.damageRange(textL, textR)
	if stats then
		return {stats = stats}
	end

	for _, args in ipairs(ww_EffectHandlers) do
		local stats = WeightsWatcher.handleEffects(textL, unpack(args))
		if stats then
			if stats == true then
				return
			end
			return stats
		end
	end

	for _, regex in ipairs(ww_UnweightedLines) do
		if string.find(textL, regex) then
			ww_unweighted_lines[textL][regex] = true
			return
		end
	end

	ww_unparsed_lines[textL][link] = true
end

function WeightsWatcher.parseLine(textL, textR, link)
	if type(textL) ~= "string" then return nil, "tooltip-line-not-text" end
	if textR ~= nil and type(textR) ~= "string" then return nil, "tooltip-right-line-not-text" end
	if type(link) ~= "string" or link == "" then return nil, "item-link-not-text" end
	local stats = parseLineUnchecked(textL, textR, link)

	if not stats then
		return
	end

	if stats.stats then
		for stat, value in pairs(stats.stats) do
			if not ww_statDisplayNames[stat] and not ww_ignoredInvalidStats[ww_englishStats[stat]] then
				return
			end
		end
	end
	if stats.info then
		for name, value in pairs(stats.info) do
			if (name == "slot" or name == "subslot") and not ww_slotDisplayNames[ww_englishSlotNames[value]] then
				return
			end
		end
	end
	if stats.socket then
		if not ww_socketColorDisplayNames[stats.socket] then
			return
		end
	end
	if stats.socketBonusStat then
		for stat, value in pairs(stats.socketBonusStat) do
			if not ww_statDisplayNames[stat] and not ww_ignoredInvalidStats[ww_englishStats[stat]] then
				return
			end
		end
	end
	if stats.useEffect then
		for stat, value in pairs(stats.useEffect.stats) do
			if not ww_statDisplayNames[stat] and not ww_ignoredInvalidStats[ww_englishStats[stat]] then
				return
			end
		end
	end
	if stats.stackingEquipEffects then
		for i, effect in ipairs(stats.stackingEquipEffects) do
			if not ww_statDisplayNames[effect.stat] and not ww_ignoredInvalidStats[ww_englishStats[effect.stat]] then
				return
			end
		end
	end

	return stats
end

local function rangedConversions()
	return {
		[ww_localizedStats["melee dps"]] = ww_localizedStats["ranged dps"],
		[ww_localizedStats["average melee weapon damage"]] = ww_localizedStats["average ranged weapon damage"],
		[ww_localizedStats["maximum melee weapon damage"]] = ww_localizedStats["maximum ranged weapon damage"],
		[ww_localizedStats["melee weapon speed"]] = ww_localizedStats["ranged weapon speed"],
	}
end

function WeightsWatcher.getItemStats(link)
	if type(link) ~= "string" or link == "" then return nil, "item-link-not-text" end
	local textL, textR, pattern, func, start
	local normalStats, nonStats, socketList, socketBonusStat, useEffects, stackingEquipEffects = WeightsWatcher.newStatTable(), {}, {}, WeightsWatcher.newStatTable(), {}, {}

	-- Populate hidden tooltip
	WeightsWatcherHiddenTooltip:ClearLines()
	WeightsWatcherHiddenTooltip:SetHyperlink(link)

	-- Skip item name and "currently equipped"
	local firstLeft = WeightsWatcherHiddenTooltipTextLeft1
	if firstLeft and firstLeft.GetText and firstLeft:GetText() == CURRENTLY_EQUIPPED then
		start = 3
	else
		start = 2
	end

	for i = start, WeightsWatcherHiddenTooltip:NumLines() do
		local leftFrame = getglobal("WeightsWatcherHiddenTooltipTextLeft" .. i)
		local rawTextL = leftFrame and leftFrame.GetText and leftFrame:GetText()
		if type(rawTextL) == "string" then
			textL = WeightsWatcher.preprocess(rawTextL:lower())
			local rightFrame = getglobal("WeightsWatcherHiddenTooltipTextRight" .. i)
			local rawTextR = rightFrame and rightFrame.GetText and rightFrame:GetText()
			textR = type(rawTextR) == "string" and rawTextR:lower() or nil
			local stats = WeightsWatcher.parseLine(textL, textR, link)
			if stats then
				if stats.stats then normalStats = normalStats + stats.stats end
				if stats.info then
					for name, value in pairs(stats.info) do nonStats[name] = value end
				end
				if stats.socket then table.insert(socketList, stats.socket) end
				if stats.socketBonusStat then socketBonusStat = socketBonusStat + stats.socketBonusStat end
				if stats.useEffect then table.insert(useEffects, stats.useEffect) end
				if stats.stackingEquipEffects then
					for _, effect in ipairs(stats.stackingEquipEffects) do table.insert(stackingEquipEffects, effect) end
				end
			end
		end
	end

	if nonStats["slot"] == ww_localizedSlotNames["ranged"] or nonStats["slot"] == ww_localizedSlotNames["thrown"] or nonStats["slot"] == ww_localizedSlotNames["projectile"] then
		for k, v in pairs(rangedConversions()) do
			normalStats[v] = rawget(normalStats, k)
			normalStats[k] = nil
		end
	end

	return {
		normalStats = normalStats,
		nonStats = nonStats,
		sockets = socketList,
		socketBonusStat = socketBonusStat,
		useEffects = useEffects,
		stackingEquipEffects = stackingEquipEffects,
	}
end

function WeightsWatcher.preprocess(text)
	for _, regex in ipairs(ww_Preprocess) do
		local pattern, replacement = unpack(regex)
		if string.find(text, pattern) then
			text = string.gsub(text, pattern, replacement)
		end
	end

	return text
end
