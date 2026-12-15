local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

WeightRules = WeightRules or {}

function WeightRules.ParseNumber(text)
	if type(text) ~= "string" then return nil, "weight-not-text" end
	local value = tonumber(text)
	if not value or value ~= value or value == math.huge or value == -math.huge then
		return nil, "weight-not-finite-number"
	end
	return value
end
