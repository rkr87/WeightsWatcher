local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

ItemReadModel = ItemReadModel or {}

function ItemReadModel.SplitItemLink(link)
	return ItemCacheService.SplitItemLink(link)
end

function ItemReadModel.GetBareItemInfo(link)
	return ww_bareItemCache[link]
end

function ItemReadModel.GetItemInfo(link)
	return ww_itemCache[link]
end

function ItemReadModel.GetWeightScore(class, profile, link)
	return ww_weightCache[class][profile][link]
end

function ItemReadModel.GetIdealItemState(class, profile, bareLink)
	return ww_weightIdealCache[class][profile][bareLink]
end

function ItemReadModel.ResetScoreCaches()
	if ww_weightCacheMetatable then ww_weightCache = setmetatable({}, ww_weightCacheMetatable) end
	if ww_weightIdealCacheMetatable then ww_weightIdealCache = setmetatable({}, ww_weightIdealCacheMetatable) end
end

function ItemReadModel.GetKeyDetectorResult(key)
	local detector = ww_keyDetectors and ww_keyDetectors[key]
	if type(detector) ~= "function" then return false end
	return detector()
end
