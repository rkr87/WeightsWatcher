local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

ClientState = ClientState or {}
local Client = ClientState
local bankOpen, watcher = false, nil
local bankPersistence
local function savedBankCache()
	local saved = bankPersistence and bankPersistence.GetBankCache and bankPersistence.GetBankCache() or nil
	if type(saved) ~= "table" or saved.version ~= 1 or type(saved.items) ~= "table" then
		return { items = {}, slots = 0, bags = 0, valid = false }
	end
	local items = {}
	for _, item in ipairs(saved.items) do
		if type(item) == "table" and type(item.link) == "string" and item.link:find("item:", 1, true) then
			items[#items + 1] = { link = item.link, where = item.where, bag = item.bag, bagSlot = item.bagSlot }
		end
	end
	return { items = items, slots = tonumber(saved.slots) or 0, bags = tonumber(saved.bags) or 0, valid = saved.valid == true }
end
local bankCache = savedBankCache()
local requestedItemNameIDs = {}
local reputationCache, reputationCacheValid = {}, false

function Client.InvalidateReputationCache()
	reputationCache, reputationCacheValid = {}, false
end

function Client.Initialize(bus, persistence)
	bankPersistence = persistence or bankPersistence
	bankCache = savedBankCache()
	if watcher or not CreateFrame then return watcher ~= nil end
	watcher = CreateFrame("Frame")
	watcher:RegisterEvent("BANKFRAME_OPENED")
	watcher:RegisterEvent("BANKFRAME_CLOSED")
	watcher:RegisterEvent("BAG_UPDATE")
	watcher:RegisterEvent("UPDATE_FACTION")
	watcher:SetScript("OnEvent", function(_, event)
		if event == "UPDATE_FACTION" then
			Client.InvalidateReputationCache()
			if bus then bus:Publish("client/reputation-changed", {}) end
			return
		end
		if event == "BANKFRAME_OPENED" then bankOpen = true end
		if event == "BANKFRAME_CLOSED" then bankOpen = false end
		if bankOpen and (event == "BANKFRAME_OPENED" or event == "BAG_UPDATE") then Client.CacheBankItems() end
		if bus then bus:Publish("client/bank-changed", { open = Client.IsBankAccessible(), event = event }) end
	end)
	return true
end

function Client.IsBankAccessible()
	return bankOpen or (BankFrame and BankFrame.IsShown and BankFrame:IsShown()) or false
end

function Client.GetStoredItemLink(bag, slot)
	if type(GetContainerItemLink) == "function" then
		local ok, link = pcall(GetContainerItemLink, bag, slot)
		if ok and link then return link end
		if not ok and bag ~= (BANK_CONTAINER or -1) then error(link) end
	end
	if bag == (BANK_CONTAINER or -1) and Client.IsBankAccessible() and type(BankButtonIDToInvSlotID) == "function" then
		local ok, inventorySlot = pcall(BankButtonIDToInvSlotID, slot, false)
		if ok and inventorySlot and GetInventoryItemLink then return GetInventoryItemLink("player", inventorySlot) end
	end
end

function Client.CacheBankItems()
	if not Client.IsBankAccessible() then return false end
	local items, slotCount, bagCount = {}, 0, 0
	local function readBag(bag)
		local ok, count = pcall(GetContainerNumSlots, bag)
		if not ok or type(count) ~= "number" then
			if bag == (BANK_CONTAINER or -1) then count = 28 else return end
		end
		if bag == (BANK_CONTAINER or -1) and count < 28 then count = 28 end
		slotCount = slotCount + count
		if bag ~= (BANK_CONTAINER or -1) and count > 0 then bagCount = bagCount + 1 end
		for slot = 1, count do
			local okLink, link = pcall(Client.GetStoredItemLink, bag, slot)
			if okLink and link then
				local where = bag == (BANK_CONTAINER or -1) and ("bank slot " .. slot) or ("bank bag " .. (bag - 4) .. " slot " .. slot)
				items[#items + 1] = { link = link, where = where, bag = bag, bagSlot = slot }
			end
		end
	end
	readBag(BANK_CONTAINER or -1)
	for bag = 5, 11 do readBag(bag) end
	bankCache = { items = items, slots = slotCount, bags = bagCount, valid = true }
	if bankPersistence and bankPersistence.SaveBankCache then bankPersistence.SaveBankCache(bankCache) end
	return true
end

function Client.GetBankCache()
	return bankCache.items, bankCache.slots, bankCache.bags, bankCache.valid
end

function Client.ResetBankCache()
	bankCache = { items = {}, slots = 0, bags = 0, valid = false }
	if bankPersistence and bankPersistence.ClearBankCache then bankPersistence.ClearBankCache() end
end

function Client.GetItemInfo(link)
	if type(GetItemInfo) ~= "function" then return nil end
	return GetItemInfo(link)
end

-- Item IDs are the catalogue source of truth; the client supplies locale-specific names.
function Client.GetItemName(itemID)
	if not itemID then return nil end
	local ok, name = pcall(Client.GetItemInfo, itemID)
	if not ok then return nil end
	if type(name) == "string" and name ~= "" then return name end
	-- In 3.3.5, item data may not be cached until a hyperlink is requested.
	-- Use the shared hidden tooltip so the client can fetch localized item data.
	local key = tostring(itemID)
	local tooltip = WeightsWatcherHiddenTooltip
	if not requestedItemNameIDs[key] and tooltip and type(tooltip.SetHyperlink) == "function" then
		requestedItemNameIDs[key] = true
		pcall(function()
			if tooltip.ClearLines then tooltip:ClearLines() end
			tooltip:SetHyperlink("item:" .. key)
		end)
		local retryOK, retryName = pcall(Client.GetItemInfo, itemID)
		if retryOK and type(retryName) == "string" and retryName ~= "" then return retryName end
	end
end

function Client.GetSpellName(spellID)
	if not spellID or type(GetSpellInfo) ~= "function" then return nil end
	local ok, name = pcall(GetSpellInfo, spellID)
	if ok then return name end
end

function Client.IsEquippableItem(link)
	return type(IsEquippableItem) == "function" and IsEquippableItem(link) or false
end

function Client.IsEquippedItem(link)
	return type(IsEquippedItem) == "function" and IsEquippedItem(link) or false
end

function Client.GetItemQualityColor(quality)
	if type(GetItemQualityColor) ~= "function" then return nil end
	return GetItemQualityColor(quality)
end

function Client.GetCursorPosition()
	if type(GetCursorPosition) ~= "function" then return nil end
	return GetCursorPosition()
end

function Client.IsShiftKeyDown()
	return type(IsShiftKeyDown) == "function" and IsShiftKeyDown() or false
end

function Client.InsertItemLink(link)
	if type(ChatEdit_InsertLink) ~= "function" then return false end
	return ChatEdit_InsertLink(link)
end

function Client.GetUIEffectiveScale()
	return UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
end

function Client.GetProfessionInfo(index)
	if type(GetProfessionInfo) ~= "function" then return nil end
	return GetProfessionInfo(index)
end

function Client.GetProfessions()
	if type(GetProfessions) ~= "function" then return nil end
	return GetProfessions()
end

local function professionNames(profession, spellID)
	local localized = type(GetSpellInfo) == "function" and spellID and GetSpellInfo(spellID)
	return profession, localized
end

function Client.HasProfession(profession, spellID)
	local names = { professionNames(profession, spellID) }
	local indices = { Client.GetProfessions() }
	for _, index in pairs(indices) do
		if index then
			local name = Client.GetProfessionInfo(index)
			for _, candidate in ipairs(names) do if candidate and name == candidate then return true end end
		end
	end
	if type(IsSpellKnown) == "function" and spellID and IsSpellKnown(spellID) then return true end
	if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
		for index = 1, GetNumSkillLines() do
			local name = GetSkillLineInfo(index)
			for _, candidate in ipairs(names) do if candidate and name == candidate then return true end end
		end
	end
	return false
end

function Client.GetProfessionSkill(profession, spellID)
	local names = { professionNames(profession, spellID) }
	local indices = { Client.GetProfessions() }
	for _, index in pairs(indices) do
		if index then
			local name, _, rank = Client.GetProfessionInfo(index)
			for _, candidate in ipairs(names) do
				if candidate and name == candidate and type(rank) == "number" then return rank end
			end
		end
	end
	if type(GetNumSkillLines) == "function" and type(GetSkillLineInfo) == "function" then
		for index = 1, GetNumSkillLines() do
			local name, _, _, rank = GetSkillLineInfo(index)
			for _, candidate in ipairs(names) do
				if candidate and name == candidate and type(rank) == "number" then return rank end
			end
		end
	end
end

function Client.HasProfessionAtSkill(profession, spellID, minimumSkill)
	local skill = Client.GetProfessionSkill(profession, spellID)
	return type(skill) == "number" and skill >= (minimumSkill or 1)
end

function Client.GetTalentInfo(...)
	if type(GetTalentInfo) ~= "function" then return nil end
	return GetTalentInfo(...)
end

function Client.GetNumTalents(...)
	if type(GetNumTalents) ~= "function" then return 0 end
	return GetNumTalents(...)
end

function Client.GetNumTalentTabs(...)
	if type(GetNumTalentTabs) ~= "function" then return 0 end
	return GetNumTalentTabs(...)
end

function Client.GetInventoryItemLink(unit, slot)
	if type(GetInventoryItemLink) ~= "function" then return nil end
	return GetInventoryItemLink(unit or "player", slot)
end

function Client.GetBankContainerID()
	return BANK_CONTAINER or -1
end

function Client.GetContainerNumSlots(bag)
	if type(GetContainerNumSlots) ~= "function" then return nil end
	return GetContainerNumSlots(bag)
end

function Client.GetContainerItemID(bag, slot)
	if type(GetContainerItemID) ~= "function" then return nil end
	return GetContainerItemID(bag, slot)
end

function Client.GetCharacterLevel()
	return type(UnitLevel) == "function" and UnitLevel("player") or 0
end

function Client.GetReputationStanding(factionName)
	if type(factionName) ~= "string" then return nil end
	if reputationCacheValid then
		local cached = reputationCache[factionName]
		return cached ~= false and cached or nil
	end
	if type(GetNumFactions) ~= "function" or type(GetFactionInfo) ~= "function" then return nil end
	local expandedHeaders = {}
	if type(ExpandFactionHeader) == "function" and type(CollapseFactionHeader) == "function" then
		-- Factions under collapsed reputation headers are absent from GetFactionInfo.
		-- Temporarily expand headers, then restore the user's original display state.
		local index, guard = 1, 0
		while index <= GetNumFactions() and guard < 1000 do
			guard = guard + 1
			local name, _, _, _, _, _, _, _, isHeader, isCollapsed = GetFactionInfo(index)
			if isHeader and isCollapsed then
				expandedHeaders[#expandedHeaders + 1] = name
				ExpandFactionHeader(index)
			else
				index = index + 1
			end
		end
	end
	for index = 1, GetNumFactions() do
		local name, _, standingID = GetFactionInfo(index)
		if name then reputationCache[name] = standingID or false end
	end
	for headerIndex = #expandedHeaders, 1, -1 do
		local headerName = expandedHeaders[headerIndex]
		for index = 1, GetNumFactions() do
			local name, _, _, _, _, _, _, _, isHeader, isCollapsed = GetFactionInfo(index)
			if name == headerName and isHeader and not isCollapsed then
				CollapseFactionHeader(index)
				break
			end
		end
	end
	reputationCacheValid = true
	local cached = reputationCache[factionName]
	return cached ~= false and cached or nil
end

function Client.GetLocalizedClassName()
	if type(UnitClass) ~= "function" then return nil end
	local name = UnitClass("player")
	return name
end

function Client.IsSpellKnown(spellID)
	return type(IsSpellKnown) == "function" and IsSpellKnown(spellID) or false
end

local function tooltipLines(link)
	local tooltip = WeightsWatcherHiddenTooltip
	if not tooltip or type(tooltip.SetHyperlink) ~= "function" then return {} end
	tooltip:ClearLines()
	tooltip:SetHyperlink(link)
	local lines = {}
	for index = 2, tooltip:NumLines() do
		local line = getglobal("WeightsWatcherHiddenTooltipTextLeft" .. index)
		lines[#lines + 1] = line and line.GetText and line:GetText() or ""
	end
	return lines
end

function Client.CanUseClassRestrictedItem(link)
	local localizedClass = Client.GetLocalizedClassName()
	if not localizedClass then return true end
	for _, text in ipairs(tooltipLines(link)) do
		local classes = text:match("^Classes: (.+)")
		if classes and not (", " .. classes .. ", "):find(", " .. localizedClass .. ", ", 1, true) then return false end
	end
	return true
end

function Client.IsUniqueItem(link)
	for _, text in ipairs(tooltipLines(link)) do if text:match("^Unique") then return true end end
	return false
end

function Client.GetClientBuild()
	if type(GetBuildInfo) ~= "function" then return nil end
	local version, build, _, interface = GetBuildInfo()
	return { version = version, build = build, interface = interface }
end

function Client.GetClientLocale()
	return type(GetLocale) == "function" and GetLocale() or nil
end

