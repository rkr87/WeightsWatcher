local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

if GetLocale() ~= "enUS" then
	return
end

local function sockets(text)
	return {socket = text}
end

ww_sockets = {{" socket$"}, {}, {}, {}, {" socket$"}, sockets, "socket"}
