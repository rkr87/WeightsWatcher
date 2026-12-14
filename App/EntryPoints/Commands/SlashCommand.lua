local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function HandleSlashCommand(message)
	if type(message) ~= "string" or message:match("^%s*$") then
		if WeightsWatcher.OpenMainWindow then WeightsWatcher.OpenMainWindow() end
		return
	end
	local command = message:match("^%s*(%S+)")
	if command == "config" then WeightsWatcher.OpenMainWindow("config"); return end
	if command == "weights" then WeightsWatcher.OpenMainWindow("weights"); return end
	if WeightsWatcher.SetCommand and WeightsWatcher.SetCommand(message) then return end
	if command == "help" then
		print(Localise("command.help"))
		print(Localise("command.optimizer"))
		return
	end
	if command == "version" then
		print(Localise("command.version", { version = WeightsWatcher.version or "unknown" }))
		return
	end
	print(Localise("command.unknown"))
end
