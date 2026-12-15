local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function InitializeStaticData()
	WeightsWatcher.BuildDefaultProfiles = DefaultProfiles.Build
	WeightsWatcher.BuildGemCatalog = GemCatalog.Build
	WeightsWatcher.GemInfo = GemCatalog.GetInfo
	DefaultProfiles.Build(ww_gameText, ww_specNames, ww_statCategories)
	GemCatalog.Build(ww_localizedStats)
end
