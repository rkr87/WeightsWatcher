local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local L = ww_gameText
local Client = setmetatable({}, { __index = function(_, key) return WeightsWatcher.Services.client[key] end })

local slotConversion = WeightsWatcher.slotConversion or {}

local function gemDisplayName(gemID)
	local name = Client.GetItemInfo and Client.GetItemInfo(gemID)
	if type(name) == "string" and name ~= "" then return name end
	return Localise("gem.unknown-id", { id = tostring(gemID) })
end

function WeightsWatcher.displayItemStats(tooltip, ttname, sourceMethod, ...)
	if type(tooltip) ~= "table" or type(tooltip.GetItem) ~= "function" or type(tooltip.NumLines) ~= "function" then return end
	local link, bareLink, itemType, stackSize, sockets, gemStats
	local stat, value, str, formatStr
	local compareLink, compareBareLink, compareLink2, compareBareLink2, compareMethod
	local showWeights, showIdealWeights, showIdealGems, showIdealGemStats, showAlternateGems
	local alternateGemsExist = false
	local services = WeightsWatcher.Services
	local settingsService = services and services.settings
	local itemReadModel = services and services.itemReadModel
	if not settingsService or not itemReadModel then return end
	local savedOptions = settingsService.GetOptions()
	if not savedOptions or not savedOptions.tooltip then return end
	local options = savedOptions.tooltip
	local activeWeights = settingsService.GetActiveWeights()
	local weightScales = settingsService.GetWeightScales()

	local firstArg = ...
	local isEquippedTooltip = (sourceMethod == "SetInventoryItem" and firstArg == "player")
		or ttname == "ShoppingTooltip1" or ttname == "ShoppingTooltip2"
	-- A bag tooltip can be an identical copy of an equipped item; do not infer
	-- its location from its link. For link-only tooltips use the client fallback.
	if not isEquippedTooltip and sourceMethod == "SetHyperlink" and Client.IsEquippedItem then
		local _, itemLink = tooltip:GetItem()
		isEquippedTooltip = itemLink and Client.IsEquippedItem(itemLink)
	end
	_, link = tooltip:GetItem()
	if link == nil then
		return
	end

	_, _, _, _, _, itemType, _, stackSize = Client.GetItemInfo(link)
	if (Client.IsEquippableItem(link) and itemType ~= L["Container"] and itemType ~= L["Quiver"]) or (itemType == L["Gem"] and stackSize == 1) or (itemType == L["Consumable"]) or (itemType == L["Recipe"]) then
		bareLink = itemReadModel.SplitItemLink(link)
		local bareItemInfo = itemReadModel.GetBareItemInfo(bareLink)

		showDebugInfo = itemReadModel.GetKeyDetectorResult(options.showDebugInfo)
		showWeights = itemReadModel.GetKeyDetectorResult(options.showWeights)
		showIdealWeights = itemReadModel.GetKeyDetectorResult(options.showIdealWeights)
		showIdealGems = itemReadModel.GetKeyDetectorResult(options.showIdealGems)
		showIdealGemStats = itemReadModel.GetKeyDetectorResult(options.showIdealGemStats)
		showAlternateGems = itemReadModel.GetKeyDetectorResult(options.showAlternateGems)

		if ttname ~= "ShoppingTooltip1" and ttname ~= "ShoppingTooltip2" and options.showDifferences then
			local currentSlot, compareSlot, compareSlot2, currentSubslot, compareSubslot, compareSubslot2
			currentSlot = bareItemInfo.nonStats["slot"]
			if currentSlot and currentSlot ~= 0 then
				currentSubslot = itemReadModel.GetBareItemInfo(bareLink).nonStats["subslot"]
				local compareSlots = slotConversion[currentSlot]
				if type(compareSlots) == "string" then
					compareLink = Client.GetInventoryItemLink("player", WeightsWatcher.slotList[compareSlots])
				else
					compareLink = Client.GetInventoryItemLink("player", WeightsWatcher.slotList[compareSlots[1]])
					compareLink2 = Client.GetInventoryItemLink("player", WeightsWatcher.slotList[compareSlots[2]])
				end
				if compareLink then
					compareBareLink = itemReadModel.SplitItemLink(compareLink)
					compareSlot = itemReadModel.GetBareItemInfo(compareBareLink).nonStats["slot"]
					compareSubslot = itemReadModel.GetBareItemInfo(compareBareLink).nonStats["subslot"]
				end
				if compareLink2 then
					compareBareLink2 = itemReadModel.SplitItemLink(compareLink2)
					compareSlot2 = itemReadModel.GetBareItemInfo(compareBareLink2).nonStats["slot"]
					compareSubslot2 = itemReadModel.GetBareItemInfo(compareBareLink2).nonStats["subslot"]
				end
				compareMethod = WeightsWatcher.DetermineCompareMethod(currentSlot, compareSlot, compareSlot2, currentSubslot, compareSubslot, compareSubslot2)
			end
		end

		local start, ttleft, origTextL, textL
		local numUnweightedEffects = 0
		-- Skip item name and "currently equipped"
		local firstHiddenLine = WeightsWatcherHiddenTooltipTextLeft1
		if firstHiddenLine and firstHiddenLine.GetText and firstHiddenLine:GetText() == CURRENTLY_EQUIPPED then
			start = 3
		else
			start = 2
		end

		for i = start, tooltip:NumLines() do
			ttleft = getglobal(ttname .. "TextLeft" .. i)
			origTextL = ttleft:GetText()
			textL = WeightsWatcher.preprocess(origTextL:lower())
			if rawget(ww_unparsed_lines, textL) then
				if showDebugInfo then
					ttleft:SetText(string.format("%s |cffff00ff(U)|r", string.gsub(origTextL, "(.)([\r\n]\+)", "%1 |cffff00ff(U)|r%2")))
				else
					ttleft:SetText(string.format("%s |cffff0000*|r", string.gsub(origTextL, "(.)([\r\n]\+)", "%1 |cffff0000*|r%2")))
				end
				numUnweightedEffects = numUnweightedEffects + 1
			elseif rawget(ww_ignored_lines, textL) then
				if showDebugInfo then
					ttleft:SetText(string.format("%s |cffffff00(I)|r", string.gsub(origTextL, "(.)([\r\n]\+)", "%1 |cffffff00(I)|r%2")))
				end
			elseif rawget(ww_temp_ignored_lines, textL) then
				if showDebugInfo then
					ttleft:SetText(string.format("%s |cffffff00(TI)|r", string.gsub(origTextL, "(.)([\r\n]\+)", "%1 |cffffff00(TI)|r%2")))
				end
			elseif rawget(ww_unweighted_lines, textL) then
				ttleft:SetText(string.format("%s |cffff0000*|r", string.gsub(origTextL, "(.)([\r\n]\+)", "%1 |cffff0000*|r%2")))
				numUnweightedEffects = numUnweightedEffects + 1
			end
		end
		if showDebugInfo then
			for name, value in pairs(bareItemInfo.nonStats) do
				if value == true then
					tooltip:AddLine(name)
				else
					if name == "slot" or name == "subslot" then
						tooltip:AddDoubleLine(name, ww_slotDisplayNames[ww_englishSlotNames[value]])
					else
						tooltip:AddDoubleLine(name, value)
					end
				end
			end
			for name, value in pairs(bareItemInfo.normalStats) do
				tooltip:AddDoubleLine(ww_statDisplayNames[name], value)
			end
			if #(bareItemInfo.useEffects) > 0 then
				tooltip:AddLine(L["Use effects:"])
				for _, useEffect in pairs(bareItemInfo.useEffects) do
					tooltip:AddLine(string.format(L["DURATION_COOLDOWN_FORMAT"], useEffect.duration, useEffect.cooldown))
					tooltip:AddLine(string.format(L["INDENTED_STRING_FORMAT"], Localise("tooltip.stats-label")))
					for stat, value in pairs(useEffect.stats) do
						tooltip:AddDoubleLine(string.format(L["DOUBLY_INDENTED_STRING_FORMAT"], ww_statDisplayNames[stat]), value)
					end
				end
			end
			if #(bareItemInfo.stackingEquipEffects) > 0 then
				tooltip:AddLine(L["Stacking equip effects:"])
				for _, effect in pairs(bareItemInfo.stackingEquipEffects) do
					tooltip:AddDoubleLine(string.format(L["EFFECT_STAT_FORMAT"], effect.value, ww_statDisplayNames[effect.stat]), string.format(L["EFFECT_STACKS_FORMAT"], effect.numStacks))
					for trigger in pairs(effect.triggers) do
						tooltip:AddLine(string.format(L["TRIGGER_FORMAT"], ww_triggerDisplayNames[trigger]))
					end
				end
			end

			local itemInfo = itemReadModel.GetItemInfo(link)

			if #(bareItemInfo.sockets) > 0 then
				tooltip:AddLine(L["Sockets:"])
				for _, stat in pairs(bareItemInfo.sockets) do
					tooltip:AddLine(string.format(L["INDENTED_STRING_FORMAT"], ww_socketColorDisplayNames[stat]))
				end
				if bareItemInfo.socketBonusStat then
					if itemInfo.socketBonusActive then
						tooltip:AddDoubleLine(L["Socket Bonus:"], L["Active"])
					else
						tooltip:AddDoubleLine(L["Socket Bonus:"], L["Inactive"])
					end
					for name, value in pairs(bareItemInfo.socketBonusStat) do
						tooltip:AddDoubleLine(string.format(L["INDENTED_STRING_FORMAT"], ww_statDisplayNames[name]), value)
					end
				end
				if #(itemInfo.gemStats) > 0 then
					tooltip:AddLine(L["Gem Stats:"])
					for _, gems in pairs(itemInfo.gemStats) do
						for _, gem in ipairs(gems) do
							tooltip:AddLine(string.format(L["GEM_NAME_COLOR_FORMAT"], gemDisplayName(gem[3]), ww_gemColorDisplayNames[gem[1]]))
							for stat, value in pairs(gem[2]) do
								tooltip:AddDoubleLine(string.format(L["DOUBLY_INDENTED_STRING_FORMAT"], ww_statDisplayNames[stat]), value)
							end
						end
					end
				end
			end
		end

		if WeightsWatcher.BestSetTooltipEntries then
			local setNames, seen = {}, {}
			for _, result in ipairs(WeightsWatcher.BestSetTooltipEntries(link)) do
				local name = WeightsWatcher.FormatProfileName(result.class, result.name)
				if name then name = name:gsub("^%s+", "") end
				if name and name ~= "" and not seen[name] then
					seen[name] = true
					setNames[#setNames + 1] = name
				end
			end
			if #setNames > 0 then
				tooltip:AddLine(Localise("results.tooltip.recommended-set", { sets = table.concat(setNames, ", ") }), 0.3, 1, 0.3)
			end
		end

		if showWeights then
			for _, class in ipairs(activeWeights) do
				if weightScales[class] then
					for _, weight in pairs(activeWeights[class]) do
						local profileSettings = WeightsWatcher.Services and WeightsWatcher.Services.settings and WeightsWatcher.Services.settings:GetProfileDisplaySettings(class, weight)
						if weightScales[class][weight] and (not profileSettings or profileSettings.showInTooltips) then
							local currentScore = itemReadModel.GetWeightScore(class, weight, link)
							local compareScore, compareScore2, compareBareScore, compareBareScore2
							str = weight
							if compareLink then
								compareScore = itemReadModel.GetWeightScore(class, weight, compareLink)
								if showIdealWeights and #(bareItemInfo.sockets) == 0 then
									compareBareScore = itemReadModel.GetIdealItemState(class, weight, compareBareLink).score
									if compareScore < compareBareScore then
										compareScore = compareBareScore
									end
								end
							end
							if compareLink2 then
								compareScore2 = itemReadModel.GetWeightScore(class, weight, compareLink2)
								if showIdealWeights and #(bareItemInfo.sockets) == 0 then
									compareBareScore2 = itemReadModel.GetIdealItemState(class, weight, compareBareLink2).score
									if compareScore2 < compareBareScore2 then
										compareScore2 = compareBareScore2
									end
								end
							end
							local _, _, _, _, _, _, _, _, equipLoc = Client.GetItemInfo(link)
							local isPair = equipLoc == "INVTYPE_FINGER" or equipLoc == "INVTYPE_TRINKET"
							local function displayComparison(label, includeEnchant)
								local scale = weightScales[class][weight]
								local actual = currentScore
								local first, second = compareScore, compareScore2
								if includeEnchant and WeightsWatcher.EnchantWeight then
									actual = actual + WeightsWatcher.EnchantWeight(link, scale)
									if compareLink then first = (first or 0) + WeightsWatcher.EnchantWeight(compareLink, scale) end
									if compareLink2 then second = (second or 0) + WeightsWatcher.EnchantWeight(compareLink2, scale) end
								end
								local comparisons = {}
								if compareMethod then
									if isPair then
										comparisons[1] = actual - (first or 0)
										comparisons[2] = actual - (second or 0)
									else
										local delta = WeightsWatcher.ComputeDifference(compareMethod, first, second, actual)
										if delta then comparisons[1] = delta end
									end
								end
								local swaps, warnings
								if compareMethod and not isEquippedTooltip and WeightsWatcher.SetSwapDeltas then
									local requested
									if isPair then
										requested = equipLoc == "INVTYPE_FINGER" and {11, 12} or {13, 14}
									elseif equipLoc == "INVTYPE_WEAPON" then
										requested = {(compareMethod == "worst" and (second or 0) < (first or 0)) and 17 or 16}
									elseif equipLoc == "INVTYPE_WEAPONOFFHAND" or equipLoc == "INVTYPE_SHIELD" or equipLoc == "INVTYPE_HOLDABLE" then
										requested = {17}
									else
										local slotMap = {INVTYPE_HEAD=1,INVTYPE_NECK=2,INVTYPE_SHOULDER=3,INVTYPE_CHEST=5,INVTYPE_ROBE=5,INVTYPE_WAIST=6,INVTYPE_LEGS=7,INVTYPE_FEET=8,INVTYPE_WRIST=9,INVTYPE_HAND=10,INVTYPE_CLOAK=15,INVTYPE_WEAPONMAINHAND=16,INVTYPE_2HWEAPON=16,INVTYPE_RANGED=18,INVTYPE_RANGEDRIGHT=18,INVTYPE_THROWN=18,INVTYPE_RELIC=18}
										if slotMap[equipLoc] then requested = {slotMap[equipLoc]} end
									end
									if requested then swaps, warnings = WeightsWatcher.SetSwapDeltas(link, class, weight, requested, includeEnchant, true) end
								end
								tooltip:AddDoubleLine(label, WeightsWatcher.FormatComparison(actual, comparisons, swaps))
								if includeEnchant and warnings then for _, warning in ipairs(warnings) do tooltip:AddLine("  "..warning, 1, 0.35, 0.2) end end
							end
							displayComparison(str, false)
							local firstRelevant = isPair or compareMethod == "1" or compareMethod == "both" or compareMethod == "worst"
							local secondRelevant = isPair or compareMethod == "2" or compareMethod == "both" or compareMethod == "worst"
							if WeightsWatcher.HasPermanentEnchant and (WeightsWatcher.HasPermanentEnchant(link) or (firstRelevant and WeightsWatcher.HasPermanentEnchant(compareLink)) or (secondRelevant and WeightsWatcher.HasPermanentEnchant(compareLink2))) then
								displayComparison("  " .. Localise("tooltip.total-with-enchants"), true)
							end
							if #(bareItemInfo.sockets) > 0 and showIdealWeights then
								local currentScore = itemReadModel.GetIdealItemState(class, weight, bareLink).score
								local compareScore, compareScore2
								if compareBareLink then
									compareScore = itemReadModel.GetIdealItemState(class, weight, compareBareLink).score
								end
								if compareBareLink2 then
									compareScore2 = itemReadModel.GetIdealItemState(class, weight, compareBareLink2).score
								end
								compareScore = WeightsWatcher.ComputeDifference(compareMethod, compareScore, compareScore2, currentScore)
								tooltip:AddDoubleLine(L["  Ideally-gemmed:"], string.format(WeightsWatcher.ColorizeDifferences(compareScore), currentScore, compareScore))
								if showIdealGems then
									gemStats = itemReadModel.GetIdealItemState(class, weight, bareLink).gemStats
									for _, gems in ipairs(gemStats) do
										for i, gem in ipairs(gems) do
											if #(gems) > 1 then
												tooltip:AddDoubleLine(string.format(L["MULTIPLE_GEM_FORMAT"], i, #(gems), gemDisplayName(gem[3]), ww_gemColorDisplayNames[gem[1]]), " ")
												alternateGemsExist = true
											else
												tooltip:AddDoubleLine(string.format(L["SINGLE_GEM_FORMAT"], gemDisplayName(gem[3]), ww_gemColorDisplayNames[gem[1]]), " ")
											end
											if showIdealGemStats then
												for stat, value in pairs(gem[2]) do
													tooltip:AddDoubleLine(string.format(L["TREBLY_INDENTED_STRING_FORMAT"], ww_statDisplayNames[stat]), value)
												end
											end
											if not showAlternateGems then
												break
											end
										end
									end
								end
							end
						end
					end
				end
			end
		end

		if numUnweightedEffects > 0 then
			tooltip:AddLine(string.format(L["UNWEIGHTED_HINT"], numUnweightedEffects))
		end

		if not options.hideHints then
			if showWeights then
				if not options.hideHints and #(bareItemInfo.sockets) > 0 then
					if not showIdealWeights then
						if options.showIdealWeights ~= "Never" then
							tooltip:AddLine(string.format(L["IDEAL_WTS_HINT"], options.showIdealWeights))
						end
					elseif not showIdealGems then
						if options.showIdealGems ~= "Never" then
							tooltip:AddLine(string.format(L["IDEAL_GEMS_HINT"], options.showIdealGems))
						end
					else
						if not showIdealGemStats then
							if options.showIdealGemStats ~= "Never" then
								tooltip:AddLine(string.format(L["IDEAL_GEM_STATS_HINT"], options.showIdealGemStats))
							end
						end
						if not showAlternateGems and alternateGemsExist then
							if options.showAlternateGems ~= "Never" then
								tooltip:AddLine(string.format(L["IDEAL_ALT_GEMS_HINT"], options.showAlternateGems))
							end
						end
					end
				end
			elseif options.showWeights ~= "Never" then
				tooltip:AddLine(string.format(L["WTS_HINT"], options.showWeights))
			end
			if not showDebugInfo then
				if options.showDebugInfo ~= "Never" then
					tooltip:AddLine(string.format(L["DEBUG_HINT"], options.showDebugInfo))
				end
			end
		end

		-- The client can leave tooltip text rows non-wrapping, which clips long
		-- native item descriptions (for example, long "Use:" effects). Re-enable
		-- wrapping for the complete item tooltip, not just lines added by us.
		if type(ttname) == "string" and type(getglobal) == "function" then
			for line = 1, tooltip:NumLines() do
				local text = getglobal(ttname .. "TextLeft" .. line)
				if text and text.SetWordWrap then text:SetWordWrap(true) end
			end
		end

		tooltip:Show()
	end
end

