local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

SettingsRepository = SettingsRepository or {}
local defaultCaps = { hit = 0, spellhit = 0, rangedhit = 0, expertise = 0, arp = 0, defense = 0 }

local function finiteNumber(value)
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function nonNegativeFinite(value)
	return finiteNumber(value) and value >= 0
end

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

-- Set templates and search settings intentionally follow the character profile.
function SettingsRepository.GetSetOptions()
	local options = type(_G.ww_setOptions) == "table" and _G.ww_setOptions or {}
	_G.ww_setOptions = options
	if type(options.profiles) ~= "table" then options.profiles = {} end
	if type(options.caps) ~= "table" then options.caps = {} end
	if not nonNegativeFinite(options.priority) then options.priority = 0 end
	if type(options.enabled) ~= "boolean" then options.enabled = false end
	if options.selectedScale ~= nil and type(options.selectedScale) ~= "string" then options.selectedScale = nil end
	return options
end

function SettingsRepository.GetOrCreateProfile(class, name)
	if type(class) ~= "string" or class == "" or type(name) ~= "string" or name == "" then return nil end
	local root = SettingsRepository.GetSetOptions()
	local classProfiles = type(root.profiles[class]) == "table" and root.profiles[class] or {}
	root.profiles[class] = classProfiles
	local profile = classProfiles[name]
	if type(profile) ~= "table" then profile = {}; classProfiles[name] = profile end
	if type(profile.caps) ~= "table" then profile.caps = {} end
	if not nonNegativeFinite(profile.priority) then profile.priority = root.priority end
	if type(profile.fixedItems) ~= "table" then profile.fixedItems = {} end
	if type(profile.includeInSet) ~= "boolean" then profile.includeInSet = true end
	if type(profile.showInTooltips) ~= "boolean" then profile.showInTooltips = true end
	for key, fallback in pairs(defaultCaps) do
		local inherited = root.caps[key]
		if not nonNegativeFinite(profile.caps[key]) then
			profile.caps[key] = nonNegativeFinite(inherited) and inherited or fallback
		end
	end
	return profile
end

function SettingsRepository.SaveSetOption(key, value)
	if type(key) ~= "string" or type(value) ~= "boolean" then return false end
	local options = SettingsRepository.GetSetOptions()
	options[key] = value
	return true
end

function SettingsRepository.GetWeightScales()
	return ww_vars and ww_vars.weightsList or {}
end

function SettingsRepository.GetActiveWeights()
	return ww_charVars and ww_charVars.activeWeights or {}
end

function SettingsRepository.GetSelectedWeights(class)
	local active = SettingsRepository.GetActiveWeights()
	return active[class] or {}
end

function SettingsRepository.GetWeightScale(class, name)
	return SettingsRepository.GetWeightScales()[class] and SettingsRepository.GetWeightScales()[class][name] or nil
end

function SettingsRepository.GetWindowSize()
	return ww_vars and ww_vars.windowSize or nil
end

function SettingsRepository.SaveWindowSize(width, height)
	if not ww_vars or type(width) ~= "number" or type(height) ~= "number" or width ~= width or height ~= height or width == math.huge or height == math.huge then return false end
	if width < MAIN_WINDOW_MIN_WIDTH or width > MAIN_WINDOW_MAX_WIDTH or height < MAIN_WINDOW_MIN_HEIGHT or height > MAIN_WINDOW_MAX_HEIGHT then return false end
	ww_vars.windowSize = { width = width, height = height }
	return true
end

function SettingsRepository.GetWindowGeometry()
	return ww_vars and ww_vars.windowGeometry or nil
end

function SettingsRepository.SaveWindowGeometry(width, height, left, bottom)
	if not SettingsRepository.SaveWindowSize(width, height) then return false end
	if type(left) ~= "number" or type(bottom) ~= "number" or left ~= left or bottom ~= bottom or left == math.huge or bottom == math.huge then return false end
	ww_vars.windowGeometry = { width = width, height = height, left = left, bottom = bottom }
	return true
end

function SettingsRepository.GetBankCache()
	local saved = ww_charVars and ww_charVars.bankCache
	if type(saved) ~= "table" or saved.version ~= 1 or type(saved.items) ~= "table" then return nil end
	local cache = { version = 1, valid = saved.valid == true, slots = tonumber(saved.slots) or 0, bags = tonumber(saved.bags) or 0, items = {} }
	for _, item in ipairs(saved.items) do
		if type(item) == "table" and type(item.link) == "string" and item.link:match("item:%d+") then
			cache.items[#cache.items + 1] = { link = item.link, where = item.where, bag = item.bag, bagSlot = item.bagSlot }
		end
	end
	return cache
end

function SettingsRepository.SaveBankCache(cache)
	if type(ww_charVars) ~= "table" or type(cache) ~= "table" or type(cache.items) ~= "table" then return false end
	local saved = { version = 1, valid = cache.valid == true, slots = tonumber(cache.slots) or 0, bags = tonumber(cache.bags) or 0, items = {} }
	for _, item in ipairs(cache.items) do
		if type(item) ~= "table" or type(item.link) ~= "string" or not item.link:match("item:%d+") then return false end
		saved.items[#saved.items + 1] = { link = item.link, where = item.where, bag = item.bag, bagSlot = item.bagSlot }
	end
	ww_charVars.bankCache = saved
	return true
end

function SettingsRepository.ClearBankCache()
	if type(ww_charVars) == "table" then ww_charVars.bankCache = nil; return true end
	return false
end

function SettingsRepository.GetMinimapAngle()
	return ww_vars and tonumber(ww_vars.minimapAngle) or 225
end

function SettingsRepository.SaveMinimapAngle(angle)
	if not ww_vars or type(angle) ~= "number" or angle ~= angle or angle == math.huge or angle < 0 or angle >= 360 then return false end
	ww_vars.minimapAngle = angle
	return true
end

function SettingsRepository.GetScaleNames(class)
	local names = {}
	for _, name in ipairs((ww_vars and ww_vars.weightsList and ww_vars.weightsList[class]) or {}) do
		names[#names + 1] = name
	end
	return names
end

function SettingsRepository.CreateScale(class, name, sourceName)
	if type(class) ~= "string" or type(name) ~= "string" or name == "" then return false end
	local classScales = ww_vars and ww_vars.weightsList and ww_vars.weightsList[class]
	if type(classScales) ~= "table" or classScales[name] then return false end
	local source = classScales[sourceName]
	if type(source) ~= "table" then return false end
	local function clone(value)
		if type(value) ~= "table" then return value end
		local result = {}
		for key, child in pairs(value) do result[key] = clone(child) end
		return result
	end
	local charVars = _G.ww_charVars
	if type(charVars) ~= "table" or type(charVars.activeWeights) ~= "table" then return false end
	classScales[#classScales + 1] = name
	classScales[name] = clone(source)
	charVars.activeWeights[class] = charVars.activeWeights[class] or {}
	local classPresent = false
	for _, activeClass in ipairs(charVars.activeWeights) do if activeClass == class then classPresent = true; break end end
	if not classPresent then charVars.activeWeights[#charVars.activeWeights + 1] = class end
	charVars.activeWeights[class][#charVars.activeWeights[class] + 1] = name
	local options = SettingsRepository.GetSetOptions()
	options.profiles[class] = type(options.profiles[class]) == "table" and options.profiles[class] or {}
	local oldProfile = SettingsRepository.GetOrCreateProfile(class, sourceName)
	options.profiles[class][name] = clone(oldProfile)
	options.selectedScale = name
	return true
end

function SettingsRepository.GetProfileDisplaySettings(class, name)
	local profile = SettingsRepository.GetOrCreateProfile(class, name)
	return { includeInSet = profile.includeInSet ~= false, showInTooltips = profile.showInTooltips ~= false }
end

function SettingsRepository.SaveProfileDisplaySettings(class, name, key, value)
	if (key ~= "includeInSet" and key ~= "showInTooltips") or type(value) ~= "boolean" then return false end
	local profile = SettingsRepository.GetOrCreateProfile(class, name)
	if not profile then return false end
	profile[key] = value
	return true
end

function SettingsRepository.GetTargets(class, name)
	return SettingsRepository.GetOrCreateProfile(class, name)
end

function SettingsRepository.SaveTargets(class, name, values)
	if type(values) ~= "table" then return false end
	for key, value in pairs(values) do
		if key ~= "priority" and defaultCaps[key] == nil then return false end
		if not nonNegativeFinite(value) then return false end
	end
	local profile = SettingsRepository.GetTargets(class, name)
	if not profile then return false end
	for key, value in pairs(values) do
		if key == "priority" then profile.priority = value else profile.caps[key] = value end
	end
	return true
end

function SettingsRepository.GetFixedItems(class, name)
	local profile = SettingsRepository.GetOrCreateProfile(class, name)
	return profile and profile.fixedItems or {}
end

function SettingsRepository.SaveFixedItems(class, name, values)
	local validSlots = { [1]=true,[2]=true,[3]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[11]=true,[12]=true,[13]=true,[14]=true,[15]=true,[16]=true,[17]=true,[18]=true }
	if type(values) ~= "table" then return false end
	local saved = {}
	for slot, link in pairs(values) do
		local numericSlot = tonumber(slot)
		if not numericSlot or not validSlots[numericSlot] or type(link) ~= "string" or not link:match("item:%d+") then return false end
		saved[numericSlot] = link
	end
	local profile = SettingsRepository.GetOrCreateProfile(class, name)
	if not profile then return false end
	profile.fixedItems = saved
	return true
end

function SettingsRepository.SaveScale(class, name, values)
	if type(values) ~= "table" then return false end
	for stat, value in pairs(values) do
		if type(stat) ~= "string" or not finiteNumber(value) then return false end
	end
	local scale = ww_vars and ww_vars.weightsList and ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
	if type(scale) ~= "table" then return false end
	for stat, value in pairs(values) do
		if value == 0 then scale[stat] = nil else scale[stat] = value end
	end
	if ww_weightCache and ww_weightCache[class] then ww_weightCache[class][name] = nil end
	if ww_weightIdealCache and ww_weightIdealCache[class] then ww_weightIdealCache[class][name] = nil end
	return true
end
