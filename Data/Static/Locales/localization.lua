local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

local metatable = {
	__index = function(tbl, key)
-- 		error("Localized string not found: " .. tostring(key))
		return key
	end
}

ww_localization = setmetatable({}, metatable)
