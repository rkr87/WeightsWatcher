local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

SettingsService = SettingsService or {}

function SettingsService.New(repository, bus)
	return {
		GetOptions = function() return repository.GetOptions() end,
		SaveOption = function(_, path, value)
			local saved = repository.SaveOptions(path, value)
			if saved then bus:Publish("settings/changed", { section = path[1], key = path[#path] }) end
			return saved
		end,
		GetSetOptions = function() return repository.GetSetOptions() end,
		SaveSetOption = function(_, key, value)
			local saved = repository.SaveSetOption(key, value)
			if saved then bus:Publish("settings/set-comparison-changed", { enabled = value }) end
			return saved
		end,
		GetCurrentScale = function() return repository.GetCurrentScale() end,
		GetScaleNames = function(_, class) return repository.GetScaleNames(class) end,
		GetTargets = function(_, class, name) return repository.GetTargets(class, name) end,
		SaveTargets = function(_, class, name, values)
			for _, value in pairs(values) do
				if type(value) ~= "number" or value < 0 or value ~= value or value == math.huge then
					return nil, { localisationKey = "targets.invalid" }
				end
			end
			if not repository.SaveTargets(class, name, values) then
				return nil, { localisationKey = "weights.profile-missing" }
			end
			bus:Publish("targets/saved", { profile = name })
			return true
		end,
		SaveScale = function(_, class, name, values)
			for _, value in pairs(values) do
				if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
					return nil, { localisationKey = "weights.invalid" }
				end
			end
			if not repository.SaveScale(class, name, values) then
				return nil, { localisationKey = "weights.profile-missing" }
			end
			bus:Publish("weights/saved", { profile = name })
			return true
		end,
	}
end
