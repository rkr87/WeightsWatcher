local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

EventBus = EventBus or {}

function EventBus.New()
	local listeners = {}
	return {
		Subscribe = function(self, eventName, callback)
			if type(eventName) ~= "string" or type(callback) ~= "function" then return false end
			listeners[eventName] = listeners[eventName] or {}
			listeners[eventName][#listeners[eventName] + 1] = callback
			return true
		end,
		Publish = function(self, eventName, payload)
			for _, callback in ipairs(listeners[eventName] or {}) do callback(payload) end
		end,
	}
end
