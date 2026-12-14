local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

SettingsRepository = SettingsRepository or {}

function SettingsRepository.GetOptions()
	return ww_vars and ww_vars.options or nil
end

function SettingsRepository.SaveOptions(path, value)
	if not ww_vars or type(path) ~= "table" or #path < 2 then return false end
	local section = ww_vars.options
	for index = 1, #path - 1 do
		section = type(section) == "table" and section[path[index]] or nil
		if type(section) ~= "table" then return false end
	end
	local key = path[#path]
	if section[key] == nil then return false end
	section[key] = value
	if #path == 2 and path[1] == "gems" and value then
		local opposite = key == "breakSocketColors" and "neverBreakSocketColors" or "breakSocketColors"
		section[opposite] = false
	end
	return true
end

function SettingsRepository.GetSetOptions()
	if not _G.ww_setOptions then _G.ww_setOptions = {} end
	return _G.ww_setOptions
end

function SettingsRepository.SaveSetOption(key, value)
	if type(key) ~= "string" or type(value) ~= "boolean" then return false end
	local options = SettingsRepository.GetSetOptions()
	options[key] = value
	return true
end

function SettingsRepository.GetCurrentScale()
	if not ww_vars or not WeightsWatcher or not WeightsWatcher.GetSelectedScale then return nil end
	local class, name = WeightsWatcher.GetSelectedScale()
	local scale = class and name and ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
	return class, name, scale
end

function SettingsRepository.GetScaleNames(class)
	local names = {}
	for _, name in ipairs((ww_vars and ww_vars.weightsList and ww_vars.weightsList[class]) or {}) do
		names[#names + 1] = name
	end
	return names
end

function SettingsRepository.GetTargets(class, name)
	if not WeightsWatcher or not WeightsWatcher.SetProfile then return nil end
	return WeightsWatcher.SetProfile(class, name)
end

function SettingsRepository.SaveTargets(class, name, values)
	local profile = SettingsRepository.GetTargets(class, name)
	if not profile then return false end
	for key, value in pairs(values) do
		if key == "priority" then profile.priority = value else profile.caps[key] = value end
	end
	return true
end

function SettingsRepository.SaveScale(class, name, values)
	local scale = ww_vars and ww_vars.weightsList and ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
	if type(scale) ~= "table" then return false end
	for stat, value in pairs(values) do
		if value == 0 then scale[stat] = nil else scale[stat] = value end
	end
	if ww_weightCache and ww_weightCache[class] then ww_weightCache[class][name] = nil end
	if ww_weightIdealCache and ww_weightIdealCache[class] then ww_weightIdealCache[class][name] = nil end
	if WeightsWatcher and WeightsWatcher.SetSelectedScale then WeightsWatcher.SetSelectedScale(name) end
	return true
end
