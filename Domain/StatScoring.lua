local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

Domain = Domain or {}

local socketCompatibility = {
	blue = { blue = true, green = true, prismatic = true, purple = true },
	red = { orange = true, prismatic = true, purple = true, red = true },
	meta = { meta = true },
	prismatic = { blue = true, green = true, orange = true, prismatic = true, purple = true, red = true, yellow = true },
	yellow = { green = true, orange = true, prismatic = true, yellow = true },
}

function Domain.MatchesSocketColor(gemColor, socketColor)
	local compatible = socketCompatibility[socketColor]
	if not compatible then return false, "unknown-socket-color" end
	if type(gemColor) ~= "string" then return false, "unknown-gem-color" end
	return compatible[gemColor] == true
end

function Domain.GetStatWeight(stat, value, scale)
	scale = scale or {}
	if scale[stat] then return scale[stat] * value end
	if stat == "all stats" then
		local total = 0
		for _, name in ipairs({ "agility", "intellect", "spirit", "stamina", "strength" }) do
			total = total + Domain.GetStatWeight(name, value, scale)
		end
		return total
	end
	if stat == "all resistances" then
		local total = 0
		for _, school in ipairs({ "arcane", "fire", "frost", "nature", "shadow" }) do
			total = total + Domain.GetStatWeight(school .. " resistance", value, scale)
		end
		return total
	end
	return 0
end

function Domain.CalculateItemWeight(itemFacts, itemState, scale, statNames, options)
	local total = 0
	itemFacts, itemState, scale = itemFacts or {}, itemState or {}, scale or {}
	statNames, options = statNames or {}, options or {}
	local function weight(stats, multiplier, translateNames)
		for stat, value in pairs(stats or {}) do
			local name = translateNames == false and stat or (statNames[stat] or stat)
			total = total + Domain.GetStatWeight(name, value * (multiplier or 1), scale)
		end
	end

	weight(itemFacts.normalStats)
	if itemState.socketBonusActive then weight(itemFacts.socketBonusStat, 1, false) end
	for _, socketGems in pairs(itemState.gemStats or {}) do
		local best = 0
		for _, gem in pairs(socketGems) do
			local before = total
			weight(gem[2])
			local score = total - before
			total = before
			if score > best then best = score end
		end
		total = total + best
	end
	for _, effect in pairs(itemFacts.useEffects or {}) do
		local cooldown = effect.cooldown or 0
		local uptime = options.useEffects and options.useEffects.uptimeRatio or 0
		local factor = cooldown > 0 and (effect.duration or 0) / cooldown * uptime or 0
		weight(effect.stats, factor)
	end
	for _, effect in ipairs(itemFacts.stackingEquipEffects or {}) do
		for trigger in pairs(effect.triggers or {}) do
			if scale.triggers and scale.triggers[trigger] then
				weight({ [effect.stat] = effect.value * effect.numStacks })
				break
			end
		end
	end
	if options.normalizeWeights == true then
		local divisor = 0
		for _, value in pairs(scale) do
			if type(value) == "number" then divisor = divisor + math.abs(value) end
		end
		if divisor == 0 then return 0 end
		total = total / divisor
	end
	return total
end
