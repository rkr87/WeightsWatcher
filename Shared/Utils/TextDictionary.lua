local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

ww_gameText = ww_gameText or setmetatable({}, {
	__index = function(_, key) return key end,
})
