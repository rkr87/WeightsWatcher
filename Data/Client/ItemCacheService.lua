local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

ItemCacheService = ItemCacheService or {}
local ports

local function gemOptions()
	return ports.GetGemOptions() or {}
end

function ItemCacheService.SplitItemLink(link)
	local _, itemId, _, gemId1, gemId2, gemId3, gemId4, suffixId, uniqueId, linkLevel = strsplit(":", link)
	-- Strip color codes
	linkLevel = strsplit("|", linkLevel)
	local bareLink = strjoin(":", "item", itemId, "0:0:0:0:0", suffixId, uniqueId, linkLevel)

	return bareLink, {{gemId1}, {gemId2}, {gemId3}, {gemId4}}
end

-- Compatibility alias; numeric stat-map behavior is a pure Domain concern.
ww_normalStatsMetatable = Domain.StatTableMetatable

ww_bareItemCacheMetatable = {
	__index = function(tbl, key)
		tbl[key] = ports.ReadItemStats(key)
		return tbl[key]
	end,
}

ww_itemCacheMetatable = {
	__index = function(tbl, key)
		local gemStats, socketBonusActive
		local bareLink, gems = ItemCacheService.SplitItemLink(key)
		local sockets = ww_bareItemCache[bareLink].sockets

		gemStats = ports.GetGemStats(gems)

		-- Removes gems in crafted sockets from consideration
		for i = #(sockets) + 1, #(gemStats) do
			table.remove(gemStats)
		end

		if #(sockets) > 0 then
			socketBonusActive = true
			for i = 1, #(sockets) do
				if not gemStats[i] or not ports.MatchesSocket(gemStats[i][1][1], ports.SocketColors[sockets[i]]) then
					socketBonusActive = false
					break
				end
			end
		else
			socketBonusActive = false
		end

		tbl[key] = {
			socketBonusActive = socketBonusActive,
			gemStats = gemStats
		}

		return tbl[key]
	end,
}

ww_weightCacheWeightMetatable = {
	__index = function(tbl, key)
		tbl[key] = ports.CalculateWeight(ww_bareItemCache[ItemCacheService.SplitItemLink(key)], ww_itemCache[key], tbl.weight)
		return tbl[key]
	end,
}

ww_weightCacheClassMetatable = {
	__index = function(tbl, key)
		tbl[key] = setmetatable({}, ww_weightCacheWeightMetatable)
		tbl[key].weight = tbl.class[key]
		return tbl[key]
	end,
}

ww_weightCacheMetatable = {
	__index = function(tbl, key)
		tbl[key] = setmetatable({}, ww_weightCacheClassMetatable)
		tbl[key].class = ports.GetWeightScales()[key]
		return tbl[key]
	end,
}

ww_weightIdealCacheWeightMetatable = {
	__index = function(tbl, key)
		if key == "bestGems" then
			local bestGems = {}

			bestGems.red, bestGems.redScore = ports.BestGemForSocket("red", tbl.weight, gemOptions().qualityLimit)
			bestGems.yellow, bestGems.yellowScore = ports.BestGemForSocket("yellow", tbl.weight, gemOptions().qualityLimit)
			bestGems.blue, bestGems.blueScore = ports.BestGemForSocket("blue", tbl.weight, gemOptions().qualityLimit)
			bestGems.meta, bestGems.metaScore = ports.BestGemForSocket("meta", tbl.weight, gemOptions().qualityLimit)

			bestGems.overall = bestGems.red
			bestGems.overallScore = bestGems.redScore
			if bestGems.overallScore < bestGems.blueScore then
				bestGems.overall = bestGems.blue
				bestGems.overallScore = bestGems.blueScore
			end
			if bestGems.overallScore < bestGems.yellowScore then
				bestGems.overall = bestGems.yellow
				bestGems.overallScore = bestGems.yellowScore
			end
			tbl.bestGems = bestGems

			return bestGems
		end

		local itemStats = ww_bareItemCache[key]
		local socketBonusActive = true
		local socketBonusWeight = ports.CalculateWeight({normalStats = {}, socketBonusStat = itemStats.socketBonusStat}, {socketBonusActive = socketBonusActive, gemStats = {}}, tbl.weight)
		local breakSocketColors = gemOptions().breakSocketColors or (not gemOptions().neverBreakSocketColors and socketBonusWeight <= 0)
		local bestGems, bestGemsIgnoreSocket = {}, {}
		local gemScore, gemScoreIgnoreSocket = socketBonusWeight, 0
		for _, color in pairs(itemStats.sockets) do
			color = ports.SocketColors[color]
			table.insert(bestGems, tbl.bestGems[color])
			gemScore = gemScore + tbl.bestGems[color .. "Score"]
			if breakSocketColors and color ~= "meta" then
				table.insert(bestGemsIgnoreSocket, tbl.bestGems.overall)
				gemScoreIgnoreSocket = gemScoreIgnoreSocket + tbl.bestGems.overallScore
			end
		end
		gemStats = ports.GetGemStats(bestGems)
		if breakSocketColors then
			if gemScore < gemScoreIgnoreSocket then
				socketBonusActive = false
				gemScore = gemScoreIgnoreSocket
				gemStats = ports.GetGemStats(bestGemsIgnoreSocket)
			end
		end

		tbl[key] = {
			gemStats = gemStats,
			socketBonusActive = socketBonusActive,
			bestGems = tbl.bestGems,
			score = ports.CalculateWeight(itemStats, {socketBonusActive = socketBonusActive, gemStats = gemStats}, tbl.weight),
		}
		return tbl[key]
	end,
}

ww_weightIdealCacheClassMetatable = {
	__index = function(tbl, key)
		tbl[key] = setmetatable({}, ww_weightIdealCacheWeightMetatable)
		tbl[key].weight = tbl.class[key]
		return tbl[key]
	end,
}

ww_weightIdealCacheMetatable = {
	__index = function(tbl, key)
		tbl[key] = setmetatable({}, ww_weightIdealCacheClassMetatable)
		tbl[key].class = ports.GetWeightScales()[key]
		return tbl[key]
	end,
}

function ItemCacheService.Initialize(dependencies)
	if type(dependencies) ~= "table" then return false, "item-cache-dependencies-missing" end
	for _, name in ipairs({ "ReadItemStats", "GetGemStats", "MatchesSocket", "CalculateWeight", "BestGemForSocket", "GetWeightScales", "GetGemOptions" }) do
		if type(dependencies[name]) ~= "function" then return false, "item-cache-dependency-missing" end
	end
	if type(dependencies.SocketColors) ~= "table" then return false, "item-cache-socket-colors-missing" end
	ports = dependencies
	ww_bareItemCache = setmetatable({}, ww_bareItemCacheMetatable)
	ww_itemCache = setmetatable({}, ww_itemCacheMetatable)
	ww_weightCache = setmetatable({}, ww_weightCacheMetatable)
	ww_weightIdealCache = setmetatable({}, ww_weightIdealCacheMetatable)
	return true
end

