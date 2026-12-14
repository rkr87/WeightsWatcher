local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local UI = WeightsWatcher.UITheme
local currentClass, currentName, fields, targetFields, status
local drawScale, saveScale

local function makeLabel(parent, text, size, color)
	local font = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	UI.ThemeFont(font, size or 13, false)
	font:SetTextColor(unpack(color or UI.theme.text))
	font:SetJustifyH("LEFT")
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
	local catalogue = WeightsWatcher.Services.presentationData.GetTrackedStats()
	for _, category in ipairs(catalogue) do
		local tree = catalogue[category]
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
		groups[#groups + 1] = { name = Localise("weights.category.other"), stats = extra }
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
	top:SetHeight(54)
	UI.StylePanel(top, UI.theme.bg2, UI.theme.border)
	local profileLabel = makeLabel(top, Localise("weights.profile"), 12, UI.theme.muted)
	profileLabel:SetPoint("LEFT", top, "LEFT", 10, 0)
	local profileButton = UI.CreateButton(top, "WWProfileDropdownButton", "", 205, 30, false)
	profileButton:SetPoint("LEFT", profileLabel, "RIGHT", 8, 0)
	local createButton = UI.CreateButton(top, "WWCreateProfileButton", Localise("weights.new-profile"), 112, 30, false)
	createButton:SetPoint("RIGHT", top, "RIGHT", -8, 0)
	local function profileFlag(key, labelKey, width, relative, x)
		local button = CreateFrame("Button", nil, top)
		button:SetSize(width, 24); button:SetPoint("LEFT", relative, "RIGHT", x, 0)
		local box = CreateFrame("Frame", nil, button); box:SetSize(14, 14); box:SetPoint("LEFT", button, "LEFT", 1, 0)
		local enabledFill = UI.theme.success
		local disabledFill = { 0.34, 0.36, 0.36, 1 }
		UI.StylePanel(box, disabledFill, UI.theme.border)
		local label = makeLabel(button, Localise(labelKey), 11, UI.theme.text); label:SetPoint("LEFT", box, "RIGHT", 6, 0); label:SetPoint("RIGHT", button, "RIGHT", -2, 0)
		local function refresh()
			local flags = currentClass and currentName and WeightsWatcher.Services.settings:GetProfileDisplaySettings(currentClass, currentName)
			local enabled = flags and flags[key] ~= false or false
			UI.StylePanel(box, enabled and enabledFill or disabledFill, enabled and UI.theme.accent or UI.theme.border)
		end
		button:SetScript("OnClick", function()
			if not currentClass or not currentName then return end
			local flags = WeightsWatcher.Services.settings:GetProfileDisplaySettings(currentClass, currentName)
			WeightsWatcher.Services.settings:SaveProfileDisplaySetting(currentClass, currentName, key, not flags[key])
			refresh()
		end)
		return refresh, button
	end
	local refreshSetFlag, setFlagButton = profileFlag("includeInSet", "weights.include-in-set", 174, profileButton, 12)
	local refreshTooltipFlag = profileFlag("showInTooltips", "weights.show-in-tooltips", 182, setFlagButton, 4)

	local profileMenu = CreateFrame("Frame", "WWProfileDropdownMenu", page)
	profileMenu:SetWidth(250)
	profileMenu:SetFrameStrata("DIALOG")
	if page.GetFrameLevel and profileMenu.SetFrameLevel then
		local level = page:GetFrameLevel()
		if type(level) == "number" then profileMenu:SetFrameLevel(level + 20) end
	end
	UI.StylePanel(profileMenu, UI.theme.bg2, UI.theme.accent)
	profileMenu:SetPoint("TOPLEFT", profileButton, "BOTTOMLEFT", 0, 0)
	profileMenu:Hide()
	local menuRows = {}
	local newProfilePanel = CreateFrame("Frame", nil, page)
	newProfilePanel:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -70)
	newProfilePanel:SetPoint("TOPRIGHT", page, "TOPRIGHT", -16, -42)
	newProfilePanel:SetHeight(42)
	UI.StylePanel(newProfilePanel, UI.theme.bg2, UI.theme.accent)
	newProfilePanel:Hide()
	local profileNameLabel = makeLabel(newProfilePanel, Localise("weights.profile-name-label"), 12, UI.theme.muted)
	profileNameLabel:SetPoint("LEFT", newProfilePanel, "LEFT", 8, 0)
	local profileNameInput = CreateFrame("EditBox", "WWNewProfileName", newProfilePanel)
	profileNameInput:SetSize(250, 27)
	profileNameInput:SetPoint("LEFT", profileNameLabel, "RIGHT", 8, 0)
	profileNameInput:SetAutoFocus(false)
	profileNameInput:SetTextInsets(6, 6, 0, 0)
	UI.ThemeFont(profileNameInput, 13, false)
	UI.StylePanel(profileNameInput, UI.theme.bg3, UI.theme.border)
	local confirmProfile = UI.CreateButton(newProfilePanel, "WWConfirmCreateProfile", Localise("weights.create-profile"), 104, 27, true)
	confirmProfile:SetPoint("RIGHT", newProfilePanel, "RIGHT", -8, 0)
	local cancelProfile = UI.CreateButton(newProfilePanel, nil, Localise("weights.cancel-profile"), 84, 27, false)
	cancelProfile:SetPoint("RIGHT", confirmProfile, "LEFT", -6, 0)

	local viewport = CreateFrame("ScrollFrame", "WWWeightScrollFrame", page)
	viewport:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -78)
	viewport:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -42, 58)
	local content = CreateFrame("Frame", nil, viewport)
	content:SetWidth(840)
	content:SetHeight(1)
	viewport:SetScrollChild(content)
	local weightScrollBar, refreshWeightScroll = UI.CreateVerticalScrollBar(page, viewport, content)
	local function showCreateProfile(show)
		if show then newProfilePanel:Show(); profileNameInput:SetText(""); viewport:ClearAllPoints(); viewport:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -120)
		else newProfilePanel:Hide(); viewport:ClearAllPoints(); viewport:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -78) end
		viewport:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -42, 58)
		refreshWeightScroll()
	end
	createButton:SetScript("OnClick", function()
		if profileMenu:IsShown() then profileMenu:Hide() end
		showCreateProfile(not newProfilePanel:IsShown())
	end)
	cancelProfile:SetScript("OnClick", function() showCreateProfile(false) end)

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
	drawScale = function()
		clearRows()
		local class, name, scale = selectedScale()
		currentClass, currentName = class, name
		profileButton:SetText(name or Localise("weights.no-profile"))
		refreshSetFlag(); refreshTooltipFlag()
		if not scale then content:SetHeight(1); refreshWeightScroll(); setStatus("weights.empty"); return end
		local groups, y = statGroups(scale), -8
		local columnWidth = math.max(190, (content:GetWidth() - 40) / 3)
		for _, group in ipairs(groups) do
			local title = content:CreateFontString(nil, "OVERLAY", "GameFontNormal")
			title:SetPoint("TOPLEFT", content, "TOPLEFT", 10, y)
			UI.ThemeFont(title, 13, true)
			title:SetTextColor(unpack(UI.theme.accent))
			title:SetText(Localise(group.name))
			y = y - 27
			for index, stat in ipairs(group.stats) do
				local column = (index - 1) % 3
				local line = math.floor((index - 1) / 3)
				local rowY = y - line * 30
				local label = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
				label:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + column * columnWidth, rowY)
				label:SetWidth(columnWidth - 112)
				label:SetJustifyH("LEFT")
				UI.ThemeFont(label, 12, false)
				label:SetTextColor(unpack(UI.theme.text))
				label:SetText(Localise(stat))
				local input = CreateFrame("EditBox", nil, content)
				input:SetSize(82, 22)
				input:SetPoint("TOPLEFT", content, "TOPLEFT", columnWidth - 92 + column * columnWidth, rowY + 4)
				input:SetAutoFocus(false)
				input:SetJustifyH("RIGHT")
				input:SetText(tostring(scale[stat] or 0))
				UI.ThemeFont(input, 12, false)
				UI.StylePanel(input, UI.theme.bg3, UI.theme.border)
				input:SetTextInsets(5, 5, 0, 0)
				fields[stat] = input
			end
			y = y - math.ceil(#group.stats / 3) * 30 - 8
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
			local column = (index - 1) % 3
			local line = math.floor((index - 1) / 3)
			local rowY = y - line * 30
			local label = content:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
			label:SetPoint("TOPLEFT", content, "TOPLEFT", 16 + column * columnWidth, rowY)
			label:SetWidth(columnWidth - 112)
			label:SetJustifyH("LEFT")
			UI.ThemeFont(label, 12, false)
			label:SetTextColor(unpack(UI.theme.text))
			label:SetText(Localise(target[2]))
			local input = CreateFrame("EditBox", nil, content)
			input:SetSize(82, 22)
			input:SetPoint("TOPLEFT", content, "TOPLEFT", columnWidth - 92 + column * columnWidth, rowY + 4)
			input:SetAutoFocus(false); input:SetJustifyH("RIGHT")
			local value = target[1] == "priority" and (profile.priority or 0) or (profile.caps[target[1]] or 0)
			input:SetText(tostring(value)); UI.ThemeFont(input, 12, false)
			UI.StylePanel(input, UI.theme.bg3, UI.theme.border); input:SetTextInsets(5, 5, 0, 0)
			targetFields[target[1]] = input
		end
		y = y - math.ceil(#targetLabels / 3) * 30 - 8
		content:SetHeight(math.max(1, -y + 8))
		viewport:SetVerticalScroll(0)
		refreshWeightScroll()
		setStatus(nil)
	end
	saveScale = function()
		if not currentClass or not currentName then return false end
		local rawWeights, rawTargets = {}, {}
		for stat, input in pairs(fields) do rawWeights[stat] = input:GetText() end
		for key, input in pairs(targetFields or {}) do rawTargets[key] = input:GetText() end
		local ok, err = WeightsWatcher.Services.settings:SaveProfileInputs(currentClass, currentName, rawWeights, rawTargets)
		if not ok then
			setStatus(err and err.localisationKey or "weights.invalid")
			local inputs = err and err.section == "target" and targetFields or fields
			local input = err and err.field and inputs and inputs[err.field]
			if input then input:SetFocus() end
			return false, err and err.code
		end
		setStatus("targets.saved", { profile = currentName })
		return true
	end
	local function refreshProfileMenu()
		for _, child in ipairs(menuRows) do child:Hide(); child:SetParent(nil) end
		menuRows = {}
		local class = WeightsWatcher.playerClass
		local names = WeightsWatcher.Services.settings:GetScaleNames(class)
		profileMenu:SetHeight(math.max(30, #names * 28 + 8))
		local _, selectedName = selectedScale()
		profileButton:SetText(selectedName or Localise("weights.no-profile"))
		for index, name in ipairs(names) do
			local entry = UI.CreateButton(profileMenu, nil, name, 240, 26, name == selectedName)
			entry:SetPoint("TOPLEFT", profileMenu, "TOPLEFT", 5, -4 - (index - 1) * 28)
			entry:SetPoint("TOPRIGHT", profileMenu, "TOPRIGHT", -5, -4 - (index - 1) * 28)
			entry:SetScript("OnClick", function()
				if name ~= currentName and currentName and not saveScale() then return end
				WeightsWatcher.SetSelectedScale(name)
				profileMenu:Hide()
				drawScale()
				refreshProfileMenu()
			end)
			menuRows[#menuRows + 1] = entry
		end
	end
	profileButton:SetScript("OnClick", function()
		refreshProfileMenu()
		if profileMenu:IsShown() then profileMenu:Hide() else profileMenu:Show() end
	end)
	local function createProfile()
		local name = profileNameInput:GetText() or ""
		if currentName and not saveScale() then return end
		local ok, profileName = WeightsWatcher.Services.settings:CreateProfile(WeightsWatcher.playerClass, name, currentName)
		if not ok then setStatus(profileName and profileName.localisationKey or "weights.profile-name-invalid"); return end
		WeightsWatcher.SetSelectedScale(profileName)
		showCreateProfile(false)
		drawScale()
		refreshProfileMenu()
		setStatus("weights.profile-created", { profile = currentName })
	end
	confirmProfile:SetScript("OnClick", createProfile)
	profileNameInput:SetScript("OnEnterPressed", function(self) createProfile(); self:ClearFocus() end)
	save:SetScript("OnClick", saveScale)
	page:SetScript("OnShow", function()
		if WeightsWatcher.Services and WeightsWatcher.Services.settings then
			content:SetWidth(math.max(400, page:GetWidth() - 72))
			drawScale()
			refreshProfileMenu()
		end
	end)
	page:SetScript("OnSizeChanged", function()
		if WeightsWatcher.Services and WeightsWatcher.Services.settings then
			content:SetWidth(math.max(400, page:GetWidth() - 72))
			drawScale()
			refreshProfileMenu()
		end
	end)
	return page
end
