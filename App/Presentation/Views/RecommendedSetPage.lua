local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

-- Recommended-set tab content. It is hosted in the single Gear Advisor window;
-- the four compact result tiles and actions are pinned by main_window.lua.
local UI=WeightsWatcher.UITheme
local frame=CreateFrame('Frame','WWBestSetResults',UIParent)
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
local columns={{Localise('results.slot'),0,0.10},{Localise('results.item'),0.10,0.23},{Localise('results.enchant'),0.33,0.25},{Localise('results.gems'),0.58,0.25},{Localise('results.location'),0.83,0.17}}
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
local scrollUp=UI.CreateButton(frame,'WWBestSetScrollUp','▲',20,20,false)
scrollUp:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-2,-71)
local scrollDown=UI.CreateButton(frame,'WWBestSetScrollDown','▼',20,20,false)
scrollDown:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-2,5)
local selected=1
local slotRows={}
local refresh
local bankOpen=WeightsWatcher.IsBankAccessible()
local function textColor(font,color)
 if color then font:SetTextColor(color[1],color[2],color[3]) end
end
local function linkGemNames(link)
 local result={}
 if not link then return result end
 local _,_,g1,g2,g3,g4=link:match('item:(%d+):(%d+):(%d+):(%d+):(%d+):(%d+)')
 for _,id in ipairs({g1,g2,g3,g4}) do
  if id and id~='0' then
   local gem=WeightsWatcher.GemInfo and WeightsWatcher.GemInfo(id)
   local info=gem and gem.info
   if info and info[2] then result[#result+1]=info[2] end
  end
 end
 return result
end
local function normalizedIdealGems(gems)
 local result={}
 for _,name in ipairs(gems or {}) do
  name=name:gsub(' %(belt buckle%)$',''):gsub(' %(Blacksmithing socket%)$','')
  result[#result+1]=name
 end
 return result
end
local function sameNames(a,b)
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
 if not link or not GetItemInfo then return {0.85,0.85,0.85} end
 local _,_,quality=GetItemInfo(link)
 if quality and GetItemQualityColor then
  local r,g,b=GetItemQualityColor(quality); if r and g and b then return {r,g,b} end
 end
 return {0.85,0.85,0.85}
end
local function makeRow(index)
 local row=CreateFrame('Button',nil,rowContainer)
 row:SetHeight(25); row:SetPoint('TOPLEFT',rowContainer,'TOPLEFT',2,-(index-1)*25)
 local highlight=row:CreateTexture(nil,'HIGHLIGHT')
 highlight:SetTexture('Interface\\Buttons\\WHITE8x8')
 highlight:SetVertexColor(UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 highlight:SetAlpha(0.16)
 row:SetHighlightTexture(highlight,'ADD')
 local fonts={}
 for i,column in ipairs(columns) do
  local font=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  font:SetPoint('LEFT',row,'LEFT',column[2]*900+5,0); font:SetWidth(column[3]*900-10); font:SetJustifyH('LEFT'); font:SetWordWrap(false); UI.ThemeFont(font,12,i==1)
  fonts[i]=font
 end
 row.slotText,row.itemText,row.enchantText,row.gemText,row.locationText=fonts[1],fonts[2],fonts[3],fonts[4],fonts[5]
 row:SetScript('OnEnter',function(self)
  if not self.link then return end
  GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetHyperlink(self.link)
  if self.item then
   GameTooltip:AddLine(Localise('results.tooltip.selected'),0.3,1,0.3)
   GameTooltip:AddLine(Localise('results.tooltip.enchant',{value=self.item.idealEnchant or Localise('results.no-enchant')}),1,1,1,true)
   local enchantStats=WeightsWatcher.IdealEnchantStatText and WeightsWatcher.IdealEnchantStatText(self.item.idealEnchantStats)
   if enchantStats and enchantStats~='' then GameTooltip:AddLine(Localise('results.tooltip.enchant-stats',{value=enchantStats}),0.85,0.95,0.75,true) end
   if self.item.enchantProc then GameTooltip:AddLine(Localise('results.tooltip.proc',{value=self.item.enchantProc}),0.8,0.8,0.8,true) end
   if self.item.idealGems and #self.item.idealGems>0 then GameTooltip:AddLine(Localise('results.tooltip.gems',{value=table.concat(self.item.idealGems,', ')}),1,1,1,true) end
  end
  GameTooltip:Show()
 end)
 row:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row:SetScript('OnClick',function(self) if self.link and IsShiftKeyDown() and ChatEdit_InsertLink then ChatEdit_InsertLink(self.link) end end)
 return row
end
for i=1,18 do slotRows[i]=makeRow(i) end
local function enchantApplied(item)
 if not item or not item.link then return nil end
 local expected=item.idealEnchantStats or {}
 local hasStats=false; for _,value in pairs(expected) do if type(value)=='number' and value~=0 then hasStats=true end end
 local hasEnchant=WeightsWatcher.HasPermanentEnchant and WeightsWatcher.HasPermanentEnchant(item.link)
 if item.idealEnchant=='No stat enchant' then return nil end
 if not hasStats then return hasEnchant end
 if WeightsWatcher.IsIdealEnchantApplied then return WeightsWatcher.IsIdealEnchantApplied(item.link,expected,item.enchantProc) end
 return hasEnchant and WeightsWatcher.EnchantWeight and WeightsWatcher.EnchantWeight(item.link,{})~=nil or false
end
local function gemsApplied(item)
 if not item or not item.link then return nil end
 local ideal=normalizedIdealGems(item.idealGems)
 local actual=linkGemNames(item.link)
 if #ideal==0 and #actual==0 then return nil end
 return sameNames(ideal,actual)
end
local function updateRow(row,item,index)
 if not item or not item.link then row:Hide(); row.item=nil; return end
 row.item=item; row.link=item.link
 row.slotText:SetText(item.slot or '')
 local name=GetItemInfo and GetItemInfo(item.link) or item.link
 row.itemText:SetText(name or Localise('results.unknown-item')); textColor(row.itemText,qualityColor(item.link))
 local enchantName=item.idealEnchant or Localise('results.no-enchant')
 local enchantStats=WeightsWatcher.IdealEnchantStatText and WeightsWatcher.IdealEnchantStatText(item.idealEnchantStats)
 if enchantStats and enchantStats~='' then enchantName=enchantName..' · '..enchantStats end
 local isEnchanted=enchantApplied(item)
 if isEnchanted==nil then row.enchantText:SetText('|cff888d8d'..enchantName..'|r')
 else row.enchantText:SetText((isEnchanted and '|cff29c763' or '|cffff625a')..Localise(isEnchanted and 'results.applied' or 'results.missing',{value=enchantName})..'|r') end
 local ideal=normalizedIdealGems(item.idealGems)
 local gemName=#ideal>0 and table.concat(ideal,', ') or Localise('results.no-gems')
 local isGemmed=gemsApplied(item)
 if isGemmed==nil then row.gemText:SetText('|cff888d8d'..gemName..'|r')
 else row.gemText:SetText((isGemmed and '|cff29c763' or '|cffff625a')..Localise(isGemmed and 'results.applied' or 'results.missing',{value=gemName})..'|r') end
 local label,kind=locationFor(item)
 row.locationText:SetText(label)
 local palette=kind=='good' and UI.theme.success or kind=='warn' and {0.88,0.70,0.18} or UI.theme.error
 textColor(row.locationText,palette)
 row:Show()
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
   font:ClearAllPoints(); font:SetPoint('LEFT',row,'LEFT',column[2]*width+5,0)
   font:SetWidth(math.max(20,width*column[3]-10))
  end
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
 resultName:SetText(result.displayName or result.name or Localise('window.recommended'))
 local source
 if result.bankOpen then source=Localise('results.bank-open')
 elseif result.bankCached then source=Localise('results.bank-cached')
 else source=Localise('results.bank-unknown') end
 scan:SetText(WeightsWatcher.searchStatus or source)
 rowContainer:SetHeight(math.max(1,#result.items*25))
 local maxScroll=math.max(0,rowContainer:GetHeight()-(scroll:GetHeight() or 430))
 local scrollOffset=math.max(0,math.min(maxScroll,scroll:GetVerticalScroll() or 0))
 scroll:SetVerticalScroll(scrollOffset)
 local offset=math.floor(scrollOffset/25)
 for i,row in ipairs(slotRows) do updateRow(row,result.items[offset+i],i) end
 if WeightsWatcher.RefreshMainWindowSummary then WeightsWatcher.RefreshMainWindowSummary(result) end
end
local function scrollBy(rows)
 local max=math.max(0,rowContainer:GetHeight()-(scroll:GetHeight() or 430))
 scroll:SetVerticalScroll(math.max(0,math.min(max,(scroll:GetVerticalScroll() or 0)+rows*25)))
 refresh()
end
scroll:SetScript('OnMouseWheel',function(_,delta) scrollBy(-delta*3) end)
scrollUp:SetScript('OnClick',function() scrollBy(-3) end)
scrollDown:SetScript('OnClick',function() scrollBy(3) end)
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
 if searchStep then searchStep=nil; WeightsWatcher.searchRunning=false; runner:SetScript('OnUpdate',nil); WeightsWatcher.CancelBestSetSearch(reason or 'Search cancelled. Click Recalculate.'); if WeightsWatcher.SetMainWindowSearchState then WeightsWatcher.SetMainWindowSearchState(false) end; refresh() end
end
function WeightsWatcher.CancelMainWindowSearch()
 WeightsWatcher.CancelScheduledBestSetSearch('Search cancelled. Click Recalculate.')
end
frame:RegisterEvent('BANKFRAME_OPENED'); frame:RegisterEvent('BANKFRAME_CLOSED')
frame:RegisterEvent('PLAYER_REGEN_DISABLED'); frame:RegisterEvent('PLAYER_REGEN_ENABLED')
frame:RegisterEvent('PLAYER_EQUIPMENT_CHANGED'); frame:RegisterEvent('BAG_UPDATE')
frame:SetScript('OnEvent',function(self,event)
 if event=='BANKFRAME_OPENED' then bankOpen=true elseif event=='BANKFRAME_CLOSED' then bankOpen=false end
 if searchStep and (event=='BANKFRAME_OPENED' or event=='BANKFRAME_CLOSED' or event=='PLAYER_EQUIPMENT_CHANGED' or event=='BAG_UPDATE') then
  WeightsWatcher.CancelScheduledBestSetSearch('Search stopped: inventory or bank changed. Click Recalculate.')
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
