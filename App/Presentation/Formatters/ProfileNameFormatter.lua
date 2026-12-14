local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function WeightsWatcher.FormatProfileName(class, name)
	if type(name) ~= "string" then return "" end
	if type(class) ~= "string" or class == WeightsWatcher.playerClass then return name end
	local className = ww_classDisplayNames and ww_classDisplayNames[class] or class
	return Localise("results.profile-class", { class = className, profile = name })
end
