local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

Domain = Domain or {}
local statNames = {
	hit = "hit rating", spellhit = "spell hit rating", rangedhit = "ranged hit rating",
	expertise = "expertise rating", arp = "armor penetration rating", defense = "defense rating",
}

function Domain.ScoreSet(set, caps, scale, priority, normalize)
	local raw, totals = 0, {}
	for _, item in pairs(set or {}) do
		if item then
			raw = raw + (item.score or 0)
			for key, name in pairs(statNames) do
				totals[key] = (totals[key] or 0) + ((item.stats and item.stats[name]) or 0)
			end
		end
	end

	local norm = 1
	if normalize then
		norm = 0
		for _, value in pairs(scale or {}) do
			if type(value) == "number" then norm = norm + math.abs(value) end
		end
		if norm == 0 then norm = 1 end
	end

	for key, cap in pairs(caps or {}) do
		if cap > 0 then
			local amount = totals[key] or 0
			local weight = math.max(0, (scale or {})[statNames[key]] or 0)
			if key == "spellhit" or key == "rangedhit" then
				local common = totals.hit or 0
				local combined = amount + common
				if combined > 0 then
					weight = (amount * weight + common * math.max(0, scale[statNames.hit] or 0)) / combined
				end
				amount = combined
			end
			raw = raw - math.max(0, amount - cap) * weight / norm
			raw = raw - math.max(0, cap - amount) * weight * (priority or 0) / norm
		end
	end

	totals.spellhit = (totals.spellhit or 0) + (totals.hit or 0)
	totals.rangedhit = (totals.rangedhit or 0) + (totals.hit or 0)
	return raw, totals
end
