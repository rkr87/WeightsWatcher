local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function OnPlayerLogin()
	if InitializeStaticData then InitializeStaticData() end
	if not WeightsWatcher.OnInitialize or not WeightsWatcher.OnInitialize() then return end
	if WeightsWatcher.OnEnable then WeightsWatcher.OnEnable() end
end
