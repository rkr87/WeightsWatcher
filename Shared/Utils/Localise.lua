local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function Localise(key, parameters)
	local value = (Messages and Messages[key]) or key
	for name, replacement in pairs(parameters or {}) do
		value = value:gsub("{" .. name .. "}", tostring(replacement))
	end
	return value
end
