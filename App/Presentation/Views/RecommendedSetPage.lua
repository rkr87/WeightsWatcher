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
local selector=CreateFrame('Frame','WWBestSetHeader',frame)
selector:SetPoint('TOPLEFT',frame,'TOPLEFT',8,-7); selector:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-8,-7); selector:SetHeight(44)
UI.StylePanel(selector,UI.theme.bg2,UI.theme.border)
local profileButton=UI.CreateButton(selector,'WWBestSetResultDropdownButton',Localise('results.none'),190,30,false)
profileButton:SetPoint('LEFT',selector,'LEFT',8,0)
local function headerMetric(name,key,x,width)
 local tile=CreateFrame('Frame',nil,selector); tile:SetSize(width,32); tile:SetPoint('LEFT',selector,'LEFT',x,0); UI.StylePanel(tile,UI.theme.bg,{0.19,0.19,0.19,1})
 local label=tile:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); label:SetPoint('LEFT',tile,'LEFT',6,0); label:SetWidth(width-52); label:SetJustifyH('LEFT'); UI.ThemeFont(label,10,true); label:SetText(Localise(key)); label:SetTextColor(UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3])
 local value=tile:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); value:SetPoint('RIGHT',tile,'RIGHT',-6,0); value:SetJustifyH('RIGHT'); UI.ThemeFont(value,13,true); value:SetText('—'); value:SetTextColor(UI.theme.white[1],UI.theme.white[2],UI.theme.white[3])
 return value,tile
end
local scoreValue,scoreTile=headerMetric('score','window.metric.score-change',212,122)
local targetsValue,targetsTile=headerMetric('targets','window.metric.targets',340,140)
local totalScoreValue,totalScoreTile=headerMetric('total','window.metric.score',490,150)
local activeResult
local targetNames={hit='targets.hit',spellhit='targets.spellhit',rangedhit='targets.rangedhit',expertise='targets.expertise',arp='targets.arp',defense='targets.defense',priority='targets.priority'}
targetsTile:EnableMouse(true)
targetsTile:SetScript('OnEnter',function(self)
 if not activeResult then return end
 GameTooltip:SetOwner(self,'ANCHOR_TOP'); GameTooltip:SetText(Localise('window.metric.targets'),UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 local keys={}; for key,cap in pairs(activeResult.caps or {}) do if type(cap)=='number' and cap>0 then keys[#keys+1]=key end end; table.sort(keys)
 if #keys==0 then GameTooltip:AddLine(Localise('window.no-caps'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3]) end
 for _,key in ipairs(keys) do
  local cap=activeResult.caps[key]; local achieved=(activeResult.totals or {})[key] or 0
  local color=achieved>=cap and UI.theme.success or {0.90,0.70,0.20}
  GameTooltip:AddDoubleLine(Localise(targetNames[key] or key),string.format('%.0f / %.0f',achieved,cap),UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],color[1],color[2],color[3])
 end
 GameTooltip:Show()
end)
targetsTile:SetScript('OnLeave',function() GameTooltip:Hide() end)
scoreTile:EnableMouse(true)
scoreTile:SetScript('OnEnter',function(self)
 if not activeResult then return end
 GameTooltip:SetOwner(self,'ANCHOR_TOP'); GameTooltip:SetText(Localise('results.score'),UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 GameTooltip:AddLine(Localise('results.score-tooltip'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3],true)
 local shown=0
 for _,row in ipairs(activeResult.items or {}) do
  local delta=tonumber(row.scoreDelta) or 0
  if math.abs(delta)>0.005 then
   local color=delta>0 and UI.theme.success or UI.theme.error
   GameTooltip:AddDoubleLine(row.slot or '',string.format('%+.2f',delta),UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],color[1],color[2],color[3]); shown=shown+1
  end
 end
 if shown==0 then GameTooltip:AddLine(Localise('window.metric.no-slot-changes'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3]) end
 GameTooltip:Show()
end)
scoreTile:SetScript('OnLeave',function() GameTooltip:Hide() end)
totalScoreTile:EnableMouse(true)
totalScoreTile:SetScript('OnEnter',function(self)
 if not activeResult then return end
 GameTooltip:SetOwner(self,'ANCHOR_TOP'); GameTooltip:SetText(Localise('window.metric.score-by-slot'),UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 GameTooltip:AddLine(Localise('window.metric.score-by-slot-note'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3],true)
 local groups={{title=Localise('results.breakdown.items'),stats={}},{title=Localise('results.breakdown.enchants'),stats={}},{title=Localise('results.breakdown.gems'),stats={}}}
 local function collect(group,lines)
  for _,line in ipairs(lines or {}) do local entry=group.stats[line.stat] or {raw=0,score=0}; group.stats[line.stat]=entry; entry.raw=entry.raw+(line.value or 0); entry.score=entry.score+(line.score or 0) end
 end
 for _,row in ipairs(activeResult.items or {}) do
  local b=row.scoreBreakdown or {}; collect(groups[1],b.item)
  if b.enchant then collect(groups[2],b.enchant.stats) end
  for _,gem in ipairs(b.gems or {}) do collect(groups[3],gem.stats) end
 end
 for _,group in ipairs(groups) do
  local keys,unweighted,total={}, {}, 0
  for key,value in pairs(group.stats) do
   if math.abs(value.score or 0)<0.0001 then unweighted[#unweighted+1]=key
   else keys[#keys+1]=key; total=total+value.score end
  end
  table.sort(keys); table.sort(unweighted)
  if #keys>0 or #unweighted>0 then
   GameTooltip:AddLine(' ')
   if group.title~=Localise('results.breakdown.items') then GameTooltip:AddLine(group.title,UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3]) end
   if #keys>0 then
    GameTooltip:AddDoubleLine(group.title==Localise('results.breakdown.items') and group.title or Localise('results.breakdown.weighted'),string.format('%.2f',total),UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3],UI.theme.white[1],UI.theme.white[2],UI.theme.white[3])
    for _,key in ipairs(keys) do local value=group.stats[key]; GameTooltip:AddDoubleLine('  '..key..' ['..string.format('%.2f',value.raw)..']',string.format('%.2f',value.score),UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],UI.theme.white[1],UI.theme.white[2],UI.theme.white[3]) end
   end
   if #unweighted>0 then
    GameTooltip:AddLine(Localise('results.breakdown.unweighted'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3])
    for _,key in ipairs(unweighted) do local value=group.stats[key]; GameTooltip:AddDoubleLine('  '..key..' ['..string.format('%.2f',value.raw)..']','—',UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3]) end
   end
  end
 end
 GameTooltip:Show()
end)
totalScoreTile:SetScript('OnLeave',function() GameTooltip:Hide() end)
local recalculate=UI.CreateButton(selector,'WWBestSetRecalculateButton',Localise('window.recalculate'),108,30,true)
recalculate:SetPoint('RIGHT',selector,'RIGHT',-7,0)
local profileMenu=CreateFrame('Frame','WWBestSetProfileMenu',frame); profileMenu:SetWidth(190); profileMenu:SetFrameStrata('DIALOG'); if frame.GetFrameLevel and profileMenu.SetFrameLevel then local level=frame:GetFrameLevel(); if type(level)=='number' then profileMenu:SetFrameLevel(level+20) end end; UI.StylePanel(profileMenu,UI.theme.bg2,UI.theme.accent); profileMenu:SetPoint('TOPLEFT',profileButton,'BOTTOMLEFT',0,0); profileMenu:Hide()
local profileMenuEntries={}
local header=CreateFrame('Frame',nil,frame)
header:SetPoint('TOPLEFT',frame,'TOPLEFT',7,-58); header:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-22,-58); header:SetHeight(24)
UI.StylePanel(header,{0.13,0.13,0.13,1},{0.22,0.22,0.22,1})
local columns={{Localise('results.slot'),0,0.09},{Localise('results.item'),0.09,0.23},{Localise('results.enchant'),0.32,0.24},{Localise('results.gems'),0.56,0.24},{Localise('results.location'),0.80,0.12},{Localise('results.score'),0.92,0.08}}
local ROW_HEIGHT_SINGLE=21
local ROW_HEIGHT=32
local ROW_HEIGHT_MAX=66
local columnLabels={}
for i,column in ipairs(columns) do
 local label=header:CreateFontString(nil,'OVERLAY','GameFontNormalSmall')
 label:SetJustifyH('LEFT'); label:SetTextColor(UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3]); UI.ThemeFont(label,12,true); label:SetText(column[1])
 columnLabels[i]=label
end
local scroll=CreateFrame('ScrollFrame','WWBestSetScrollFrame',frame)
scroll:SetPoint('TOPLEFT',frame,'TOPLEFT',5,-85); scroll:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-24,5)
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
 if item.bag==nil then return item.where=='fixed item' and Localise('results.unknown-location') or Localise('results.in-bags'),'warn' end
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
local function preventTooltipLineWrap()
 local count=GameTooltip.NumLines and GameTooltip:NumLines()
 if type(count)~='number' then return end
 for _,side in ipairs({'TextLeft','TextRight'}) do
  local font=getglobal('GameTooltip'..side..count)
  if font and font.SetWordWrap then font:SetWordWrap(false) end
 end
end
local function makeRow(index)
 local row=CreateFrame('Button',nil,rowContainer)
 row:SetHeight(ROW_HEIGHT); row:SetPoint('TOPLEFT',rowContainer,'TOPLEFT',2,0)
 local band=row:CreateTexture(nil,'BACKGROUND')
 band:SetTexture('Interface\\Buttons\\WHITE8x8')
 band:SetAllPoints(row)
 row.band=band
 band:SetVertexColor(1,1,1,index%2==0 and 0.055 or 0.025)
 local highlight=row:CreateTexture(nil,'HIGHLIGHT')
 highlight:SetTexture('Interface\\Buttons\\WHITE8x8')
 highlight:SetVertexColor(UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
 highlight:SetAlpha(0.16)
 row:SetHighlightTexture(highlight,'ADD')
 local fonts={}
 for i,column in ipairs(columns) do
  local font=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
  font:SetPoint('TOPLEFT',row,'TOPLEFT',column[2]*900+5,-2); font:SetWidth(column[3]*900-10); font:SetJustifyH('LEFT'); font:SetJustifyV('TOP'); font:SetWordWrap(false); UI.ThemeFont(font,13,true)
  fonts[i]=font
 end
 row.slotText,row.itemText,row.enchantText,row.gemText,row.locationText,row.scoreText=fonts[1],fonts[2],fonts[3],fonts[4],fonts[5],fonts[6]
 row.scoreText:SetJustifyH('RIGHT')
 row.fixedText=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 row.fixedText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[2][2]*900+5,-15); row.fixedText:SetWidth(columns[2][3]*900-10); row.fixedText:SetJustifyH('LEFT'); row.fixedText:SetWordWrap(false); UI.ThemeFont(row.fixedText,10,true)
 row.fixedText:SetTextColor(0.90,0.70,0.20)
 row.enchantStatsText=row:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall')
 row.enchantStatsText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[3][2]*900+5,-14)
 row.enchantStatsText:SetWidth(columns[3][3]*900-10); row.enchantStatsText:SetJustifyH('LEFT'); row.enchantStatsText:SetJustifyV('TOP'); row.enchantStatsText:SetWordWrap(false); UI.ThemeFont(row.enchantStatsText,11,true)
 row.itemHover=CreateFrame('Button',nil,row)
 row.itemHover:SetScript('OnEnter',function(self)
  if not row.item or not row.item.link then return end
  GameTooltip:ClearLines(); GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
  if GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(row.item.link)
  elseif GameTooltip.SetItemByID then GameTooltip:SetItemByID(tonumber(row.item.link:match('item:(%d+)'))) end
 end)
 row.itemHover:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row.slotHover=CreateFrame('Button',nil,row)
 row.slotHover:SetScript('OnEnter',function(self)
  if not row.item then return end
  GameTooltip:ClearLines(); GameTooltip:SetOwner(self,'ANCHOR_RIGHT'); GameTooltip:SetText(row.item.slot or '',UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
  local shown=0
  for _,candidate in ipairs(row.item.topCandidates or {}) do
   if (candidate.score or 0)>0 then
    local n=Client.GetItemInfo and Client.GetItemInfo(candidate.link) or candidate.link or Localise('results.unknown-item')
    local c=qualityColor(candidate.link); GameTooltip:AddDoubleLine(n,string.format('%.2f',candidate.score or 0),c[1],c[2],c[3],UI.theme.white[1],UI.theme.white[2],UI.theme.white[3])
    shown=shown+1; if shown>=5 then break end
   end
  end
  GameTooltip:Show()
 end)
 row.slotHover:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row.scoreHover=CreateFrame('Button',nil,row)
 row.scoreHover:SetScript('OnEnter',function(self)
  if not row.item then return end
  local b=row.item.scoreBreakdown or {}
  GameTooltip:ClearLines(); GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
  local itemName=Client.GetItemInfo and Client.GetItemInfo(row.item.link) or row.item.link or Localise('results.unknown-item')
  GameTooltip:SetText(itemName,UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3])
  local function lines(title,entries)
   if not entries or #entries==0 then return end
   if title then GameTooltip:AddLine(title,UI.theme.accent[1],UI.theme.accent[2],UI.theme.accent[3]) end
   local weighted,unweighted={},{}
   for _,line in ipairs(entries) do if math.abs(line.score or 0)<0.0001 then unweighted[#unweighted+1]=line else weighted[#weighted+1]=line end end
   for _,line in ipairs(weighted) do GameTooltip:AddDoubleLine(tostring(line.stat)..' ['..string.format('%.2f',line.value or 0)..']',string.format('%.2f',line.score or 0),UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],UI.theme.white[1],UI.theme.white[2],UI.theme.white[3]) end
   if #unweighted>0 then
    GameTooltip:AddLine(Localise('results.breakdown.unweighted'),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3])
    for _,line in ipairs(unweighted) do GameTooltip:AddDoubleLine(tostring(line.stat)..' ['..string.format('%.2f',line.value or 0)..']','—',UI.theme.text[1],UI.theme.text[2],UI.theme.text[3],UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3]) end
   end
  end
  lines(nil,b.item)
  if b.enchant then GameTooltip:AddLine(' '); lines(Localise('results.breakdown.enchants')..': '..(b.enchant.name or ''),b.enchant.stats) end
  for _,gem in ipairs(b.gems or {}) do GameTooltip:AddLine(' '); lines(Localise('results.breakdown.gems')..': '..(gem.name or gemDisplayName(gem.id)),gem.stats) end
  GameTooltip:Show()
 end)
 row.scoreHover:SetScript('OnLeave',function() GameTooltip:Hide() end)
 row.enchantHover=CreateFrame('Button',nil,row)
 row.enchantHover:SetScript('OnEnter',function(self)
  if not row.item then return end
  GameTooltip:ClearLines(); GameTooltip:SetOwner(self,'ANCHOR_RIGHT')
  local all,seen={},{}
  local function optionKey(option)
   return option.enchantID and ('id:'..tostring(option.enchantID)) or ('name:'..tostring(option.name or ''))
  end
  local function addOption(option)
   local key=optionKey(option)
   if not seen[key] then seen[key]=true; all[#all+1]=option end
  end
  for _,option in ipairs(row.item.idealEnchantAlternatives or {}) do addOption(option) end
  for _,option in ipairs(row.item.idealEnchantTooltipChoices or {}) do addOption(option) end
  local function professionOnly(option)
   local codes=option.reasonCodes or {}
   if #codes==0 then return false end
   for _,code in ipairs(codes) do
    if code~='profession' and code~='profession-skill' then return false end
   end
   return true
  end
  local current,eligible,professionRestricted={}, {}, {}
  local recommendedName=row.item.idealEnchant
  local recommendedOption
  for _,option in ipairs(all) do
   if option.name==recommendedName and #(option.reasons or {})==0 then recommendedOption=option end
   if option.applied then current[#current+1]=option
   elseif (option.score or 0)>0 and #(option.reasons or {})==0 then eligible[#eligible+1]=option
   elseif (option.score or 0)>0 and professionOnly(option) then professionRestricted[#professionRestricted+1]=option end
  end
  table.sort(eligible,function(a,b) if (a.score or 0)~=(b.score or 0) then return (a.score or 0)>(b.score or 0) end return (a.name or '')<(b.name or '') end)
  table.sort(professionRestricted,function(a,b) if (a.score or 0)~=(b.score or 0) then return (a.score or 0)>(b.score or 0) end return (a.name or '')<(b.name or '') end)
  local picked={}
  for index=1,math.min(5,#eligible) do picked[#picked+1]=eligible[index] end
  local recommendedPicked=false
  for _,option in ipairs(picked) do if option.name==recommendedName then recommendedPicked=true end end
  if recommendedOption and not recommendedPicked then
   if #picked>=5 then picked[#picked]=recommendedOption else picked[#picked+1]=recommendedOption end
  end
  -- Profession-gated options are disclosure, not recommendations: show every
  -- level/item-level-valid one even when its raw score falls outside the top five.
  for _,option in ipairs(professionRestricted) do picked[#picked+1]=option end
  local display={}
  for _,option in ipairs(current) do display[#display+1]=option end
  for _,option in ipairs(picked) do
   local duplicate=false
   for _,shown in ipairs(display) do if optionKey(shown)==optionKey(option) then duplicate=true; break end end
   if not duplicate then display[#display+1]=option end
  end
  table.sort(display,function(a,b)
   if (a.score or 0)~=(b.score or 0) then return (a.score or 0)>(b.score or 0) end
   if a.applied~=b.applied then return a.applied end
   return (a.name or '')<(b.name or '')
  end)
  for _,option in ipairs(display) do
   local label='|cffffffff'..(option.name or '')..'|r'
   if option.applied then label=label..' |cff29c763— '..Localise('enhancement.tooltip.applied')..'|r' end
   if option.name==recommendedName and #(option.reasons or {})==0 then label=label..' |cff29c763— '..Localise('enhancement.tooltip.recommended')..'|r' end
   GameTooltip:AddDoubleLine(label,string.format('%.2f',option.score or 0),UI.theme.white[1],UI.theme.white[2],UI.theme.white[3],UI.theme.white[1],UI.theme.white[2],UI.theme.white[3]); preventTooltipLineWrap()
   local stats=FormatIdealEnchantStats and FormatIdealEnchantStats(option.stats)
   if stats and stats~='' then GameTooltip:AddLine('  '..stats,0.82,0.82,0.82,false); preventTooltipLineWrap() end
   if option.proc and option.proc~='' then GameTooltip:AddLine('  '..option.proc,0.78,0.78,0.78,false); preventTooltipLineWrap() end
   if #(option.reasons or {})>0 then GameTooltip:AddLine('  '..table.concat(option.reasons,'; '),UI.theme.muted[1],UI.theme.muted[2],UI.theme.muted[3],true); preventTooltipLineWrap() end
  end
  GameTooltip:Show()
 end)
 row.enchantHover:SetScript('OnLeave',function() GameTooltip:Hide() end)
 local function insertItemLink() if row.link and Client.IsShiftKeyDown and Client.IsShiftKeyDown() and Client.InsertItemLink then Client.InsertItemLink(row.link) end end
 row:SetScript('OnClick',insertItemLink); row.itemHover:SetScript('OnClick',insertItemLink); row.enchantHover:SetScript('OnClick',insertItemLink)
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
 row.fixedText:SetText(item.fixed and Localise('results.fixed-profile-item') or '')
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
 row.scoreText:SetText(string.format('%.2f',item.score or 0))
 local label,kind=locationFor(item)
 row.locationText:SetText(label)
 local palette=kind=='good' and UI.theme.success or kind=='warn' and {0.88,0.70,0.18} or UI.theme.error
 textColor(row.locationText,palette)
 local hasEnchant=item.idealEnchant and item.idealEnchant~=Localise('results.no-enchant')
 local hasEnchantStats=enchantStats~=''
 local height=(hasEnchant and hasEnchantStats) and ROW_HEIGHT or ROW_HEIGHT_SINGLE
 if item.fixed then height=math.max(height,ROW_HEIGHT) end
 if totalSlots>2 then height=math.max(height,math.min(ROW_HEIGHT_MAX,2+totalSlots*12)) end
 row:SetHeight(height)
 row.itemHover:SetHeight(height); row.enchantHover:SetHeight(height); row.slotHover:SetHeight(height); row.scoreHover:SetHeight(height)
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
  local fonts={row.slotText,row.itemText,row.enchantText,row.gemText,row.locationText,row.scoreText}
  for i,font in ipairs(fonts) do
   local column=columns[i]
   font:ClearAllPoints(); font:SetPoint('TOPLEFT',row,'TOPLEFT',column[2]*width+5,-2)
   font:SetWidth(math.max(20,width*column[3]-10))
  end
  row.enchantStatsText:ClearAllPoints(); row.enchantStatsText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[3][2]*width+5,-14)
  row.enchantStatsText:SetWidth(math.max(20,width*columns[3][3]-10))
  row.fixedText:ClearAllPoints(); row.fixedText:SetPoint('TOPLEFT',row,'TOPLEFT',columns[2][2]*width+5,-15); row.fixedText:SetWidth(math.max(20,width*columns[2][3]-10))
  row.itemHover:ClearAllPoints(); row.itemHover:SetPoint('TOPLEFT',row,'TOPLEFT',columns[2][2]*width,0); row.itemHover:SetSize(math.max(20,columns[2][3]*width),row:GetHeight())
  row.enchantHover:ClearAllPoints(); row.enchantHover:SetPoint('TOPLEFT',row,'TOPLEFT',columns[3][2]*width,0); row.enchantHover:SetSize(math.max(20,columns[3][3]*width),row:GetHeight())
  row.slotHover:ClearAllPoints(); row.slotHover:SetPoint('TOPLEFT',row,'TOPLEFT',columns[1][2]*width,0); row.slotHover:SetSize(math.max(20,columns[1][3]*width),row:GetHeight())
  row.scoreHover:ClearAllPoints(); row.scoreHover:SetPoint('TOPLEFT',row,'TOPLEFT',columns[6][2]*width,0); row.scoreHover:SetSize(math.max(20,columns[6][3]*width),row:GetHeight())
 end
end
updateColumns()
refresh=function()
 local results=WeightsWatcher.bestSetResults or {}; if selected>#results then selected=1 end
 local result=results[selected]
 activeResult=result
 if not result then
  activeResult=nil
  profileButton:SetText(Localise('results.none'))
  scoreValue:SetText(WeightsWatcher.searchRunning and Localise('set.search.short') or '—'); totalScoreValue:SetText('—'); targetsValue:SetText('—')
  for _,row in ipairs(slotRows) do row:Hide(); row.item=nil end
  if WeightsWatcher.RefreshMainWindowSummary then WeightsWatcher.RefreshMainWindowSummary(nil) end
  return
 end
 profileButton:SetText((WeightsWatcher.FormatProfileName(result.class, result.name) or Localise('window.recommended')))
 scoreValue:SetText(string.format('%.2f',result.delta or 0)); totalScoreValue:SetText(string.format('%.2f',result.totalScore or 0))
 local totalCaps,metCaps=0,0; for key,cap in pairs(result.caps or {}) do if type(cap)=='number' and cap>0 then totalCaps=totalCaps+1; if ((result.totals or {})[key] or 0)>=cap then metCaps=metCaps+1 end end end
 targetsValue:SetText(totalCaps>0 and string.format('%d / %d',metCaps,totalCaps) or '—')
 local totalHeight,visibleRows=0,0
 for i,row in ipairs(slotRows) do
  local height=updateRow(row,result.items[i],i)
  if height>0 then
   visibleRows=visibleRows+1
   -- Rows can be omitted (for example, an empty offhand next to a two-hander).
   -- Stripe by displayed row order, not equipment-slot index.
   row.band:SetVertexColor(1,1,1,visibleRows%2==0 and 0.055 or 0.025)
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
scroll:SetScript('OnMouseWheel',function(_,delta) scrollBy(-delta*44/ROW_HEIGHT) end)
scroll:SetScript('OnShow',refresh)
scroll:SetScript('OnSizeChanged',function() updateColumns(); refresh() end)
local function rebuildProfileMenu()
 for _,entry in ipairs(profileMenuEntries) do entry:Hide() end
 profileMenuEntries={}
 for index,result in ipairs(WeightsWatcher.bestSetResults or {}) do
  local button=CreateFrame('Button',nil,profileMenu); button:SetHeight(24); button:SetPoint('TOPLEFT',profileMenu,'TOPLEFT',4,-4-(index-1)*25); button:SetPoint('TOPRIGHT',profileMenu,'TOPRIGHT',-4,-4-(index-1)*25)
  local label=button:CreateFontString(nil,'OVERLAY','GameFontHighlightSmall'); label:SetPoint('LEFT',button,'LEFT',7,0); label:SetJustifyH('LEFT'); label:SetPoint('RIGHT',button,'RIGHT',-7,0); label:SetWordWrap(false); label:SetText(WeightsWatcher.FormatProfileName(result.class,result.name) or result.name)
  button:SetScript('OnClick',function() selected=index; profileMenu:Hide(); refresh() end)
  profileMenuEntries[#profileMenuEntries+1]=button
 end
 profileMenu:SetHeight(math.max(28,#profileMenuEntries*25+8))
end
profileButton:SetScript('OnClick',function() rebuildProfileMenu(); if profileMenu:IsShown() then profileMenu:Hide() else profileMenu:Show() end end)
recalculate:SetScript('OnClick',function() if WeightsWatcher.searchRunning then WeightsWatcher.CancelMainWindowSearch() else WeightsWatcher.BestSet() end end)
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
