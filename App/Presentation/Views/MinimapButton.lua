local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function WeightsWatcher.CreateMinimapButton()
	if WeightsWatcherMinimapButton or not Minimap then return WeightsWatcherMinimapButton end
	local button = CreateFrame("Button", "WeightsWatcherMinimapButton", Minimap)
	button:SetSize(32, 32)
	button:SetFrameStrata("MEDIUM")
	button:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 8)
	button:SetMovable(true)
	button:EnableMouse(true)
	button:RegisterForClicks("LeftButtonUp")
	button:RegisterForDrag("LeftButton")
	local icon = button:CreateTexture(nil, "ARTWORK")
	icon:SetTexture("Interface\\Icons\\INV_Misc_Gear_01")
	icon:SetSize(20, 20)
	icon:SetPoint("CENTER", button, "CENTER", 0, 0)
	local border = button:CreateTexture(nil, "OVERLAY")
	border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	border:SetSize(54, 54)
	border:SetPoint("TOPLEFT", button, "TOPLEFT", 0, 0)
	local settings=WeightsWatcher.Services and WeightsWatcher.Services.settings
	local function position()
		local angle = settings and settings.GetMinimapAngle and settings.GetMinimapAngle() or 225
		local radians = math.rad(angle)
		local radius = 80
		button:ClearAllPoints()
		button:SetPoint("CENTER", Minimap, "CENTER", math.cos(radians) * radius, math.sin(radians) * radius)
	end
	button:SetScript("OnClick", function(_, mouseButton)
		if mouseButton == "LeftButton" and WeightsWatcher.OpenMainWindow then
			WeightsWatcher.OpenMainWindow("set")
		end
	end)
	button:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText(Localise("minimap.tooltip"), 1, 1, 1)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function() GameTooltip:Hide() end)
	button:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", function()
		local x, y = WeightsWatcher.Services.client.GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		local centerX, centerY = Minimap:GetCenter()
		local angle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX)) % 360
		if settings and settings.SaveMinimapAngle then settings.SaveMinimapAngle(angle) end
		position()
	end) end)
	button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	position()
	return button
end
