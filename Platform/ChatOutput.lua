local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

ClientChatOutput = ClientChatOutput or {}

function ClientChatOutput.PrintLocalMessage(message)
	if type(message) ~= "string" or type(print) ~= "function" then return false end
	print(message)
	return true
end
