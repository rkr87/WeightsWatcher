local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local UI = WeightsWatcher.UITheme

local function makeLabel(parent, text, size, color)
	local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI.ThemeFont(font, size or 13, false)
	font:SetTextColor(unpack(color or UI.theme.text))
	font:SetText(text)
	return font
end

local function makeHeading(parent, key, y)
	local line = CreateFrame("Frame", nil, parent)
	line:SetPoint("TOPLEFT", parent, "TOPLEFT", 18, y)
	line:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -18, y)
	line:SetHeight(28)
	local label = makeLabel(line, Localise(key), 13, UI.theme.accent)
	label:SetPoint("LEFT", line, "LEFT", 2, 0)
	return line
end

local function makeToggle(parent, key, labelKey, y, setOption)
	local row = CreateFrame("Button", nil, parent)
	row:SetSize(570, 32)
	row:SetPoint("TOPLEFT", parent, "TOPLEFT", 20, y)
	local box = CreateFrame("Frame", nil, row)
	box:SetSize(19, 19)
	box:SetPoint("LEFT", row, "LEFT", 2, 0)
	UI.StylePanel(box, UI.theme.bg3, UI.theme.border)
	local mark = box:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	mark:SetPoint("CENTER", box, "CENTER", 0, 0)
	UI.ThemeFont(mark, 15, true)
	mark:SetTextColor(unpack(UI.theme.success))
	local text = makeLabel(row, Localise(labelKey), 13, UI.theme.text)
	text:SetPoint("LEFT", box, "RIGHT", 12, 0)
	text:SetWidth(500)
	local function currentValue()
		if setOption then return WeightsWatcher.Services.settings:GetSetOptions()[setOption] and true or false end
		local value = WeightsWatcher.Services.settings:GetOptions()
		for _, part in ipairs(key or {}) do value = type(value) == "table" and value[part] or nil end
		return value and true or false
	end
	local function refresh()
		local active = currentValue()
		mark:SetText(active and "✓" or "")
		UI.StylePanel(box, active and UI.theme.bg2 or UI.theme.bg3, active and UI.theme.accent or UI.theme.border)
	end
	row:SetScript("OnClick", function()
		if setOption then WeightsWatcher.Services.settings:SaveSetOption(setOption, not currentValue())
		else WeightsWatcher.Services.settings:SaveOption(key, not currentValue()) end
		for _, update in ipairs(parent._toggleRefreshes or {}) do update() end
	end)
	row:SetScript("OnEnter", function() UI.StylePanel(box, UI.theme.bg2, UI.theme.accentHover) end)
	row:SetScript("OnLeave", refresh)
	return refresh
end

function WeightsWatcher.CreateConfigurationPage(parent)
	local page = CreateFrame("Frame", "WWConfigurationPage", parent)
	page:SetAllPoints(parent)
	local card = CreateFrame("Frame", nil, page)
	card:SetPoint("TOPLEFT", page, "TOPLEFT", 18, -14)
	card:SetPoint("TOPRIGHT", page, "TOPRIGHT", -18, -14)
	card:SetHeight(42)
	UI.StylePanel(card, UI.theme.bg2, UI.theme.border)
	local cardLabel = makeLabel(card, Localise("configuration.heading"), 15, UI.theme.accent)
	cardLabel:SetPoint("LEFT", card, "LEFT", 12, 0)
	local scroll = CreateFrame("ScrollFrame", "WWConfigurationScrollFrame", page)
	scroll:SetPoint("TOPLEFT", page, "TOPLEFT", 14, -68)
	scroll:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -42, 12)
	scroll:EnableMouseWheel(true)
	local content = CreateFrame("Frame", nil, scroll)
	content:SetSize(820, 1)
	scroll:SetScrollChild(content)
	local up = UI.CreateButton(page, "WWConfigurationScrollUp", "▲", 24, 24, false)
	up:SetPoint("TOPRIGHT", page, "TOPRIGHT", -10, -72)
	local down = UI.CreateButton(page, "WWConfigurationScrollDown", "▼", 24, 24, false)
	down:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -10, 14)
	local refreshes, y = {}, -8
	content._toggleRefreshes = refreshes
	local function addToggle(key, label, setOption)
		refreshes[#refreshes + 1] = makeToggle(content, key, label, y, setOption)
		y = y - 34
	end
	local function addHeading(key)
		makeHeading(content, key, y)
		y = y - 30
	end
	addToggle({"tooltip", "normalizeWeights"}, "configuration.normalize")
	addToggle({"tooltip", "showDifferences"}, "configuration.differences")
	addToggle({"tooltip", "hideHints"}, "configuration.hints")
	addToggle(nil, "configuration.setCompare", "enabled")
	addHeading("configuration.gemBehaviour")
	addToggle({"gems", "breakSocketColors"}, "configuration.breakSockets")
	addToggle({"gems", "neverBreakSocketColors"}, "configuration.neverBreakSockets")
	addHeading("configuration.gemTypes")
	addToggle({"gems", "types", "Normal"}, "configuration.type.normal")
	addToggle({"gems", "types", "Unique-Equipped"}, "configuration.type.unique")
	addToggle({"gems", "types", "Jewelcrafter-Only"}, "configuration.type.jewelcrafting")
	addHeading("configuration.gemSources")
	for _, source in ipairs({"Vendor", "PVP-Vendor", "Crafted", "Procced", "Drop", "Quest"}) do
		addToggle({"gems", "sources", source}, "configuration.source." .. source)
	end
	local quality = CreateFrame("Frame", nil, content)
	quality:SetPoint("TOPLEFT", content, "TOPLEFT", 20, y - 2)
	quality:SetSize(570, 40)
	local qualityLabel = makeLabel(quality, Localise("configuration.quality"), 13, UI.theme.text)
	qualityLabel:SetPoint("LEFT", quality, "LEFT", 2, 0)
	local qualityValue = makeLabel(quality, "", 13, UI.theme.accent)
	qualityValue:SetPoint("RIGHT", quality, "RIGHT", -72, 0)
	local previous = UI.CreateButton(quality, nil, "‹", 28, 26, false)
	previous:SetPoint("RIGHT", qualityValue, "LEFT", -8, 0)
	local next = UI.CreateButton(quality, nil, "›", 28, 26, false)
	next:SetPoint("RIGHT", quality, "RIGHT", -2, 0)
	local function refreshQuality()
		local options = WeightsWatcher.Services.settings:GetOptions()
		local index = options and options.gems and options.gems.qualityLimit or 1
		qualityValue:SetText((ww_gemQualityNames and ww_gemQualityNames[index]) or tostring(index))
	end
	local function changeQuality(delta)
		local options = WeightsWatcher.Services.settings:GetOptions()
		local names = ww_gemQualityNames or {}
		local count = #names
		if count == 0 then return end
		local index = math.max(1, math.min(count, (options.gems.qualityLimit or 1) + delta))
		WeightsWatcher.Services.settings:SaveOption({"gems", "qualityLimit"}, index)
		refreshQuality()
	end
	previous:SetScript("OnClick", function() changeQuality(-1) end)
	next:SetScript("OnClick", function() changeQuality(1) end)
	y = y - 48
	content:SetHeight(math.max(1, -y + 8))
	local function scrollBy(amount)
		local max = math.max(0, content:GetHeight() - scroll:GetHeight())
		scroll:SetVerticalScroll(math.max(0, math.min(max, scroll:GetVerticalScroll() + amount)))
	end
	up:SetScript("OnClick", function() scrollBy(-100) end)
	down:SetScript("OnClick", function() scrollBy(100) end)
	scroll:SetScript("OnMouseWheel", function(_, delta) scrollBy(-delta * 48) end)
	page:SetScript("OnShow", function()
		for _, refresh in ipairs(refreshes) do refresh() end
		refreshQuality()
		scroll:SetVerticalScroll(0)
	end)
	return page
end
