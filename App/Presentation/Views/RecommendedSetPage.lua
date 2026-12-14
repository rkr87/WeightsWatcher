local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local Client = setmetatable({}, { __index = function(_, key) return WeightsWatcher.Services.client[key] end })

function WeightsWatcher.CreateRecommendedSetPage()
 if WWBestSetResults then return WWBestSetResults end

-- Recommended-set tab content. It is hosted in the single Gear Advisor window;
-- the four compact result tiles and actions are pinned by main_window.lua.
local UI=WeightsWatcher.UITheme
local frame=CreateFrame('Frame','WWBestSetResults',UIParent)
WWBestSetResults=frame
frame:SetWidth(920); frame:SetHeight(520); frame:SetPoint('CENTER'); frame:SetFrameStrata('DIALOG')
frame:SetMovable(false); frame:EnableMouse(true)
UI.StylePanel(frame,UI.theme.bg,UI.theme.border)
frame:Hide()
local selector=CreateFrame('Frame','WWBestSetSelector',frame)
selector:SetPoint('TOPLEFT',frame,'TOPLEFT',8,-5); selector:SetSize(260,32)
UI.StylePanel(selector,UI.theme.bg2,UI.theme.border)
local resultName=selector:CreateFontString('WWBestSetResultName','OVERLAY','GameFontNormal')
resultName:SetPoint('LEFT',selector,'LEFT',10,0); resultName:SetWidth(178); resultName:SetJustifyH('LEFT'); UI.ThemeFont(resultName,13,true); resultName:SetTextColor(UI.theme.white[1],UI.theme.white[2],UI.theme.white[3])
local previous=UI.CreateButton(selector,'WWBestSetPreviousButton','‹',28,26,false)
previous:SetPoint('RIGHT',selector,'RIGHT',-36,0)
local next=UI.CreateButton(selector,'WWBestSetNextButton','›',28,26,false)
next:SetPoint('RIGHT',selector,'RIGHT',-4,0)
local scan=frame:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); scan:SetPoint('LEFT',selector,'RIGHT',10,0); scan:SetPoint('RIGHT',frame,'RIGHT',-8,0); scan:SetJustifyH('RIGHT'); UI.ThemeFont(scan,12,false)
local header=CreateFrame('Frame',nil,frame)
header:SetPoint('TOPLEFT',frame,'TOPLEFT',7,-43); header:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-22,-43); header:SetHeight(24)
UI.StylePanel(header,{0.13,0.13,0.13,1},{0.22,0.22,0.22,1})
local columns={{Localise('results.slot'),0,0.08},{Localise('results.item'),0.08,0.28},{Localise('results.enchant'),0.36,0.24},{Localise('results.gems'),0.60,0.24},{Localise('results.location'),0.84,0.16}}
local ROW_HEIGHT_SINGLE=18
local ROW_HEIGHT=29 -- compact two-line rows when an enchant and its stats are shown
local ROW_HEIGHT_MAX=66 -- only rows with more than two sockets need extra lines
local columnLabels={}
for i,column in ipairs(columns) do
 local label=header:CreateFontString(nil,'OVERLAY','GameFontNormalSmall')
 label:SetJustifyH('LEFT'); label:SetTextColor(UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3]); UI.ThemeFont(label,12,true); label:SetText(column[1])
 columnLabels[i]=label
end
local scroll=CreateFrame('ScrollFrame','WWBestSetScrollFrame',frame)
scroll:SetPoint('TOPLEFT',frame,'TOPLEFT',5,-70); scroll:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-24,5)
scroll:EnableMouseWheel(true)
local rowContainer=CreateFrame('Frame',nil,scroll)
rowContainer:SetSize(880,1)
scroll:SetScrollChild(rowContainer)
local scrollBar,refreshScrollBar=UI.CreateVerticalScrollBar(frame,scroll,rowContainer)
local selected=1
local slotRows={}
local refresh
local bankOpen=WeightsWatcher.IsBankAccessible()
local function textColor(font,color)
 if color then font:SetTextColor(color[1],color[2],color[3]) end
end
local function linkGemIDs(link)
 local result={}
 if not link then return result end
 local _,_,g1,g2,g3,g4=link:match('item:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)')
 for _,id in ipairs({g1,g2,g3,g4}) do
  local number=tonumber(id)
  if number and number>0 then result[#result+1]=number end
 end
 return result
end
local function normalizedIdealGems(gems)
 local result={}
 for _,gemID in ipairs(gems or {}) do
  local number=tonumber(gemID)
  if number and number>0 then result[#result+1]=number end
 end
 return result
end
local function gemDisplayName(gemID)
 local name=Client.GetItemName and Client.GetItemName(gemID)
 if not name and Client.GetItemInfo then name=Client.GetItemInfo(gemID) end
 if type(name)=='string' and name~='' then return name end
 return Localise('gem.loading-name')
end
local function displayGemNames(gemIDs)
 local names={}
 for _,gemID in ipairs(gemIDs or {}) do names[#names+1]=gemDisplayName(gemID) end
 return table.concat(names,', ')
end
local function sameGemIDs(a,b)
 if #a~=#b then return false end
 table.sort(a); table.sort(b)
 for i=1,#a do if a[i]~=b[i] then return false end end
 return true
end
local function locationFor(item)
 if item.where=='equipped' or item.sourceSlot and item.bag==nil then return Localise('results.equipped'),'good' end
 if item.bag==nil then return Localise('results.in-bags'),'warn' end
 if item.bag==-1 or item.bag>=5 then return Localise('results.in-bank'),bankOpen and 'warn' or 'bad' end
 return Localise('results.in-bags'),'warn'
end
local function qualityColor(link)
 if not link or not Client.GetItemInfo then return {0.85,0.85,0.85} end
 local _,_,quality=Client.GetItemInfo(link)
 if quality and Client.GetItemQualityColor then
  local r,g,b=Client.GetItemQualityColor(quality); if r and g and b then return {r,g,b} end
 end
 return {0.85,0.85,0.85}
end
local function makeRow(index)
 local row=CreateFrame('Button',nil,rowContainer)
 row:SetHeight(ROW_HEIGHT); row:SetPoint('TOPLEFT',rowContainer,'TOPLEFT',2,0)
 local band=row:CreateTexture(nil,'BACKGROUND')
 band:SetTexture('Interface\\Buttons\\WHITE8x8')
 band:SetAllPoints(row)
 band:SetVertexColor(1,1,1,index%2==0 and 0.055 or 0.025)
 local highlight=row:CreateTexture(nil,'HIGHLIGHT')
 highlight:SetTexture('Interface\\Buttons\\WHITE8x8')
 highlight:SetVertexColor(UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 highlight:SetAlpha(0.16)
 row:SetHighlightTexture(highlight,'ADD')
 local fonts={}
 for i,column in ipairs(columns) do
  local font=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  font:SetPoint('TOPLEFT',row,'TOPLEFT',column[2]*900+5,-2); font:SetWidth(column[3]*900-10); font:SetJustifyH('LEFT'); font:SetJustifyV('TOP'); font:SetWordWrap(false); UI.ThemeFont(font,11,i==1)
  fonts[i]=font
 end
 row.slotText,row.itemText,row.enchantText,row.gemText,row.locationText=fonts[1],fonts[2],fonts[3],fonts[4],fonts[5]
 row.enchantStatsText=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 row.enchantStatsText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[3][2]*900+5,-14)
 row.enchantStatsText:SetWidth(columns[3][3]*900-10); row.enchantStatsText:SetJustifyH('LEFT'); row.enchantStatsText:SetJustifyV('TOP'); row.enchantStatsText:SetWordWrap(false); UI.ThemeFont(row.enchantStatsText,10,false)
 row:SetScript('OnEnter',function(self)
  if not self.link then return end
  GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetHyperlink(self.link)
  if self.item then
   GameTooltip:AddLine(Localise('results.tooltip.selected'),0.3,1,0.3)
   GameTooltip:AddLine(Localise('results.tooltip.enchant',{value=self.item.idealEnchant or Localise('results.no-enchant')}),1,1,1,true)
   local enchantStats=FormatIdealEnchantStats and FormatIdealEnchantStats(self.item.idealEnchantStats)
   if enchantStats and enchantStats~='' then GameTooltip:AddLine(Localise('results.tooltip.enchant-stats',{value=enchantStats}),0.85,0.95,0.75,true) end
   if self.item.enchantProc then GameTooltip:AddLine(Localise('results.tooltip.proc',{value=self.item.enchantProc}),0.8,0.8,0.8,true) end
   local comparisons=self.item.idealEnchantComparisons or {}
   if #comparisons>0 then
    GameTooltip:AddLine(Localise('enhancement.tooltip.expansion-heading'),UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3],true)
    for _,option in ipairs(comparisons) do
     local label=option.expansion..(option.isFallback and ' — '..Localise('enhancement.tooltip.available-alternative') or option.isRestrictedAlternative and ' — '..Localise('enhancement.tooltip.restricted-alternative') or '')..': '..option.name
     local color=option.status=='restricted' and {1,0.58,0.32} or UI.theme.success
     GameTooltip:AddLine(label,color[1],color[2],color[3],true)
     local stats=FormatIdealEnchantStats and FormatIdealEnchantStats(option.stats)
     if stats and stats~='' then GameTooltip:AddLine('  '..stats,0.82,0.82,0.82,true) end
     if option.proc and option.proc~='' then GameTooltip:AddLine('  '..option.proc,0.78,0.78,0.78,true) end
     for _,reason in ipairs(option.reasons or {}) do GameTooltip:AddLine('  '..reason,1,0.52,0.32,true) end
    end
   end
   if self.item.idealGems and #self.item.idealGems>0 then GameTooltip:AddLine(Localise('results.tooltip.gems',{value=displayGemNames(self.item.idealGems)}),1,1,1,true) end
  end
  GameTooltip:Show()
 end)
 row:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row:SetScript('OnClick',function(self) if self.link and Client.IsShiftKeyDown and Client.IsShiftKeyDown() and Client.InsertItemLink then Client.InsertItemLink(self.link) end end)
 return row
end
for i=1,18 do slotRows[i]=makeRow(i) end
local function enchantApplied(item)
 if not item or not item.link then return nil end
 local expected=item.idealEnchantStats or {}
 local hasStats=false; for _,value in pairs(expected) do if type(value)=='number' and value~=0 then hasStats=true end end
 local hasEnchant=WeightsWatcher.HasPermanentEnchant and WeightsWatcher.HasPermanentEnchant(item.link)
 if item.idealEnchant==Localise('results.no-enchant') then return nil end
 if not hasStats then return hasEnchant end
 if WeightsWatcher.IsIdealEnchantApplied then return WeightsWatcher.IsIdealEnchantApplied(item.link,expected,item.enchantProc,item.idealEnchant) end
 return hasEnchant and WeightsWatcher.EnchantWeight and WeightsWatcher.EnchantWeight(item.link,{})~=nil or false
end
local function gemsApplied(item)
 if not item or not item.link then return nil end
 local ideal=normalizedIdealGems(item.idealGems)
 local actual=linkGemIDs(item.link)
 if #ideal==0 and #actual==0 then return nil end
 return sameGemIDs(ideal,actual)
end
local function updateRow(row,item,index)
 if not item or not item.link then row:Hide(); row.item=nil; row.link=nil; return 0 end
 row.item=item; row.link=item.link
 row.slotText:SetText(item.slot or '')
 local name=Client.GetItemInfo and Client.GetItemInfo(item.link) or item.link
 row.itemText:SetText(name or Localise('results.unknown-item')); textColor(row.itemText,qualityColor(item.link))
 local enchantName=item.idealEnchant or Localise('results.no-enchant')
 local enchantStats=FormatIdealEnchantStats and FormatIdealEnchantStats(item.idealEnchantStats) or ''
 local isEnchanted=enchantApplied(item)
 local enchantColor=isEnchanted==nil and '|cff888d8d' or (isEnchanted and '|cff29c763' or '|cffff625a')
 row.enchantText:SetText(enchantColor..enchantName..'|r')
 row.enchantStatsText:SetText(enchantStats~='' and (enchantColor..enchantStats..'|r') or '')
 local ideal=normalizedIdealGems(item.idealGems)
 local totalSlots=(item.gemSlotCount or 0)+(item.bonusGemSlots or 0)
 if totalSlots==0 then
  row.gemText:SetText('')
 elseif #ideal==0 then
  row.gemText:SetText('|cff888d8d'..Localise('results.no-gem-options')..'|r')
 else
  local lines={}
  for gemIndex,gemID in ipairs(ideal) do
   local name=gemDisplayName(gemID)
   if gemIndex>(item.gemSlotCount or 0) and item.bonusGemSlots and item.bonusGemSlots>0 then
    local bonusName=item.idealBonusEnhancement or (item.targetSlot==6 and 'Eternal Belt Buckle' or 'Blacksmithing socket')
    if bonusName=='Eternal Belt Buckle' then name=Localise('results.buckle-socket-label',{name=name})
    else name=Localise('results.blacksmith-socket-label',{name=name}) end
   else
    name=Localise('results.gem-line',{index=gemIndex,name=name})
   end
   lines[#lines+1]=name
  end
  local isGemmed=gemsApplied(item)
  local gemColor=isGemmed==nil and '|cff888d8d' or (isGemmed and '|cff29c763' or '|cffff625a')
  local separator=totalSlots>2 and '\n' or '  ·  '
  row.gemText:SetText(gemColor..table.concat(lines,separator)..'|r')
 end
 local label,kind=locationFor(item)
 row.locationText:SetText(label)
 local palette=kind=='good' and UI.theme.success or kind=='warn' and {0.88,0.70,0.18} or UI.theme.error
 textColor(row.locationText,palette)
 local hasEnchant=item.idealEnchant and item.idealEnchant~=Localise('results.no-enchant')
 local hasEnchantStats=enchantStats~=''
 local height=(hasEnchant and hasEnchantStats) and ROW_HEIGHT or ROW_HEIGHT_SINGLE
 if totalSlots>2 then height=math.max(height,math.min(ROW_HEIGHT_MAX,2+totalSlots*12)) end
 row:SetHeight(height)
 row:Show()
 return height
end
local function updateColumns()
 local width=math.max(400,(scroll:GetWidth() or 900)-4)
 rowContainer:SetWidth(width)
 local headerWidth=math.max(400,(header:GetWidth() or width)-10)
 for i,column in ipairs(columns) do
  local label=columnLabels[i]
  label:ClearAllPoints(); label:SetPoint('LEFT',header,'LEFT',column[2]*headerWidth+6,0); label:SetWidth(math.max(20,column[3]*headerWidth-10))
 end
 for _,row in ipairs(slotRows) do
  row:SetWidth(width)
  local fonts={row.slotText,row.itemText,row.enchantText,row.gemText,row.locationText}
  for i,font in ipairs(fonts) do
   local column=columns[i]
   font:ClearAllPoints(); font:SetPoint('TOPLEFT',row,'TOPLEFT',column[2]*width+5,-2)
   font:SetWidth(math.max(20,width*column[3]-10))
  end
  row.enchantStatsText:ClearAllPoints(); row.enchantStatsText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[3][2]*width+5,-14)
  row.enchantStatsText:SetWidth(math.max(20,width*columns[3][3]-10))
 end
end
updateColumns()
refresh=function()
 local results=WeightsWatcher.bestSetResults or {}; if selected>#results then selected=1 end
 local result=results[selected]
 if not result then
  resultName:SetText(Localise('results.none'))
  scan:SetText(WeightsWatcher.searchStatus or Localise('results.waiting'))
  for _,row in ipairs(slotRows) do row:Hide(); row.item=nil end
  if WeightsWatcher.RefreshMainWindowSummary then WeightsWatcher.RefreshMainWindowSummary(nil) end
  return
 end
 resultName:SetText(WeightsWatcher.FormatProfileName(result.class, result.name) or Localise('window.recommended'))
 local source
 if result.bankOpen then source=Localise('results.bank-open')
 elseif result.bankCached then source=Localise('results.bank-cached')
 else source=Localise('results.bank-unknown') end
 scan:SetText(WeightsWatcher.searchStatus or source)
 local totalHeight=0
 for i,row in ipairs(slotRows) do
  local height=updateRow(row,result.items[i],i)
  if height>0 then
   row:ClearAllPoints()
   row:SetPoint('TOPLEFT',rowContainer,'TOPLEFT',2,-totalHeight)
   totalHeight=totalHeight+height
  end
 end
 rowContainer:SetHeight(math.max(1,totalHeight))
 local maxScroll=math.max(0,rowContainer:GetHeight()-(scroll:GetHeight() or 430))
 local scrollOffset=math.max(0,math.min(maxScroll,scroll:GetVerticalScroll() or 0))
 scroll:SetVerticalScroll(scrollOffset)
 refreshScrollBar()
 if WeightsWatcher.RefreshMainWindowSummary then WeightsWatcher.RefreshMainWindowSummary(result) end
end
local function scrollBy(rows)
 local max=math.max(0,rowContainer:GetHeight()-(scroll:GetHeight() or 430))
 scroll:SetVerticalScroll(math.max(0,math.min(max,(scroll:GetVerticalScroll() or 0)+rows*ROW_HEIGHT)))
 refreshScrollBar()
 refresh()
end
scroll:SetScript('OnMouseWheel',function(_,delta) scrollBy(-delta*3) end)
scroll:SetScript('OnShow',refresh)
scroll:SetScript('OnSizeChanged',function() updateColumns(); refresh() end)
local function cycleResult(direction)
 local count=#(WeightsWatcher.bestSetResults or {})
 if count==0 then return end
 selected=((selected-1+direction)%count)+1
 refresh()
end
previous:SetScript('OnClick',function() cycleResult(-1) end)
next:SetScript('OnClick',function() cycleResult(1) end)
local searchStep
local runner=CreateFrame('Frame')
function WeightsWatcher.ScheduleBestSetSearch(step)
 searchStep=step; WeightsWatcher.searchRunning=true
 if WeightsWatcher.SetMainWindowSearchState then WeightsWatcher.SetMainWindowSearchState(true) end
 runner:SetScript('OnUpdate',function()
  if not searchStep then return end
  local done=searchStep()
  if done then searchStep=nil; WeightsWatcher.searchRunning=false; runner:SetScript('OnUpdate',nil); if WeightsWatcher.SetMainWindowSearchState then WeightsWatcher.SetMainWindowSearchState(false) end end
  if frame:IsShown() then refresh() elseif WeightsWatcher.RefreshMainWindowSummary then WeightsWatcher.RefreshMainWindowSummary(WeightsWatcher.bestSetResults and WeightsWatcher.bestSetResults[selected]) end
 end)
end
function WeightsWatcher.CancelScheduledBestSetSearch(reason)
 if searchStep then searchStep=nil; WeightsWatcher.searchRunning=false; runner:SetScript('OnUpdate',nil); WeightsWatcher.CancelBestSetSearch(reason or Localise('set.search.cancelled-click')); if WeightsWatcher.SetMainWindowSearchState then WeightsWatcher.SetMainWindowSearchState(false) end; refresh() end
end
function WeightsWatcher.CancelMainWindowSearch()
 WeightsWatcher.CancelScheduledBestSetSearch(Localise('set.search.cancelled-click'))
end
frame:RegisterEvent('BANKFRAME_OPENED'); frame:RegisterEvent('BANKFRAME_CLOSED')
frame:RegisterEvent('PLAYER_REGEN_DISABLED'); frame:RegisterEvent('PLAYER_REGEN_ENABLED')
frame:RegisterEvent('PLAYER_EQUIPMENT_CHANGED'); frame:RegisterEvent('BAG_UPDATE')
pcall(frame.RegisterEvent,frame,'GET_ITEM_INFO_RECEIVED')
frame:SetScript('OnEvent',function(self,event)
 if event=='GET_ITEM_INFO_RECEIVED' then if self:IsShown() then refresh() end; return end
 if event=='BANKFRAME_OPENED' then bankOpen=true elseif event=='BANKFRAME_CLOSED' then bankOpen=false end
 if searchStep and (event=='BANKFRAME_OPENED' or event=='BANKFRAME_CLOSED' or event=='PLAYER_EQUIPMENT_CHANGED' or event=='BAG_UPDATE') then
  WeightsWatcher.CancelScheduledBestSetSearch(Localise('set.search.inventory-changed'))
 end
 if self:IsShown() then refresh() end
end)
function WeightsWatcher.RefreshBestSetResults() refresh() end
function WeightsWatcher.ShowBestSetResults()
 bankOpen=WeightsWatcher.IsBankAccessible()
 local results=WeightsWatcher.bestSetResults or {}; if selected>#results then selected=1 end
 refresh()
 if WeightsWatcher.OpenMainWindow then WeightsWatcher.OpenMainWindow('set') else frame:Show() end
end
 return frame
end
