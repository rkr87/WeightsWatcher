local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local UI = WeightsWatcher.UITheme
local currentClass, currentName, fields, targetFields, status

local function makeLabel(parent, text, size, color)
	local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI.ThemeFont(font, size or 13, false)
	font:SetTextColor(unpack(color or UI.theme.text))
	font:SetText(text)
	return font
end

local function statGroups(scale)
	local groups, seen = {}, {}
	local function walk(node, group)
		for _, entry in ipairs(node or {}) do
			local child = node[entry]
			if type(child) == "table" then
				walk(child, group)
			elseif type(child) ~= "string" and not seen[entry] then
				seen[entry] = true
				group.stats[#group.stats + 1] = entry
			end
		end
	end
	for _, category in ipairs(ww_trackedStats or {}) do
		local tree = ww_trackedStats[category]
		if type(tree) == "table" then
			local group = { name = category, stats = {} }
			walk(tree, group)
			if #group.stats > 0 then groups[#groups + 1] = group end
		end
	end
	local extra = {}
	for stat, value in pairs(scale) do
		if type(value) == "number" and not seen[stat] then extra[#extra + 1] = stat end
	end
	if #extra > 0 then
		table.sort(extra)
		groups[#groups + 1] = { name = "Other", stats = extra }
	end
	return groups
end

local function setStatus(key, parameters)
	status:SetText(key and Localise(key, parameters) or "")
end

function WeightsWatcher.CreateWeightsPage(parent)
	local page = CreateFrame("Frame", "WWWeightsPage", parent)
	page:SetAllPoints(parent)
	local top = CreateFrame("Frame", nil, page)
	top:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -14)
	top:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -14)
	top:SetHeight(48)
	UI.StylePanel(top, UI.theme.bg2, UI.theme.border)
	local profileLabel = makeLabel(top, Localise("weights.profile"), 12, UI.theme.muted)
	profileLabel:SetPoint("LEFT", top, "LEFT", 10, 0)
	local profileName = makeLabel(top, "", 14, UI.theme.accent)
	profileName:SetPoint("LEFT", profileLabel, "RIGHT", 12, 0)
	local previous = UI.CreateButton(top, nil, "‹", 32, 28, false)
	previous:SetPoint("RIGHT", top, "RIGHT", -48, 0)
	local next = UI.CreateButton(top, nil, "›", 32, 28, false)
	next:SetPoint("RIGHT", top, "RIGHT", -8, 0)

	local viewport = CreateFrame("ScrollFrame", "WWWeightScrollFrame", page)
	viewport:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -74)
	viewport:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -44, 58)
	local content = CreateFrame("Frame", nil, viewport)
	content:SetWidth(840)
	content:SetHeight(1)
	viewport:SetScrollChild(content)
	local up = UI.CreateButton(page, nil, "▲", 26, 26, false)
	up:SetPoint("TOPRIGHT", page, "TOPRIGHT", -12, -78)
	local down = UI.CreateButton(page, nil, "▼", 26, 26, false)
	down:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -12, 62)
	up:SetScript("OnClick", function() viewport:SetVerticalScroll(math.max(0, viewport:GetVerticalScroll() - 100)) end)
	down:SetScript("OnClick", function()
		local max = math.max(0, content:GetHeight() - viewport:GetHeight())
		viewport:SetVerticalScroll(math.min(max, viewport:GetVerticalScroll() + 100))
	end)
	viewport:EnableMouseWheel(true)
	viewport:SetScript("OnMouseWheel", function(_, delta)
		local max = math.max(0, content:GetHeight() - viewport:GetHeight())
		viewport:SetVerticalScroll(math.max(0, math.min(max, viewport:GetVerticalScroll() - delta * 48)))
	end)

	status = makeLabel(page, "", 11, UI.theme.muted)
	status:SetPoint("BOTTOMLEFT", page, "BOTTOMLEFT", 18, 21)
	local save = UI.CreateButton(page, nil, Localise("weights.save"), 118, 30, true)
	save:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -16, 12)

	local function selectedScale()
		return WeightsWatcher.Services.settings:GetCurrentScale()
	end
	local function clearRows()
		for _, child in ipairs({ content:GetChildren() }) do child:Hide(); child:SetParent(nil) end
		fields = {}
		targetFields = {}
	end
	local function drawScale()
		clearRows()
		local class, name, scale = selectedScale()
		currentClass, currentName = class, name
		profileName:SetText(name or "—")
		if not scale then content:SetHeight(1); setStatus("weights.empty"); return end
		local groups, y = statGroups(scale), -8
		for _, group in ipairs(groups) do
			local title = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			title:SetPoint("TOPLEFT", content, "TOPLEFT", 10, y)
			UI.ThemeFont(title, 13, true)
			title:SetTextColor(unpack(UI.theme.accent))
			title:SetText(ww_localization[group.name] or group.name)
			y = y - 27
			for index, stat in ipairs(group.stats) do
				local column = (index - 1) % 2
				local line = math.floor((index - 1) / 2)
				local rowY = y - line * 30
				local label = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				label:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + column * 405, rowY)
				label:SetWidth(260)
				UI.ThemeFont(label, 12, false)
				label:SetTextColor(unpack(UI.theme.text))
				label:SetText(ww_localization[stat] or stat)
				local input = CreateFrame("EditBox", nil, content)
				input:SetSize(96, 22)
				input:SetPoint("TOPLEFT", content, "TOPLEFT", 286 + column * 405, rowY + 4)
				input:SetAutoFocus(false)
				input:SetMaxLetters(16)
				input:SetJustifyH("RIGHT")
				input:SetText(tostring(scale[stat] or 0))
				UI.ThemeFont(input, 12, false)
				UI.StylePanel(input, UI.theme.bg3, UI.theme.border)
				input:SetTextInsets(5, 5, 0, 0)
				fields[stat] = input
			end
			y = y - math.ceil(#group.stats / 2) * 30 - 8
		end
		local targetTitle = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
		targetTitle:SetPoint("TOPLEFT", content, "TOPLEFT", 10, y)
		UI.ThemeFont(targetTitle, 13, true)
		targetTitle:SetTextColor(unpack(UI.theme.accent))
		targetTitle:SetText(Localise("targets.heading"))
		y = y - 32
		local targetLabels = {
			{ "hit", "targets.hit" }, { "spellhit", "targets.spellhit" },
			{ "rangedhit", "targets.rangedhit" }, { "expertise", "targets.expertise" },
			{ "arp", "targets.arp" }, { "defense", "targets.defense" },
			{ "priority", "targets.priority" },
		}
		local profile = WeightsWatcher.Services.settings:GetTargets(class, name) or { caps = {}, priority = 0 }
		for index, target in ipairs(targetLabels) do
			local column = (index - 1) % 2
			local line = math.floor((index - 1) / 2)
			local rowY = y - line * 30
			local label = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			label:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + column * 405, rowY)
			label:SetWidth(260)
			UI.ThemeFont(label, 12, false)
			label:SetTextColor(unpack(UI.theme.text))
			label:SetText(Localise(target[2]))
			local input = CreateFrame("EditBox", nil, content)
			input:SetSize(96, 22)
			input:SetPoint("TOPLEFT", content, "TOPLEFT", 286 + column * 405, rowY + 4)
			input:SetAutoFocus(false); input:SetMaxLetters(16); input:SetJustifyH("RIGHT")
			local value = target[1] == "priority" and (profile.priority or 0) or (profile.caps[target[1]] or 0)
			input:SetText(tostring(value)); UI.ThemeFont(input, 12, false)
			UI.StylePanel(input, UI.theme.bg3, UI.theme.border); input:SetTextInsets(5, 5, 0, 0)
			targetFields[target[1]] = input
		end
		y = y - math.ceil(#targetLabels / 2) * 30 - 8
		content:SetHeight(math.max(1, -y + 8))
		viewport:SetVerticalScroll(0)
		setStatus(nil)
	end
	local function saveScale()
		if not currentClass or not currentName then return false end
		local values = {}
		for stat, input in pairs(fields) do
			local value, reason = WeightRules.ParseNumber(input:GetText())
			if not value then setStatus("weights.invalid"); input:SetFocus(); return false, reason end
			values[stat] = value
		end
		local targets = {}
		for key, input in pairs(targetFields or {}) do
			local value, reason = WeightRules.ParseNumber(input:GetText())
			if not value or value < 0 then setStatus("targets.invalid"); input:SetFocus(); return false, reason end
			targets[key] = value
		end
		local ok, err = WeightsWatcher.Services.settings:SaveScale(currentClass, currentName, values)
		if not ok then setStatus(err and err.localisationKey or "weights.invalid"); return false end
		ok, err = WeightsWatcher.Services.settings:SaveTargets(currentClass, currentName, targets)
		if not ok then setStatus(err and err.localisationKey or "targets.invalid"); return false end
		setStatus("targets.saved", { profile = currentName })
		return true
	end
	local function cycleProfile(direction)
		local class = WeightsWatcher.playerClass
		local names = WeightsWatcher.Services.settings:GetScaleNames(class)
		if #names == 0 then return end
		local _, selected = selectedScale()
		local index = 1
		for i, name in ipairs(names) do if name == selected then index = i; break end end
		local target = ((index - 1 + direction) % #names) + 1
		if currentName and not saveScale() then return end
		WeightsWatcher.SetSelectedScale(names[target])
		drawScale()
		if WeightsWatcher.UpdateMainWindowContext then WeightsWatcher.UpdateMainWindowContext() end
	end
	previous:SetScript("OnClick", function() cycleProfile(-1) end)
	next:SetScript("OnClick", function() cycleProfile(1) end)
	save:SetScript("OnClick", saveScale)
	page:SetScript("OnShow", function()
		if WeightsWatcher.Services and WeightsWatcher.Services.settings then
			content:SetWidth(math.max(400, page:GetWidth() - 80))
			drawScale()
		end
	end)
	page:SetScript("OnSizeChanged", function()
		if WeightsWatcher.Services and WeightsWatcher.Services.settings then
			content:SetWidth(math.max(400, page:GetWidth() - 80))
			drawScale()
		end
	end)
	return page
end
