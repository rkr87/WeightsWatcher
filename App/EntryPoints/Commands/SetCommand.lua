local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local targetFields = {
	{ "hit", "targets.hit" },
	{ "spellhit", "targets.spellhit" },
	{ "rangedhit", "targets.rangedhit" },
	{ "expertise", "targets.expertise" },
	{ "arp", "targets.arp" },
	{ "defense", "targets.defense" },
}
local targetLabelKeys = {
	hit = "targets.hit", spellhit = "targets.spellhit", rangedhit = "targets.rangedhit",
	expertise = "targets.expertise", arp = "targets.arp", defense = "targets.defense",
}

local function report(message)
	WeightsWatcher.ReportSetMessage(message)
end

function WeightsWatcher.SetCommand(message)
	if type(message) ~= "string" then return false end
	local command, argument, value, extra = message:match("^%s*(%S+)%s*(%S*)%s*(%S*)%s*(%S*)%s*$")
	if command == "diagnose" then WeightsWatcher.CaptureSearchDiagnostic(); return true end
	if command == "bestset" then WeightsWatcher.BestSet(); return true end
	if command == "sets" then
		if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end
		return true
	end
	local settings = WeightsWatcher.Services.settings
	if command == "setcompare" then
		local enabled
		if argument == "on" and value == "" and extra == "" then enabled = true
		elseif argument == "off" and value == "" and extra == "" then enabled = false
		else
			report(Localise("set.command.compare-usage"))
			return true
		end
		settings:SaveSetOption("enabled", enabled)
		local state = Localise(enabled and "set.command.state-on" or "set.command.state-off")
		report(Localise("set.command.compare", { state = state }))
		return true
	end
	if command ~= "caps" and command ~= "cappriority" then return false end
	local class, name = WeightsWatcher.GetSelectedScale()
	if not name then report(Localise("set.command.need-profile")); return true end
	if command == "cappriority" then
		if value ~= "" or extra ~= "" then
			report(Localise("set.command.priority-usage"))
			return true
		end
		local ok = settings:SaveTargetInput(class, name, "priority", argument)
		if not ok then report(Localise("set.command.priority-usage")); return true end
		local profile = settings:GetTargets(class, name)
		report(Localise("set.command.priority", { profile = name, value = tostring(profile.priority or 0) }))
		return true
	end
	if extra ~= "" or (argument ~= "" and value == "") or (argument == "" and value ~= "") then
		report(Localise("set.command.target-usage"))
		return true
	end
	if argument ~= "" then
		local ok, savedValue = settings:SaveTargetInput(class, name, argument, value)
		if not ok then report(Localise("set.command.target-usage")); return true end
		report(Localise("set.command.target-set", { stat = Localise(targetLabelKeys[argument]), value = tostring(savedValue) }))
	end
	local profile = settings:GetTargets(class, name)
	local caps = type(profile) == "table" and type(profile.caps) == "table" and profile.caps or {}
	report(Localise("set.command.targets", { profile = name }))
	for _, target in ipairs(targetFields) do
		report(Localise("set.command.target-line", { stat = Localise(target[2]), value = tostring(caps[target[1]] or 0) }))
	end
	report(Localise("set.command.target-summary"))
	return true
end
