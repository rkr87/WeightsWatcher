local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local UI = WeightsWatcher.UITheme

local function makeLabel(parent, text, size, color)
	local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI.ThemeFont(font, size or 14, true)
	font:SetTextColor(unpack(color or UI.theme.text))
	font:SetJustifyH("LEFT")
	font:SetText(text)
	return font
end

local function valueAt(root, path)
	local value = root
	for _, key in ipairs(path or {}) do value = type(value) == "table" and value[key] or nil end
	return value
end

function WeightsWatcher.CreateConfigurationPage(parent)
	local page = CreateFrame("Frame", "WWConfigurationPage", parent)
	page:SetAllPoints(parent)
	local scroll = CreateFrame("ScrollFrame", "WWConfigurationScrollFrame", page)
	scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 14, -14)
	scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -38, 12)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(800, 1)
	scroll:SetScrollChild(content)
	local columns = { CreateFrame("Frame", nil, content), CreateFrame("Frame", nil, content) }
	local columnIndex, activeColumn = 1, nil
	columns[1]:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	columns[2]:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
	activeColumn = columns[1]
	local scrollBar, refreshScroll = UI.CreateVerticalScrollBar(page, scroll, content)

	local y, refreshes, activeMenu = -8, {}, nil
	local columnHeights = { 0, 0 }
	local function nextColumn()
		columnHeights[columnIndex] = -y
		columnIndex = columnIndex + 1
		activeColumn = columns[columnIndex]
		y = -8
	end
	content._toggleRefreshes = refreshes
	local function addHeading(key)
		local row = CreateFrame("Frame", nil, activeColumn)
		row:SetPoint("TOPLEFT", activeColumn, "TOPLEFT", 18, y)
		row:SetPoint("TOPRIGHT", activeColumn, "TOPRIGHT", -18, y)
		row:SetHeight(25)
		UI.StylePanel(row, UI.theme.bg2, UI.theme.border)
		local label = makeLabel(row, Localise(key), 13, UI.theme.accent)
		label:SetPoint("LEFT", row, "LEFT", 9, 0)
		y = y - 31
	end
	local function addToggle(path, labelKey, setOption, indent)
		local row = CreateFrame("Button", nil, activeColumn)
		row:SetPoint("TOPLEFT", activeColumn, "TOPLEFT", 20 + (indent or 0), y)
		row:SetPoint("TOPRIGHT", activeColumn, "TOPRIGHT", -12, y)
		row:SetHeight(30)
		local box = CreateFrame("Frame", nil, row)
		box:SetSize(14, 14)
		box:SetPoint("LEFT", row, "LEFT", 2, 0)
		local mark = box:CreateTexture(nil, "OVERLAY")
		mark:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
		mark:SetPoint("CENTER", box, "CENTER", 0, 0)
		mark:SetSize(14, 14)
		UI.StyleCheckBox(box, false, false)
		local label = makeLabel(row, Localise(labelKey), 13, UI.theme.text)
		label:SetPoint("LEFT", box, "RIGHT", 10, 0)
		label:SetPoint("RIGHT", row, "RIGHT", -8, 0)
		local function current()
			if setOption then return WeightsWatcher.Services.settings:GetSetOptions()[setOption] and true or false end
			return valueAt(WeightsWatcher.Services.settings:GetOptions(), path) and true or false
		end
		local function refresh()
			local enabled = current()
			UI.StyleCheckBox(box, enabled, false)
			if enabled then mark:Show() else mark:Hide() end
		end
		row:SetScript("OnClick", function()
			if setOption then WeightsWatcher.Services.settings:SaveSetOption(setOption, not current())
			else WeightsWatcher.Services.settings:SaveOption(path, not current()) end
			for _, update in ipairs(refreshes) do update() end
		end)
		row:SetScript("OnEnter", function() UI.StyleCheckBox(box, current(), true) end)
		row:SetScript("OnLeave", refresh)
		refreshes[#refreshes + 1] = refresh
		y = y - 31
	end
	local function addChoice(path, labelKey, values, displayValue, onChoose)
		local row = CreateFrame("Frame", nil, activeColumn)
		row:SetPoint("TOPLEFT", activeColumn, "TOPLEFT", 20, y)
		row:SetPoint("TOPRIGHT", activeColumn, "TOPRIGHT", -12, y)
		row:SetHeight(34)
		local label = makeLabel(row, Localise(labelKey), 13, UI.theme.text)
		label:SetPoint("LEFT", row, "LEFT", 2, 0)
		local choiceWidth = math.min(180, math.max(100, (row:GetWidth() or 320) * 0.48))
		local button = UI.CreateButton(row, nil, "", choiceWidth, 27, false)
		button:SetPoint("RIGHT", row, "RIGHT", 0, 0)
		label:SetPoint("RIGHT", button, "LEFT", -6, 0)
		local menu = CreateFrame("Frame", nil, page)
		menu:SetWidth(choiceWidth)
		menu:SetHeight(#values * 25 + 8)
		menu:SetPoint("TOPLEFT", button, "BOTTOMLEFT", 0, 0)
		menu:SetFrameStrata("DIALOG")
		if page.GetFrameLevel and menu.SetFrameLevel then
			local level = page:GetFrameLevel()
			if type(level) == "number" then menu:SetFrameLevel(level + 20) end
		end
		UI.StylePanel(menu, UI.theme.bg2, UI.theme.accent)
		menu:Hide()
		local optionButtons = {}
		for index, option in ipairs(values) do
			local entry = UI.CreateButton(menu, nil, displayValue and displayValue(option) or (ww_dropdownOptions and ww_dropdownOptions[option]) or tostring(option), choiceWidth - 10, 23, false)
			entry:SetPoint("TOPLEFT", menu, "TOPLEFT", 5, -4 - (index - 1) * 25)
			entry:SetPoint("TOPRIGHT", menu, "TOPRIGHT", -5, -4 - (index - 1) * 25)
			entry:SetScript("OnClick", function()
				if onChoose then onChoose(option) else WeightsWatcher.Services.settings:SaveOption(path, option) end
				menu:Hide()
				if activeMenu == menu then activeMenu = nil end
				button:SetText(displayValue and displayValue(option) or (ww_dropdownOptions and ww_dropdownOptions[option]) or tostring(option))
				refreshScroll()
			end)
			optionButtons[#optionButtons + 1] = { button = entry, value = option }
		end
		local function refresh()
			local selected = valueAt(WeightsWatcher.Services.settings:GetOptions(), path)
			local text = displayValue and displayValue(selected) or (ww_dropdownOptions and ww_dropdownOptions[selected]) or tostring(selected or "")
			button:SetText(text)
		end
		button:SetScript("OnClick", function()
			if activeMenu and activeMenu ~= menu then activeMenu:Hide() end
			if menu:IsShown() then menu:Hide(); activeMenu = nil else menu:Show(); activeMenu = menu end
		end)
		y = y - 36
		return refresh
	end

	addHeading("configuration.calculation")
	addToggle({ "tooltip", "normalizeWeights" }, "configuration.normalize")
	local uptimeRow = CreateFrame("Frame", nil, activeColumn)
	uptimeRow:SetPoint("TOPLEFT", activeColumn, "TOPLEFT", 20, y)
	uptimeRow:SetPoint("TOPRIGHT", activeColumn, "TOPRIGHT", -12, y)
	uptimeRow:SetHeight(34)
	local uptimeInput = CreateFrame("EditBox", nil, uptimeRow)
	uptimeInput:EnableMouse(true)
	uptimeInput:SetScript("OnEnter", function(self) GameTooltip:SetOwner(self, "ANCHOR_TOP"); GameTooltip:SetText("This percentage scales parsed use effects with a duration and cooldown: duration divided by cooldown, multiplied by this value. It does not change enchant or equipment-proc estimates; those are stored as average stats in their catalogs.", 1, 1, 1, true); GameTooltip:Show() end)
	uptimeInput:SetScript("OnLeave", function() GameTooltip:Hide() end)
	uptimeInput:SetSize(72, 26)
	uptimeInput:SetPoint("RIGHT", uptimeRow, "RIGHT", -8, 0)
	local uptimeLabel = makeLabel(uptimeRow, Localise("configuration.uptime"), 13, UI.theme.text)
	uptimeLabel:SetPoint("LEFT", uptimeRow, "LEFT", 2, 0)
	uptimeLabel:SetPoint("RIGHT", uptimeInput, "LEFT", -8, 0)
	uptimeInput:SetAutoFocus(false)
	uptimeInput:SetJustifyH("RIGHT")
	UI.ThemeFont(uptimeInput, 13, false)
	UI.StylePanel(uptimeInput, UI.theme.bg3, UI.theme.border)
	uptimeInput:SetTextInsets(6, 6, 0, 0)
	local uptimeStatus = makeLabel(uptimeRow, "", 10, UI.theme.error)
	uptimeStatus:SetPoint("TOPLEFT", uptimeRow, "BOTTOMLEFT", 2, -1)
	local function refreshUptime()
		local options = WeightsWatcher.Services.settings:GetOptions()
		uptimeInput:SetText(tostring(math.floor(((options.useEffects.uptimeRatio or 0) * 100) + 0.5)))
		uptimeStatus:SetText("")
	end
	local function saveUptime()
		local saved, failure = WeightsWatcher.Services.settings:SaveUptimePercent(uptimeInput:GetText())
		if not saved then
			uptimeStatus:SetText(Localise(failure.localisationKey, { limit = EFFECT_UPTIME_PERCENT_LIMIT }))
			return false, failure.code
		end
		uptimeStatus:SetText("")
		return true
	end
	uptimeInput:SetScript("OnEnterPressed", function(self) saveUptime(); self:ClearFocus() end)
	uptimeInput:SetScript("OnEditFocusLost", saveUptime)
	refreshes[#refreshes + 1] = refreshUptime
	y = y - 52
	local maximumGemTier = GemCatalog and GemCatalog.GetMaximumTier and GemCatalog.GetMaximumTier() or 7
	local qualityValues = { maximumGemTier, 0 }
	refreshes[#refreshes + 1] = addChoice({ "gems", "qualityLimit" }, "configuration.gemTier", qualityValues,
		function(value)
			if tonumber(value) == 0 then return Localise("configuration.gemTier.topOnly") end
			return Localise("configuration.gemTier.all")
		end,
		function(value) WeightsWatcher.Services.settings:SaveOption({ "gems", "qualityLimit" }, value) end)
	addHeading("configuration.gemTypes")
	addToggle({ "gems", "types", "Normal" }, "configuration.type.normal")
	addToggle({ "gems", "types", "Unique-Equipped" }, "configuration.type.unique")
	addHeading("configuration.gemSources")
	for _, source in ipairs({ "Vendor", "PVP-Vendor", "Crafted", "Procced", "Drop", "Quest" }) do
		addToggle({ "gems", "sources", source }, "configuration.source." .. source)
	end
	nextColumn()
	addHeading("configuration.socketPreferences")
	addToggle({ "gems", "breakSocketColors" }, "configuration.breakSockets")
	addToggle({ "gems", "neverBreakSocketColors" }, "configuration.neverBreakSockets")
	addHeading("configuration.tooltipDisplay")
	local keyValues = {}
	for index, value in ipairs(WeightsWatcher.Services.presentationData.GetKeyDetectors()) do keyValues[index] = value end
	local classValues = {}
	for index, value in ipairs(ww_classNameOptions or {}) do classValues[index] = value end
	for _, row in ipairs({
		{ "showWeights", "configuration.showWeights" },
		{ "showIdealWeights", "configuration.showIdealWeights" },
		{ "showIdealGems", "configuration.showIdealGems" },
		{ "showAlternateGems", "configuration.showAlternateGems" },
		{ "showIdealGemStats", "configuration.showIdealGemStats" },
	}) do
		refreshes[#refreshes + 1] = addChoice({ "tooltip", row[1] }, row[2], keyValues)
	end
	refreshes[#refreshes + 1] = addChoice({ "tooltip", "showClassNames" }, "configuration.showClassNames", classValues)
	addToggle({ "tooltip", "hideHints" }, "configuration.hints")
	refreshes[#refreshes + 1] = addChoice({ "tooltip", "showDebugInfo" }, "configuration.showDebugInfo", keyValues)
	addToggle({ "tooltip", "showDifferences" }, "configuration.differences")
	addToggle(nil, "configuration.setCompare", "enabled", 18)

	columnHeights[columnIndex] = -y
	content:SetHeight(math.max(1, math.max(columnHeights[1], columnHeights[2]) + 20))
	columns[1]:SetHeight(content:GetHeight())
	columns[2]:SetHeight(content:GetHeight())
	local function updateWidth()
		local width = math.max(420, page:GetWidth() - 68)
		content:SetWidth(width)
		local columnWidth = math.max(200, (width - 16) / 2)
		columns[1]:SetWidth(columnWidth)
		columns[2]:SetWidth(columnWidth)
		columns[2]:ClearAllPoints()
		columns[2]:SetPoint("TOPLEFT", content, "TOPLEFT", columnWidth + 16, 0)
		refreshScroll()
	end
	page:SetScript("OnShow", function()
		for _, refresh in ipairs(refreshes) do refresh() end
		updateWidth()
		scroll:SetVerticalScroll(0)
		refreshScroll()
	end)
	page:SetScript("OnSizeChanged", updateWidth)
	return page
end
