local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

if GetLocale() ~= "enUS" then
	return
end

local function socketBonuses(text, section)
	local stat = WeightsWatcher.singleStat(text, section)
	if stat and stat.stats then
		return {socketBonusStat = stat.stats}
	end
end

ww_socketBonuses = {{"^socket bonus: "}, {}, {}, {}, {"^socket bonus: "}, socketBonuses, "socketBonus"}
