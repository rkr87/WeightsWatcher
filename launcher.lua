-- Minimap launcher and target controls embedded in the existing weights editor.
local button=CreateFrame('Button','WWMinimapButton',Minimap)
button:SetWidth(32); button:SetHeight(32); button:SetFrameStrata('MEDIUM')
button:SetNormalTexture('Interface\\Icons\\INV_Misc_Spyglass_03')
button:SetHighlightTexture('Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight')
local icon=button:GetNormalTexture(); icon:SetTexCoord(0.07,0.93,0.07,0.93); icon:SetPoint('CENTER'); icon:SetWidth(20); icon:SetHeight(20)
local border=button:CreateTexture(nil,'OVERLAY'); border:SetTexture('Interface\\Minimap\\MiniMap-TrackingBorder'); border:SetWidth(54); border:SetHeight(54); border:SetPoint('TOPLEFT',0,0)
local function place(angle)
 button:ClearAllPoints(); button:SetPoint('CENTER',Minimap,'CENTER',math.cos(angle)*80,math.sin(angle)*80)
end
button:RegisterForClicks('LeftButtonUp','RightButtonUp'); button:RegisterForDrag('LeftButton')
button:SetScript('OnDragStart',function(self)
 self.dragging=true
 self:SetScript('OnUpdate',function(self)
  local x,y=GetCursorPosition(); local scale=Minimap:GetEffectiveScale(); local cx,cy=Minimap:GetCenter()
  local angle=math.atan2(y/scale-cy,x/scale-cx); place(angle)
  ww_setOptions=ww_setOptions or {}; ww_setOptions.minimapAngle=angle
 end)
end)
button:SetScript('OnDragStop',function(self) self:SetScript('OnUpdate',nil); self.dragging=false end)
button:SetScript('OnEvent',function() place((ww_setOptions and ww_setOptions.minimapAngle) or 2.5) end)
button:RegisterEvent('PLAYER_LOGIN'); place(2.5)
button:SetScript('OnEnter',function(self) GameTooltip:SetOwner(self,'ANCHOR_LEFT'); GameTooltip:SetText('WeightsWatcher'); GameTooltip:AddLine('Left-click: Gear Advisor; right-click: menu. Drag to move.',1,1,1); GameTooltip:Show() end)
button:SetScript('OnLeave',function() GameTooltip:Hide() end)
local menu=CreateFrame('Frame','WWMinimapMenu',UIParent)
menu:SetWidth(200); menu:SetHeight(188); menu:SetPoint('TOPRIGHT',Minimap,'BOTTOMRIGHT',0,-4); menu:SetFrameStrata('DIALOG')
menu:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',tile=true,tileSize=32,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}}); menu:Hide()
local function makeButton(parent,text,y,callback)
 local b=CreateFrame('Button',nil,parent,'UIPanelButtonTemplate'); b:SetWidth(170); b:SetHeight(22); b:SetPoint('TOP',0,y); b:SetText(text); b:SetScript('OnClick',callback); return b
end
makeButton(menu,'Gear Advisor settings',-12,function() menu:Hide(); ww_commandHandler('config') end)
makeButton(menu,'Weights & targets',-40,function() menu:Hide(); ww_commandHandler('weights') end)
local toggle
toggle=makeButton(menu,'Set comparison',-68,function() local on=ww_setOptions and ww_setOptions.enabled; WeightsWatcher.SetCommand('setcompare '..(on and 'off' or 'on')); toggle:SetText('Set comparison: '..(not on and 'On' or 'Off')) end)
makeButton(menu,'Recommend set',-96,function() menu:Hide(); WeightsWatcher.BestSet() end)
makeButton(menu,'View last sets',-124,function() menu:Hide(); WeightsWatcher.ShowBestSetResults() end)
makeButton(menu,'Close',-152,function() menu:Hide() end)
button:SetScript('OnClick',function(self,which)
 if which=='RightButton' then if menu:IsShown() then menu:Hide() else toggle:SetText('Set comparison: '..((ww_setOptions and ww_setOptions.enabled) and 'On' or 'Off')); menu:Show() end
 else menu:Hide(); ww_commandHandler('weights') end
end)

local panel=ww_weights.rightPanel
local rows={{'hit','Hit'}, {'spellhit','Spell hit'}, {'rangedhit','Ranged hit'}, {'expertise','Expertise'}, {'arp','Armor pen'}, {'defense','Defense'}, {'priority','Penalty'}}
local controls={}
local heading=panel:CreateFontString(nil,'OVERLAY','GameFontNormalSmall'); heading:SetPoint('TOPLEFT',15,-28); heading:SetText('Rating targets (gear only; 0 = off)')
for i,row in ipairs(rows) do
 local col=(i-1)%4; local line=math.floor((i-1)/4)
 local label=panel:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); label:SetPoint('TOPLEFT',15+col*108,-48-line*25); label:SetText(row[2])
 local box=CreateFrame('EditBox',nil,panel,'InputBoxTemplate'); box:SetWidth(45); box:SetHeight(18); box:SetPoint('TOPLEFT',70+col*108,-45-line*25); box:SetAutoFocus(false); box:SetMaxLetters(8); box:SetScript('OnEscapePressed',function(self) self:ClearFocus() end); box:SetScript('OnEnterPressed',function(self) self:ClearFocus() end); controls[row[1]]=box
end
local status=panel:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); status:SetPoint('TOPLEFT',15,-100); status:SetTextColor(1,0.7,0.2)
local save=CreateFrame('Button',nil,panel,'UIPanelButtonTemplate'); save:SetWidth(90); save:SetHeight(20); save:SetPoint('TOPRIGHT',-12,-94); save:SetText('Save targets')
local function refresh()
 local w=panel.weightFrame; if not w then return end
 local p=WeightsWatcher.SetProfile(w.category.class,w.name)
 for _,row in ipairs(rows) do local k=row[1]; controls[k]:SetText(tostring(k=='priority' and (p.priority or 0) or (p.caps[k] or 0))) end
 status:SetText('One hit target at a time; adjust for buffs.')
end
save:SetScript('OnClick',function()
 local w=panel.weightFrame; if not w then return end
 local values={}; for _,row in ipairs(rows) do local n=tonumber(controls[row[1]]:GetText()); if not n or n<0 then status:SetText('Enter non-negative numbers in every field.'); return end; values[row[1]]=n end
 local p=WeightsWatcher.SetProfile(w.category.class,w.name)
 for _,row in ipairs(rows) do local k=row[1]; if k=='priority' then p.priority=values[k] else p.caps[k]=values[k] end end
 if w.category.class==WeightsWatcher.playerClass then WeightsWatcher.SetSelectedScale(w.name) end
 status:SetText('Targets saved for '..w.name..'.')
end)
local originalSelect=ww_configSelectWeight
function ww_configSelectWeight(w) originalSelect(w); refresh(); if w.category.class==WeightsWatcher.playerClass then WeightsWatcher.SetSelectedScale(w.name) end end
