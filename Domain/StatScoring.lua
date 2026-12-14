local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function WeightsWatcher.bestGemForSocket(socketColor, weightScale, qualityLimit)
	local bestGem, bestWeight, weight = {}, 0
	if not qualityLimit then
		qualityLimit = #(ww_gems["Normal"])
	end

	for gemSource, gems in pairs(ww_gems) do
		if ww_vars.options.gems.sources[gemSource] then
			for gemType, gems in pairs(gems) do
				if ww_vars.options.gems.types[gemType] then
					for quality = qualityLimit, 1, -1 do
						if gems[quality] then
							for gemId, gemStats in pairs(gems[quality]) do
								if (gemType ~= "Jewelcrafter-Only" or not WeightsWatcher.HasProfession or WeightsWatcher.HasProfession("Jewelcrafting")) and WeightsWatcher.matchesSocket(gemStats[1], socketColor) then
									weight = WeightsWatcher.calculateWeight({normalStats = {}}, {gemStats = {{gemStats}}}, weightScale)
									if #(bestGem) == 0 or weight > bestWeight then
										bestGem = {gemId}
										bestWeight = weight
									elseif weight == bestWeight then
										local duplicate = false
										for _, gem in pairs(bestGem) do
											if WeightsWatcher.GemInfo(gem).info[2] == gemStats[2] then
												duplicate = true
												break
											end
										end
										if not duplicate then
											table.insert(bestGem, gemId)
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

	return bestGem, bestWeight
end

local socketColors = {
	["blue"] = {
		["blue"] = true,
		["green"] = true,
		["prismatic"] = true,
		["purple"] = true,
	},
	["red"] = {
		["orange"] = true,
		["prismatic"] = true,
		["purple"] = true,
		["red"] = true,
	},
	["meta"] = {
		["meta"] = true,
	},
	["prismatic"] = {
		["blue"] = true,
		["green"] = true,
		["orange"] = true,
		["prismatic"] = true,
		["purple"] = true,
		["red"] = true,
		["yellow"] = true,
	},
	["yellow"] = {
		["green"] = true,
		["orange"] = true,
		["prismatic"] = true,
		["yellow"] = true,
	},
}

function WeightsWatcher.matchesSocket(gemId, socketColor)
	local gemColor

	if type(gemId) == "number" then
		local gemInfo = WeightsWatcher.GemInfo(gemId)
		if gemInfo then
			gemColor = gemInfo.info[1]
		else
			print(string.format(L["WARN_UNREC_GEMID"], gemId))
			-- TODO: use the getgeminfo api to parse the gem?
			return false
		end
	elseif type(gemId) == "string" then
		gemColor = gemId
	end

	if not socketColors[socketColor] then
		print(string.format(L["WARN_UNREC_SOCKET_COLOR"], socketColor))
		return false
	end

	return socketColors[socketColor][gemColor] == true
end

function WeightsWatcher.calculateWeight(bareItemStats, itemStats, weightsScale)
	local weight = 0

	for stat, value in pairs(bareItemStats.normalStats) do
		weight = weight + WeightsWatcher.getWeight(ww_englishStats[stat], value, weightsScale)
	end
	if itemStats.socketBonusActive and bareItemStats.socketBonusStat then
		for stat, value in pairs(bareItemStats.socketBonusStat) do
			weight = weight + WeightsWatcher.getWeight(stat, value, weightsScale)
		end
	end
	for _, gems in pairs(itemStats.gemStats) do
		local maxWeight = 0
		for _, gemInfo in pairs(gems) do
			local weight = 0
			for stat, value in pairs(gemInfo[3]) do
				weight = weight + WeightsWatcher.getWeight(ww_englishStats[stat], value, weightsScale)
			end
			if maxWeight < weight then
				maxWeight = weight
			end
		end
		weight = weight + maxWeight
	end
	if bareItemStats.useEffects then
		for _, useEffect in pairs(bareItemStats.useEffects) do
			local factor = useEffect.duration / useEffect.cooldown * ww_vars.options.useEffects.uptimeRatio
			for stat, value in pairs(useEffect.stats) do
				weight = weight + WeightsWatcher.getWeight(ww_englishStats[stat], value * factor, weightsScale)
			end
		end
	end
	if bareItemStats.stackingEquipEffects then
		for _, effect in ipairs(bareItemStats.stackingEquipEffects) do
			for trigger in pairs(effect.triggers) do
				if weightsScale.triggers[trigger] then
					weight = weight + WeightsWatcher.getWeight(ww_englishStats[effect.stat], effect.value * effect.numStacks, weightsScale)
					break
				end
			end
		end
	end
	if ww_vars.options.tooltip.normalizeWeights == true then
		local total = 0

		for _, value in pairs(weightsScale) do
			if type(value) == "number" then
				total = total + math.abs(value)
			end
		end
		if total == 0 then
			-- Avoids a divide by zero
			return 0
		end
		weight = weight / total
	end
	return weight
end

function WeightsWatcher.getWeight(stat, value, weightsScale)
	local weight = 0

	if weightsScale[stat] then
		weight = weightsScale[stat] * value
	elseif stat == "all stats" then
		for _, stat in pairs({"agility", "intellect", "spirit", "stamina", "strength"}) do
			weight = weight + WeightsWatcher.getWeight(stat, value, weightsScale)
		end
	elseif stat == "all resistances" then
		for _, school in pairs({"arcane", "fire", "frost", "nature", "shadow"}) do
			weight = weight + WeightsWatcher.getWeight(school .. " resistance", value, weightsScale)
		end
	end

	return weight
end

function WeightsWatcher.getGemStats(...)
	local gemInfo, stat, lastGem
	local statTable = {}
	lastGem = 0
	for _, gems in pairs(...) do
		local innerStatTable = {}
		for _, gemId in pairs(gems) do
			gemInfo = WeightsWatcher.GemInfo(gemId)
			if gemInfo then
				table.insert(innerStatTable, gemInfo.info)
			else
				if gemId ~= "0" then
					print(string.format(L["WARN_UNHAND_GEMID"], gemId))
					-- TODO: use getgeminfo to parse the gem itself?
				end
				-- Ensures gems line up with their sockets
				table.insert(innerStatTable, {"N/A", "None", {}})
			end
		end
		if #(innerStatTable) > 0 then
			table.insert(statTable, innerStatTable)
		end
		lastGem = #(statTable)
	end

	-- Removes extra empty gems
	for i = lastGem + 1, #(statTable) do
		table.remove(statTable)
	end
	return statTable
end

