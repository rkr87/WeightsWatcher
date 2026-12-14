local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function BuildApplication()
	local bus = EventBus.New()
	local repository = SettingsRepository
	WeightsWatcher.Services = WeightsWatcher.Services or {}
	WeightsWatcher.Services.settings = SettingsService.New(repository, bus)
	WeightsWatcher.Events = bus
	WeightsWatcher.Localise = Localise
	return true
end
