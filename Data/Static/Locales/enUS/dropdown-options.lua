local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

if GetLocale() ~= "enUS" then
	return
end

ww_dropdownOptions = {
	["Always"] = "Always",
	["Other Classes"] = "Other Classes",
	["Never"] = "Never",
	["Shift"] = "Shift",
	["Control"] = "Control",
	["Alt"] = "Alt",
	["Left Shift"] = "Left Shift",
	["Right Shift"] = "Right Shift",
	["Left Control"] = "Left Control",
	["Right Control"] = "Right Control",
	["Left Alt"] = "Left Alt",
	["Right Alt"] = "Right Alt",
}
