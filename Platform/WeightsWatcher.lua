local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

local L

local function loadGeneralInfo()
	local _, class = UnitClass("player")
	WeightsWatcher.playerClass = class

	local slotList = {
		"AmmoSlot",
		"BackSlot",
		"ChestSlot",
		"FeetSlot",
		"Finger0Slot",
		"Finger1Slot",
		"HandsSlot",
		"HeadSlot",
		"LegsSlot",
		"MainHandSlot",
		"NeckSlot",
		"RangedSlot",
		"SecondaryHandSlot",
		"ShirtSlot",
		"ShoulderSlot",
		"TabardSlot",
		"Trinket0Slot",
		"Trinket1Slot",
		"WaistSlot",
		"WristSlot",
	}

	WeightsWatcher.slotList = {}

	local slotNum
	for _, slotName in ipairs(slotList) do
		local slotNum = GetInventorySlotInfo(slotName)
		WeightsWatcher.slotList[slotNum] = slotName
		WeightsWatcher.slotList[slotName] = slotNum
	end
end

function WeightsWatcher.ResetTables()
	local metatable = {}
	metatable.__index = function(tbl, key)
		tbl[key] = setmetatable({}, metatable)
		return tbl[key]
	end

	ww_unparsed_lines = setmetatable({}, metatable)
	ww_handle_effects_unparsed_lines = setmetatable({}, metatable)
	ww_ignored_lines = setmetatable({}, metatable)
	ww_temp_ignored_lines = setmetatable({}, metatable)
	ww_unweighted_lines = setmetatable({}, metatable)
end

function WeightsWatcher.Upgrade(dataType)
	if not SavedVariableMigrations then return nil, { code = "migration-service-missing" } end
	local upgraded, failure = SavedVariableMigrations.Upgrade(dataType, WeightsWatcher.playerClass)
	WeightsWatcher.LastUpgradeResult = SavedVariableMigrations.LastUpgradeResult
	return upgraded, failure
end

local function upgradeData(dataType, varsName)
	local tempVars, failure

	tempVars, failure = WeightsWatcher.Upgrade(dataType)
	if tempVars then
		_G[varsName] = tempVars
		return true
	else
		WeightsWatcher.LastUpgradeError = failure or { code = "upgrade-failed", dataType = dataType }
		WeightsWatcher.Broken(dataType)
		return false
	end
end

local function initializeAfterDataUpgrade()
	ww_initializeParser()

	local private = _G.WeightsWatcherPrivate
	if private and private.BuildApplication then private.BuildApplication() end

	_G.SLASH_WEIGHTSWATCHER1 = L["/ww"]
	SlashCmdList["WEIGHTSWATCHER"] = function(message)
		if private and private.HandleSlashCommand then private.HandleSlashCommand(message) end
	end
end

local function registerErrorDialogs()
StaticPopupDialogs["WW_INVALID_ACCOUNT_DATA"] = {
	text = L["INVALID_ACCT_DATA"],
	button1 = L["Load Defaults"],
	button2 = L["Disable WeightsWatcher"],
	OnAccept = function(self, func)
			_G.ww_vars = SavedVariableMigrations.CopyDefaultAccountVars()
			if not upgradeData("character", "ww_charVars") then
				return
			end
			initializeAfterDataUpgrade()
		end,
	OnCancel = function(self, func)
			DisableAddOn("WeightsWatcher")
			ReloadUI()
		end,
	showAlert = true,
	timeout = 0,
	whileDead = true,
	hideOnEscape = false,
}

StaticPopupDialogs["WW_INVALID_CHARACTER_DATA"] = {
	text = L["INVALID_CHAR_DATA"],
	button1 = L["Load Defaults"],
	button2 = L["Disable WeightsWatcher"],
	OnAccept = function(self, func)
			_G.ww_charVars = SavedVariableMigrations.CopyDefaultCharacterVars(WeightsWatcher.playerClass)
			initializeAfterDataUpgrade()
		end,
	OnCancel = function(self, func)
			DisableAddOn("WeightsWatcher")
			ReloadUI()
		end,
	showAlert = true,
	timeout = 0,
	whileDead = true,
	hideOnEscape = false,
}

end


function WeightsWatcher.OnInitialize()
	L = ww_gameText
	registerErrorDialogs()
	loadGeneralInfo()

	WeightsWatcher.ResetTables()

	if not upgradeData("account", "ww_vars") then
		return
	end
	if not upgradeData("character", "ww_charVars") then
		return
	end

	initializeAfterDataUpgrade()
	return true
end


function WeightsWatcher.Broken(dataType)
	if dataType == "account" then
		StaticPopup_Show("WW_INVALID_ACCOUNT_DATA")
	elseif dataType == "character" then
		StaticPopup_Show("WW_INVALID_CHARACTER_DATA")
	else
		DisableAddOn("WeightsWatcher")
		ReloadUI()
	end
end

function WeightsWatcher.HookTooltip(objectName, funcName)
	local object = type(objectName) == "string" and getglobal(objectName) or nil
	if not object or type(object[funcName]) ~= "function" or type(hooksecurefunc) ~= "function" then return false end
	local function afterTooltipUpdate(...)
		local arguments = { ... }
		if arguments[1] == object then table.remove(arguments, 1) end
		pcall(WeightsWatcher.displayItemStats, object, objectName, funcName, unpack(arguments))
	end
	return pcall(hooksecurefunc, object, funcName, afterTooltipUpdate)
end

function WeightsWatcher.OnEnable()
	WeightsWatcher.HookTooltip("GameTooltip", "SetAuctionItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetAuctionSellItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetBagItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetBuybackItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetExistingSocketGem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetGuildBankItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetHyperlink")
	WeightsWatcher.HookTooltip("GameTooltip", "SetInboxItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetInventoryItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetLootItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetLootRollItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetMerchantItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetQuestItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetQuestLogItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetSendMailItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetSocketGem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetTradePlayerItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetTradeSkillItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetTradeTargetItem")
	WeightsWatcher.HookTooltip("GameTooltip", "SetTrainerService")
	-- Item link tooltips
	WeightsWatcher.HookTooltip("ItemRefTooltip", "SetHyperlink")
	-- Secondary and tertiary comparison tooltips
	WeightsWatcher.HookTooltip("ShoppingTooltip1", "SetExistingSocketGem")
	WeightsWatcher.HookTooltip("ShoppingTooltip1", "SetHyperlinkCompareItem")
	WeightsWatcher.HookTooltip("ShoppingTooltip1", "SetInventoryItem")
	WeightsWatcher.HookTooltip("ShoppingTooltip2", "SetExistingSocketGem")
	WeightsWatcher.HookTooltip("ShoppingTooltip2", "SetHyperlinkCompareItem")
	WeightsWatcher.HookTooltip("ShoppingTooltip2", "SetInventoryItem")
	if AtlasLootTooltip then
		WeightsWatcher.HookTooltip("AtlasLootTooltip", "SetHyperlink")
	end
end

function WeightsWatcher.OnDisable()
	return false
end

