local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
if type(ns) ~= "table" then ns = {} end
if getmetatable(ns) == nil then
	setmetatable(ns, { __index = _G })
end
_G.WeightsWatcherPrivate = ns
setfenv(1, ns)

ADDON_NAME = addonName or "WeightsWatcher"
