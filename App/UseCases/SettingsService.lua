local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

SettingsService = SettingsService or {}

local targetFields = { hit = true, spellhit = true, rangedhit = true, expertise = true, arp = true, defense = true, priority = true }

function SettingsService.New(repository, bus, itemReadModel, selectedScaleProvider, selectedScaleWriter)
	return {
		GetOptions = function() return repository.GetOptions() end,
		SaveOption = function(_, path, value)
			local saved = repository.SaveOptions(path, value)
			if saved then
				local section, key = path[1], path[#path]
				if section == "gems" or section == "useEffects" or (section == "tooltip" and key == "normalizeWeights") then
					if itemReadModel then itemReadModel.ResetScoreCaches() end
				end
				bus:Publish("settings/changed", { section = section, key = key })
			end
			return saved
		end,
		SaveUptimePercent = function(_, text)
			if type(text) ~= "string" or #text > UPTIME_INPUT_MAX_LENGTH then
				return nil, { localisationKey = "configuration.uptime.invalid", code = "uptime-input-too-long" }
			end
			local value, reason = WeightRules.ParseNumber(text)
			if not value or value < 0 or value > EFFECT_UPTIME_PERCENT_LIMIT then
				return nil, { localisationKey = "configuration.uptime.invalid", code = reason or "uptime-out-of-range" }
			end
			local saved = repository.SaveOptions({ "useEffects", "uptimeRatio" }, value / 100)
			if not saved then return nil, { localisationKey = "configuration.uptime.invalid", code = "settings-save-failed" } end
			if itemReadModel then itemReadModel.ResetScoreCaches() end
			bus:Publish("settings/changed", { section = "useEffects", key = "uptimeRatio" })
			return true
		end,
		GetSetOptions = function() return repository.GetSetOptions() end,
		SaveSetOption = function(_, key, value)
			local saved = repository.SaveSetOption(key, value)
			if saved then bus:Publish("settings/set-comparison-changed", { enabled = value }) end
			return saved
		end,
		GetCurrentScale = function()
			if not selectedScaleProvider then return nil end
			local class, name = selectedScaleProvider()
			return class, name, repository.GetWeightScale(class, name)
		end,
		GetScaleNames = function(_, class) return repository.GetScaleNames(class) end,
		GetWeightScales = function() return repository.GetWeightScales() end,
		GetActiveWeights = function() return repository.GetActiveWeights() end,
		GetSelectedWeights = function(_, class) return repository.GetSelectedWeights(class) end,
		GetWeightScale = function(_, class, name) return repository.GetWeightScale(class, name) end,
		GetWindowSize = function() return repository.GetWindowSize() end,
		SaveWindowSize = function(_, width, height) return repository.SaveWindowSize(width, height) end,
		GetWindowGeometry = function() return repository.GetWindowGeometry() end,
		SaveWindowGeometry = function(_, width, height, left, bottom) return repository.SaveWindowGeometry(width, height, left, bottom) end,
		GetMinimapAngle = function() return repository.GetMinimapAngle() end,
		SaveMinimapAngle = function(_, angle) return repository.SaveMinimapAngle(angle) end,
		CreateProfile = function(_, class, name, sourceName)
			if type(name) ~= "string" or #name > PROFILE_NAME_INPUT_MAX_LENGTH then return nil, { localisationKey = "weights.profile-name-invalid" } end
			name = name:gsub("^%s+", ""):gsub("%s+$", "")
			if name == "" or #name > PROFILE_NAME_MAX_LENGTH or name:find("[%c]") then return nil, { localisationKey = "weights.profile-name-invalid" } end
			if not repository.CreateScale(class, name, sourceName) then return nil, { localisationKey = "weights.profile-exists" } end
			bus:Publish("weights/profile-created", { class = class, profile = name })
			return true, name
		end,
		GetProfileDisplaySettings = function(_, class, name) return repository.GetProfileDisplaySettings(class, name) end,
		SaveProfileDisplaySetting = function(_, class, name, key, value)
			local saved = repository.SaveProfileDisplaySettings(class, name, key, value)
			if saved then bus:Publish("weights/profile-display-changed", { class = class, profile = name, key = key, value = value }) end
			return saved
		end,
		GetTargets = function(_, class, name) return repository.GetTargets(class, name) end,
		GetFixedItems = function(_, class, name) return repository.GetFixedItems(class, name) end,
		SaveFixedItems = function(_, class, name, values)
			if not repository.SaveFixedItems(class, name, values) then return nil, { localisationKey = "weights.fixed-items-invalid" } end
			bus:Publish("weights/fixed-items-saved", { profile = name })
			return true
		end,
		SaveProfileInputs = function(_, class, name, rawWeights, rawTargets)
			if type(rawWeights) ~= "table" or type(rawTargets) ~= "table" then
				return nil, { localisationKey = "weights.invalid", code = "profile-inputs-missing" }
			end
			local weights, targets = {}, {}
			for field, text in pairs(rawWeights) do
				if type(field) ~= "string" or field == "" then return nil, { localisationKey = "weights.invalid", section = "weight", field = field } end
				if type(text) ~= "string" or #text > WEIGHT_VALUE_INPUT_MAX_LENGTH then return nil, { localisationKey = "weights.invalid", code = "weight-input-too-long", section = "weight", field = field } end
				local value, reason = WeightRules.ParseNumber(text)
				if not value then return nil, { localisationKey = "weights.invalid", code = reason, section = "weight", field = field } end
				weights[field] = value
			end
			for field, text in pairs(rawTargets) do
				if not targetFields[field] then return nil, { localisationKey = "targets.invalid", section = "target", field = field } end
				if type(text) ~= "string" or #text > WEIGHT_VALUE_INPUT_MAX_LENGTH then return nil, { localisationKey = "targets.invalid", code = "target-input-too-long", section = "target", field = field } end
				local value, reason = WeightRules.ParseNumber(text)
				if not value or value < 0 then return nil, { localisationKey = "targets.invalid", code = reason or "target-negative", section = "target", field = field } end
				targets[field] = value
			end
			if not repository.SaveScale(class, name, weights) then return nil, { localisationKey = "weights.profile-missing" } end
			if not repository.SaveTargets(class, name, targets) then return nil, { localisationKey = "targets.invalid" } end
			if selectedScaleWriter then selectedScaleWriter(name) end
			bus:Publish("weights/saved", { profile = name })
			bus:Publish("targets/saved", { profile = name })
			return true
		end,
		SaveTargets = function(_, class, name, values)
			if type(values) ~= "table" then return nil, { localisationKey = "targets.invalid" } end
			for key, value in pairs(values) do
				if not targetFields[key] or type(value) ~= "number" or value < 0 or value ~= value or value == math.huge or value == -math.huge then
					return nil, { localisationKey = "targets.invalid", field = key }
				end
			end
			if not repository.SaveTargets(class, name, values) then
				return nil, { localisationKey = "weights.profile-missing" }
			end
			bus:Publish("targets/saved", { profile = name })
			return true
		end,
		SaveTargetInput = function(_, class, name, field, text)
			if not targetFields[field] then return nil, { localisationKey = "targets.invalid", code = "target-field-unknown", field = field } end
			if type(text) ~= "string" or #text > WEIGHT_VALUE_INPUT_MAX_LENGTH then return nil, { localisationKey = "targets.invalid", code = "target-input-too-long", field = field } end
			local value, reason = WeightRules.ParseNumber(text)
			if not value or value < 0 then return nil, { localisationKey = "targets.invalid", code = reason or "target-negative", field = field } end
			if not repository.SaveTargets(class, name, { [field] = value }) then return nil, { localisationKey = "weights.profile-missing" } end
			bus:Publish("targets/saved", { profile = name, field = field })
			return true, value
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
			if selectedScaleWriter then selectedScaleWriter(name) end
			bus:Publish("weights/saved", { profile = name })
			return true
		end,
	}
end
