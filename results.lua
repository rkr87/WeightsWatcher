-- Session-only view. Equipping is always a deliberate hardware click.
local frame=CreateFrame('Frame','WWBestSetResults',UIParent)
frame:SetWidth(650); frame:SetHeight(570); frame:SetPoint('CENTER'); frame:SetFrameStrata('DIALOG')
frame:SetMovable(true); frame:EnableMouse(true); frame:RegisterForDrag('LeftButton')
frame:SetScript('OnDragStart',function(self) self:StartMoving() end)
frame:SetScript('OnDragStop',function(self) self:StopMovingOrSizing() end)
frame:SetBackdrop({bgFile='Interface\\DialogFrame\\UI-DialogBox-Background',edgeFile='Interface\\DialogFrame\\UI-DialogBox-Border',tile=true,tileSize=32,edgeSize=16,insets={left=4,right=4,top=4,bottom=4}})
frame:Hide(); table.insert(UISpecialFrames,frame:GetName())
local title=frame:CreateFontString(nil,'OVERLAY','GameFontNormalLarge'); title:SetPoint('TOP',0,-16); title:SetText('Recommended gear sets')
local close=CreateFrame('Button',nil,frame,'UIPanelCloseButton'); close:SetPoint('TOPRIGHT',-4,-4)
local dropdown=CreateFrame('Frame','WWBestSetDropdown',frame,'UIDropDownMenuTemplate'); dropdown:SetPoint('TOPLEFT',22,-40)
UIDropDownMenu_SetWidth(dropdown,230)
local summary=frame:CreateFontString(nil,'OVERLAY','GameFontHighlight'); summary:SetPoint('TOPLEFT',310,-53); summary:SetJustifyH('LEFT'); summary:SetText('')
local scan=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); scan:SetPoint('TOPLEFT',28,-88); scan:SetWidth(590); scan:SetJustifyH('LEFT')
local capText=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); capText:SetPoint('TOPLEFT',28,-105); capText:SetWidth(590); capText:SetJustifyH('LEFT')
local selected=1
local slotRows={}
local refresh
local bankOpen = WeightsWatcher.IsBankAccessible()
local status=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); status:SetPoint('BOTTOMLEFT',28,30); status:SetWidth(425); status:SetJustifyH('LEFT'); status:SetTextColor(1,0.65,0.2)
for i=1,17 do
 local row=CreateFrame('Button',nil,frame); row:SetWidth(594); row:SetHeight(21); row:SetPoint('TOPLEFT',28,-125-(i-1)*21)
 row:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight','ADD')
 local slot=row:CreateFontString(nil,'OVERLAY','GameFontNormalSmall'); slot:SetPoint('LEFT',0,0); slot:SetWidth(80); slot:SetJustifyH('LEFT')
 local icon=row:CreateTexture(nil,'ARTWORK'); icon:SetWidth(18); icon:SetHeight(18); icon:SetPoint('LEFT',82,0)
 local name=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); name:SetPoint('LEFT',104,0); name:SetWidth(300); name:SetJustifyH('LEFT'); name:SetWordWrap(false)
 local where=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); where:SetPoint('RIGHT',-75,0); where:SetWidth(135); where:SetJustifyH('RIGHT')
 row.slotText=slot; row.icon=icon; row.itemText=name; row.locationText=where
 local equip=CreateFrame('Button',nil,row,'UIPanelButtonTemplate'); equip:SetWidth(65); equip:SetHeight(20); equip:SetPoint('RIGHT',0,0); equip:SetText('Equip'); row.equip=equip
 equip:SetScript('OnClick',function()
  local item=row.item
  if not item or not item.link or not item.targetSlot then return end
  if InCombatLockdown() then status:SetText('Cannot equip during combat.'); return end
  if GetCursorInfo() then status:SetText('Clear the cursor first.'); return end
  if item.bag and (item.bag==-1 or item.bag>=5) and not bankOpen then status:SetText('Open the bank first.'); return end
  local current
  if item.sourceSlot then current=GetInventoryItemLink('player',item.sourceSlot)
  elseif item.bag~=nil and item.bagSlot then current=WeightsWatcher.GetStoredItemLink(item.bag,item.bagSlot) end
  if current~=item.link then status:SetText('Item moved or changed; recalculate the set.'); refresh(); return end
  if item.sourceSlot then PickupInventoryItem(item.sourceSlot) else PickupContainerItem(item.bag,item.bagSlot) end
  if not CursorHasItem() then status:SetText('Could not pick up item; check its requirements.'); return end
  PickupInventoryItem(item.targetSlot)
  -- Return the replaced item to the original source. Never discard a cursor item.
  if CursorHasItem() then
   if item.sourceSlot then PickupInventoryItem(item.sourceSlot) else PickupContainerItem(item.bag,item.bagSlot) end
  end
  if CursorHasItem() then status:SetText('Item remains on cursor; place it manually.')
  elseif GetInventoryItemLink('player',item.targetSlot)==item.link then status:SetText('Equipped. Recalculate to refresh recommendations.')
  else status:SetText('Could not equip item; check requirements or bag space.') end
  refresh()
 end)
 equip:SetScript('OnEnter',function(self)
  GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText('Equip recommended item')
  GameTooltip:AddLine('Items can move after a swap. Recalculate if a location is stale.',1,1,1,true); GameTooltip:Show()
 end)
 equip:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row:SetScript('OnEnter',function(self)
  if self.link then
   GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetHyperlink(self.link)
   if self.item then
    GameTooltip:AddLine('Idealized set build',0.3,1,0.3)
    GameTooltip:AddLine('Recommended enchant: '..(self.item.idealEnchant or 'none'),1,1,1,true)
    local enchantStats=WeightsWatcher.IdealEnchantStatText and WeightsWatcher.IdealEnchantStatText(self.item.idealEnchantStats)
    if enchantStats and enchantStats~='' then GameTooltip:AddLine('Grants: '..enchantStats,0.85,0.95,0.75,true) end
    if self.item.enchantProc then GameTooltip:AddLine('Proc estimate: '..self.item.enchantProc,0.8,0.8,0.8,true) end
    if self.item.idealGems and #self.item.idealGems>0 then GameTooltip:AddLine('Recommended gems: '..table.concat(self.item.idealGems,', '),1,1,1,true) end
   end
   GameTooltip:Show()
  end
 end)
 row:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row:SetScript('OnClick',function(self) if self.link and IsShiftKeyDown() and ChatEdit_InsertLink then ChatEdit_InsertLink(self.link) end end)
 slotRows[i]=row
end
local note=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); note:SetPoint('BOTTOMLEFT',28,47); note:SetWidth(590); note:SetJustifyH('LEFT'); note:SetText('Scores assume ideal gems and weight-selected enchants, independent of what is currently installed. Enchant stats appear beside each item; hover for the enchant name and proc assumptions. Bank contents are cached when opened; cached items cannot be equipped until the bank is open.')
local recalc=CreateFrame('Button',nil,frame,'UIPanelButtonTemplate'); recalc:SetWidth(120); recalc:SetHeight(22); recalc:SetPoint('BOTTOMRIGHT',-145,15); recalc:SetText('Recalculate'); recalc:SetScript('OnClick',function() WeightsWatcher.BestSet() end)
local cancel=CreateFrame('Button',nil,frame,'UIPanelButtonTemplate'); cancel:SetWidth(110); cancel:SetHeight(22); cancel:SetPoint('BOTTOMRIGHT',-28,15); cancel:SetText('Cancel search')
refresh=function()
 local results=WeightsWatcher.bestSetResults or {}; local result=results[selected]
 if not result then
  UIDropDownMenu_SetText(dropdown,'No calculated sets'); summary:SetText(WeightsWatcher.searchRunning and 'SEARCH IN PROGRESS' or ''); scan:SetText(WeightsWatcher.searchStatus or 'No results yet. Click Recalculate to start.'); capText:SetText('')
  for _,row in ipairs(slotRows) do row:Hide() end; return
 end
 UIDropDownMenu_SetText(dropdown,result.displayName)
 summary:SetText(WeightsWatcher.searchRunning and 'SEARCH IN PROGRESS' or (WeightsWatcher.searchStatus and 'SEARCH STOPPED' or string.format('Search complete: %+.2f',result.delta)))
 scan:SetText('Scanned '..result.bagCount..' bag items'..(result.bankOpen and ('; bank: '..result.bankCount..' items in '..(result.bankSlots or 0)..' slots ('..(result.bankBags or 0)..' bank bags).') or (result.bankCached and ('; bank closed; using '..result.bankCount..' cached items (open it to refresh).') or '; bank closed; no bank cache yet (open it once to cache).'))..(result.skipped>0 and (' Skipped: '..result.skipped..'.') or '')..((result.uncached or 0)>0 and (' Uncached: '..result.uncached..'; retry.') or '')..((result.scanErrors or 0)>0 and (' Read errors: '..result.scanErrors..'.') or '')..((result.dominated or 0)>0 and (' Ruled out: '..result.dominated..'.') or ''))
 if WeightsWatcher.searchStatus then scan:SetText(WeightsWatcher.searchStatus..' (completed templates shown)') end
 local parts={}; for key,cap in pairs(result.caps) do if cap>0 then parts[#parts+1]=string.format('%s %.0f/%.0f',key,result.totals[key] or 0,cap) end end
 table.sort(parts); capText:SetText(#parts>0 and ('Targets: '..table.concat(parts,'   /   ')) or 'No rating targets enabled for this template.')
 for i,row in ipairs(slotRows) do
  local item=result.items[i]
  if item then
   row.item=item; row.slotText:SetText(item.slot); row.link=item.link
   local itemName=item.link and GetItemInfo and GetItemInfo(item.link) or item.link or '(empty)'
   local enchantStats=WeightsWatcher.IdealEnchantStatText and WeightsWatcher.IdealEnchantStatText(item.idealEnchantStats) or ''
   if enchantStats~='' then itemName=itemName..' — '..enchantStats end
   row.itemText:SetText(itemName or '(empty)'); row.locationText:SetText(item.where or '')
   local texture=item.link and GetItemIcon(item.link); if texture then row.icon:SetTexture(texture); row.icon:Show() else row.icon:Hide() end
   local already=item.link and item.targetSlot and GetInventoryItemLink('player',item.targetSlot)==item.link
   local accessible=item.bag==nil or (item.bag~=-1 and item.bag<5) or bankOpen
   local available=false
   if item.link and accessible then
    if item.sourceSlot then available=GetInventoryItemLink('player',item.sourceSlot)==item.link
    elseif item.bag~=nil and item.bagSlot then available=WeightsWatcher.GetStoredItemLink(item.bag,item.bagSlot)==item.link end
   end
   if item.link and item.targetSlot and not already and accessible and available and not InCombatLockdown() then row.equip:Enable() else row.equip:Disable() end
   row.equip:SetText(already and 'Equipped' or 'Equip')
   row:Show()
  else row:Hide() end
 end
end
UIDropDownMenu_Initialize(dropdown,function(self,level)
 for i,result in ipairs(WeightsWatcher.bestSetResults or {}) do
  local info=UIDropDownMenu_CreateInfo(); info.text=result.displayName; info.value=i; info.checked=(i==selected)
  info.func=function() selected=i; UIDropDownMenu_SetSelectedValue(dropdown,i); refresh() end
  UIDropDownMenu_AddButton(info,level)
 end
end)
local searchStep
local runner=CreateFrame('Frame')
function WeightsWatcher.ScheduleBestSetSearch(step)
 searchStep=step; WeightsWatcher.searchRunning=true; cancel:Enable()
 runner:SetScript('OnUpdate',function()
  if not searchStep then return end
  local done=searchStep()
  if done then searchStep=nil; WeightsWatcher.searchRunning=false; cancel:Disable(); runner:SetScript('OnUpdate',nil) end
  if frame:IsShown() then refresh() end
 end)
end
cancel:Disable()
cancel:SetScript('OnClick',function()
 if searchStep then searchStep=nil; WeightsWatcher.searchRunning=false; runner:SetScript('OnUpdate',nil); WeightsWatcher.CancelBestSetSearch('Search cancelled. Click Recalculate to start again.'); cancel:Disable(); refresh() end
end)
frame:RegisterEvent('BANKFRAME_OPENED'); frame:RegisterEvent('BANKFRAME_CLOSED')
frame:RegisterEvent('PLAYER_REGEN_DISABLED'); frame:RegisterEvent('PLAYER_REGEN_ENABLED')
frame:RegisterEvent('PLAYER_EQUIPMENT_CHANGED'); frame:RegisterEvent('BAG_UPDATE')
frame:SetScript('OnEvent',function(self,event)
 if event=='BANKFRAME_OPENED' then bankOpen=true elseif event=='BANKFRAME_CLOSED' then bankOpen=false end
 if searchStep and (event=='BANKFRAME_OPENED' or event=='BANKFRAME_CLOSED' or event=='PLAYER_EQUIPMENT_CHANGED' or event=='BAG_UPDATE') then
  searchStep=nil; WeightsWatcher.searchRunning=false; cancel:Disable(); runner:SetScript('OnUpdate',nil); WeightsWatcher.CancelBestSetSearch('Search stopped: inventory or bank changed. Click Recalculate.')
 end
 if self:IsShown() then refresh() end
end)
function WeightsWatcher.ShowBestSetResults()
 bankOpen=WeightsWatcher.IsBankAccessible()
 local results=WeightsWatcher.bestSetResults or {}; if selected>#results then selected=1 end
 refresh(); frame:Show()
end
