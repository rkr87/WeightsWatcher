local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function BuildApplication()
	local initialized = ItemCacheService.Initialize({
		ReadItemStats = function(link) return WeightsWatcher.getItemStats(link) end,
		GetGemStats = function(...) return WeightsWatcher.getGemStats(...) end,
		MatchesSocket = function(...) return WeightsWatcher.matchesSocket(...) end,
		CalculateWeight = function(...) return WeightsWatcher.calculateWeight(...) end,
		BestGemForSocket = function(...) return WeightsWatcher.bestGemForSocket(...) end,
		GetWeightScales = function() return SettingsRepository.GetWeightScales() end,
		GetGemOptions = function() return (SettingsRepository.GetOptions() or {}).gems end,
		SocketColors = ww_englishSocketColors,
	})
	if not initialized then return false end
	local bus = EventBus.New()
	local repository = SettingsRepository
	WeightsWatcher.Services = WeightsWatcher.Services or {}
	WeightsWatcher.Services.settings = SettingsService.New(repository, bus, ItemReadModel, function() return WeightsWatcher.GetSelectedScale() end, function(name) return WeightsWatcher.SetSelectedScale(name) end)
	WeightsWatcher.Services.client = ClientState
	WeightsWatcher.Services.chat = ClientChatOutput
	WeightsWatcher.Services.itemReadModel = ItemReadModel
	WeightsWatcher.Services.presentationData = {
		GetTrackedStats = function() return ww_trackedStats or {} end,
		GetKeyDetectors = function() return ww_keyDetectors or {} end,
		GetGemInfo = function(id) return GemCatalog and GemCatalog.GetInfo(id) end,
	}
	if ClientState then ClientState.Initialize(bus, SettingsRepository) end
	WeightsWatcher.Events = bus
	WeightsWatcher.Localise = Localise
	if WeightsWatcher.CreateRecommendedSetPage then WeightsWatcher.CreateRecommendedSetPage() end
	if WeightsWatcher.CreateMainWindow then WeightsWatcher.CreateMainWindow() end
	if WeightsWatcher.CreateMinimapButton then WeightsWatcher.CreateMinimapButton() end
	return true
end
