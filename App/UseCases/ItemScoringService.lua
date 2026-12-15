local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function WeightsWatcher.getWeight(stat, value, scale)
	return Domain.GetStatWeight(stat, value, scale)
end

function WeightsWatcher.calculateWeight(itemFacts, itemState, scale)
	local settings = SettingsRepository.GetOptions() or {}
	return Domain.CalculateItemWeight(itemFacts, itemState, scale, ww_englishStats, {
		normalizeWeights = settings.tooltip and settings.tooltip.normalizeWeights == true,
		useEffects = settings.useEffects,
	})
end

function WeightsWatcher.matchesSocket(gemOrColor, socketColor)
	local color = gemOrColor
	if type(gemOrColor) == "number" then
		local gem = GemCatalog.GetInfo(gemOrColor)
		if not gem or not gem.info then return false, "unknown-gem-id" end
		color = gem.info[1]
	end
	return Domain.MatchesSocketColor(color, socketColor)
end

function WeightsWatcher.getGemStats(...)
	local result, errors = {}, {}
	for _, group in pairs(...) do
		local socket = {}
		for _, gemID in pairs(group) do
			local gem = GemCatalog.GetInfo(gemID)
			if gem and gem.info then
				socket[#socket + 1] = gem.info
			else
				if gemID ~= "0" then errors[#errors + 1] = { code = "unknown-gem-id", value = gemID } end
				socket[#socket + 1] = { "N/A", {}, tonumber(gemID) or gemID }
			end
		end
		if #socket > 0 then result[#result + 1] = socket end
	end
	return result, errors
end

local function sameGemProfile(first, second)
	if first[1] ~= second[1] then return false end
	for stat, value in pairs(first[2] or {}) do if (second[2] or {})[stat] ~= value then return false end end
	for stat, value in pairs(second[2] or {}) do if (first[2] or {})[stat] ~= value then return false end end
	return true
end

function WeightsWatcher.bestGemForSocket(socketColor, weightScale, qualityLimit)
	local best, bestScore = {}, 0
	local savedOptions = SettingsRepository.GetOptions() or {}
	local options = savedOptions.gems or {}
	local sources, types = options.sources or {}, options.types or {}
	local gemsBySource = GemCatalog.GetCatalog() or {}
	if not qualityLimit then qualityLimit = #(gemsBySource.Normal or {}) end
	local topTierOnly=qualityLimit==0
	local firstTier=topTierOnly and GemCatalog.GetMaximumTier() or qualityLimit
	local lastTier=topTierOnly and firstTier or 1
	for source, groups in pairs(gemsBySource) do
		if sources[source] then
			for gemType, qualities in pairs(groups) do
				if types[gemType] then
					local professionAllowed = gemType ~= "Jewelcrafter-Only"
						or not WeightsWatcher.HasProfession or WeightsWatcher.HasProfession("Jewelcrafting")
					if professionAllowed then
						for quality = firstTier, lastTier, -1 do
							for gemID, gemInfo in pairs(qualities[quality] or {}) do
								local matches = WeightsWatcher.matchesSocket(gemInfo[1], socketColor)
								if matches then
									local score = WeightsWatcher.calculateWeight({ normalStats = {} }, { gemStats = { { gemInfo } } }, weightScale)
									if #best == 0 or score > bestScore then
										best, bestScore = { gemID }, score
									elseif score == bestScore then
										local found = false
										for _, oldID in ipairs(best) do
											local oldGem = GemCatalog.GetInfo(oldID)
											if oldGem and sameGemProfile(oldGem.info, gemInfo) then found = true; break end
										end
										if not found then best[#best + 1] = gemID end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return best, bestScore
end
