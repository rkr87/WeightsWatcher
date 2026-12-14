local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
if type(ns) ~= "table" then ns = {} end
if getmetatable(ns) == nil then setmetatable(ns, { __index = _G }) end
_G.WeightsWatcherPrivate = ns
setfenv(1, ns)

if type(_G.WeightsWatcher) ~= "table" then _G.WeightsWatcher = {} end

local loginFrame = CreateFrame("Frame")
loginFrame:RegisterEvent("PLAYER_LOGIN")
loginFrame:SetScript("OnEvent", function(self, event)
	if event ~= "PLAYER_LOGIN" then return end
	self:UnregisterEvent("PLAYER_LOGIN")
	if type(ns.OnPlayerLogin) == "function" then ns.OnPlayerLogin() end
end)
