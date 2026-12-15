local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

function WeightsWatcher.CreateMainWindow()
 if WWMainWindow then return WWMainWindow end

-- Unified PrioCast-inspired shell for settings, weights/targets and set recommendations.
local UI=WeightsWatcher.UITheme
local theme=UI.theme
local settings=WeightsWatcher.Services and WeightsWatcher.Services.settings
local main=CreateFrame('Frame','WWMainWindow',UIParent)
main:SetWidth(940); main:SetHeight(690); main:SetFrameStrata('DIALOG'); main:SetMovable(true); main:EnableMouse(true)
main:SetResizable(true); main:SetMinResize(MAIN_WINDOW_MIN_WIDTH,MAIN_WINDOW_MIN_HEIGHT); main:SetMaxResize(MAIN_WINDOW_MAX_WIDTH,MAIN_WINDOW_MAX_HEIGHT)
if main.SetClampedToScreen then main:SetClampedToScreen(true) end
main:SetPoint('CENTER')
UI.StylePanel(main,theme.bg,theme.border)
main:Hide(); main.activeTab='set'
local function fontString(parent,point,relative,relativePoint,x,y,size,bold,color,justify)
 local fs=parent:CreateFontString(nil,'OVERLAY','GameFontNormal')
 fs:SetPoint(point,relative or parent,relativePoint or point,x or 0,y or 0)
 UI.ThemeFont(fs,size or 13,bold)
 if color then fs:SetTextColor(color[1],color[2],color[3]) end
 if justify then fs:SetJustifyH(justify) end
 return fs
end
local titlebar=CreateFrame('Frame',nil,main)
titlebar:SetPoint('TOPLEFT',main,'TOPLEFT',1,-1); titlebar:SetPoint('TOPRIGHT',main,'TOPRIGHT',-1,-1); titlebar:SetHeight(36)
UI.StylePanel(titlebar,theme.bg2,theme.border)
titlebar:EnableMouse(true); titlebar:RegisterForDrag('LeftButton')
titlebar:SetScript('OnDragStart',function() main:StartMoving() end); titlebar:SetScript('OnDragStop',function() main:StopMovingOrSizing(); if settings and settings.SaveWindowGeometry then settings:SaveWindowGeometry(main:GetWidth(),main:GetHeight(),main:GetLeft(),main:GetBottom()) end end)
local title=fontString(titlebar,'LEFT',titlebar,'LEFT',12,0,18,true,theme.accent,'LEFT')
title:SetText(Localise('window.title'))
local close=UI.CreateCloseButton(titlebar,'WWMainWindowCloseButton'); close:SetPoint('RIGHT',titlebar,'RIGHT',-7,0)
local resizeHandles={}
local function clamp(value,minimum,maximum) return math.max(minimum,math.min(maximum,value)) end
local function screenSize()
 return (UIParent.GetWidth and UIParent:GetWidth() or 1920),(UIParent.GetHeight and UIParent:GetHeight() or 1080)
end
local function clampGeometry(left,bottom,width,height)
 local sw,sh=screenSize()
 width=clamp(width,MAIN_WINDOW_MIN_WIDTH,math.max(MAIN_WINDOW_MIN_WIDTH,sw-80))
 height=clamp(height,MAIN_WINDOW_MIN_HEIGHT,math.max(MAIN_WINDOW_MIN_HEIGHT,sh-100))
 left=clamp(left,12,math.max(12,sw-width-12)); bottom=clamp(bottom,12,math.max(12,sh-height-12))
 return left,bottom,width,height
end
local function applyGeometry(left,bottom,width,height)
 left,bottom,width,height=clampGeometry(left,bottom,width,height)
 local oldWidth=main.GetWidth and main:GetWidth() or 0; local oldHeight=main.GetHeight and main:GetHeight() or 0
 if math.abs(oldWidth-width)>0.5 or math.abs(oldHeight-height)>0.5 then main:SetSize(width,height) end
 local oldLeft=main.GetLeft and main:GetLeft(); local oldBottom=main.GetBottom and main:GetBottom()
 if not oldLeft or not oldBottom or math.abs(oldLeft-left)>0.5 or math.abs(oldBottom-bottom)>0.5 then
  main:ClearAllPoints(); main:SetPoint('BOTTOMLEFT',UIParent,'BOTTOMLEFT',left,bottom)
 end
end
local function addResizeHandle(name,direction,width,height,points)
 local handle=CreateFrame('Button',name,main)
 if width then handle:SetWidth(width) end
 if height then handle:SetHeight(height) end
 for _,point in ipairs(points) do handle:SetPoint(unpack(point)) end
 handle:RegisterForDrag('LeftButton'); handle:SetMovable(true)
 local lines={}
 local function makeLine(p1,r1,p2,r2,horizontal)
  local line=handle:CreateTexture(nil,'OVERLAY')
  line:SetTexture('Interface\\Buttons\\WHITE8x8'); line:SetVertexColor(theme.accent[1],theme.accent[2],theme.accent[3],1)
  line:SetPoint(p1,main,r1,0,0); line:SetPoint(p2,main,r2,0,0)
  if horizontal then line:SetHeight(2) else line:SetWidth(2) end
  line:Hide(); lines[#lines+1]=line
 end
 local function top() makeLine('TOPLEFT','TOPLEFT','TOPRIGHT','TOPRIGHT',true) end
 local function bottom() makeLine('BOTTOMLEFT','BOTTOMLEFT','BOTTOMRIGHT','BOTTOMRIGHT',true) end
 local function left() makeLine('TOPLEFT','TOPLEFT','BOTTOMLEFT','BOTTOMLEFT',false) end
 local function right() makeLine('TOPRIGHT','TOPRIGHT','BOTTOMRIGHT','BOTTOMRIGHT',false) end
 if direction=='N' then top() elseif direction=='S' then bottom() elseif direction=='E' then right() elseif direction=='W' then left()
 elseif direction=='NE' then top(); right() elseif direction=='NW' then top(); left() elseif direction=='SE' then bottom(); right() else bottom(); left() end
 local function highlight(show) for _,line in ipairs(lines) do if show then line:Show() else line:Hide() end end end
 handle:SetFrameLevel((main:GetFrameLevel() or 1)+20)
 handle:SetScript('OnEnter',function() highlight(true) end)
 handle:SetScript('OnLeave',function(self) if not self._resizing then highlight(false) end end)
 handle:SetScript('OnDragStart',function(self)
  self._resizing=true; highlight(true)
  local x,y=WeightsWatcher.Services.client.GetCursorPosition(); if not x or not y then return end; local scale=main:GetEffectiveScale() or 1
  self._sx,self._sy=x/scale,y/scale; self._left,self._bottom=main:GetLeft(),main:GetBottom()
  self._width,self._height=main:GetWidth(),main:GetHeight(); self._right=self._left+self._width; self._top=self._bottom+self._height
  self._resizeElapsed=0
  self:SetScript('OnUpdate',function(edge,elapsed)
   edge._resizeElapsed=edge._resizeElapsed+(elapsed or 0)
   if edge._resizeElapsed<0.033 then return end
   edge._resizeElapsed=0
   local cx,cy=WeightsWatcher.Services.client.GetCursorPosition(); if not cx or not cy then return end
   local currentScale=main:GetEffectiveScale() or 1
   local dx,dy=cx/currentScale-edge._sx,cy/currentScale-edge._sy
   local left,right,bottom,top=edge._left,edge._right,edge._bottom,edge._top
   if direction:find('W',1,true) then left=left+dx end
   if direction:find('E',1,true) then right=right+dx end
   if direction:find('S',1,true) then bottom=bottom+dy end
   if direction:find('N',1,true) then top=top+dy end
   local nw,nh=clamp(right-left,MAIN_WINDOW_MIN_WIDTH,MAIN_WINDOW_MAX_WIDTH),clamp(top-bottom,MAIN_WINDOW_MIN_HEIGHT,MAIN_WINDOW_MAX_HEIGHT)
   if direction:find('W',1,true) then left=right-nw else right=left+nw end
   if direction:find('S',1,true) then bottom=top-nh else top=bottom+nh end
   applyGeometry(left,bottom,nw,nh)
  end)
 end)
 handle:SetScript('OnDragStop',function(self)
  self._resizing=false; self:SetScript('OnUpdate',nil); highlight(handle.IsMouseOver and handle:IsMouseOver() or false)
  local left,bottom,width,height=clampGeometry(main:GetLeft(),main:GetBottom(),main:GetWidth(),main:GetHeight())
  applyGeometry(left,bottom,width,height)
  if settings and settings.SaveWindowGeometry then settings:SaveWindowGeometry(main:GetWidth(),main:GetHeight(),main:GetLeft(),main:GetBottom()) end
 end)
 resizeHandles[#resizeHandles+1]=handle
 return handle
end
addResizeHandle('WWMainWindowResizeN','N',nil,7,{{'TOPLEFT',main,'TOPLEFT',8,-34},{'TOPRIGHT',main,'TOPRIGHT',-8,-34}})
addResizeHandle('WWMainWindowResizeS','S',nil,7,{{'BOTTOMLEFT',main,'BOTTOMLEFT',8,2},{'BOTTOMRIGHT',main,'BOTTOMRIGHT',-8,2}})
addResizeHandle('WWMainWindowResizeE','E',7,nil,{{'TOPRIGHT',main,'TOPRIGHT',-2,-42},{'BOTTOMRIGHT',main,'BOTTOMRIGHT',-2,8}})
addResizeHandle('WWMainWindowResizeW','W',7,nil,{{'TOPLEFT',main,'TOPLEFT',2,-42},{'BOTTOMLEFT',main,'BOTTOMLEFT',2,8}})
addResizeHandle('WWMainWindowResizeNE','NE',14,14,{{'TOPRIGHT',main,'TOPRIGHT',-2,-34}})
addResizeHandle('WWMainWindowResizeNW','NW',14,14,{{'TOPLEFT',main,'TOPLEFT',2,-34}})
addResizeHandle('WWMainWindowResizeSE','SE',14,14,{{'BOTTOMRIGHT',main,'BOTTOMRIGHT',-2,2}})
addResizeHandle('WWMainWindowResizeSW','SW',14,14,{{'BOTTOMLEFT',main,'BOTTOMLEFT',2,2}})
main:SetScript('OnMouseUp',function() main:StopMovingOrSizing() end)
local tabs={}
local names={{'config',Localise('window.configuration')},{'weights',Localise('window.weights')},{'set',Localise('window.recommended')}}
for index,entry in ipairs(names) do
 local key,label=entry[1],entry[2]
 local button=UI.CreateButton(main,'WWMainTab'..index,label,158,28,false)
 button:SetPoint('TOPLEFT',main,'TOPLEFT',18+(index-1)*164,-41)
 button:SetScript('OnClick',function() WeightsWatcher.SelectMainWindowTab(key) end)
 tabs[key]=button
end
local pageArea=CreateFrame('Frame','WWMainPageArea',main)
pageArea:SetPoint('TOPLEFT',main,'TOPLEFT',12,-76); pageArea:SetPoint('BOTTOMRIGHT',main,'BOTTOMRIGHT',-12,12)
UI.StylePanel(pageArea,theme.bg,theme.border)
if ww_config then ww_config:Hide() end
if ww_weights then ww_weights:Hide() end
local pageFrames={
 config=WeightsWatcher.CreateConfigurationPage(pageArea),
 weights=WeightsWatcher.CreateWeightsPage(pageArea),
 set=WWBestSetResults,
}
for _,page in pairs(pageFrames) do
 page:SetParent(pageArea); page:ClearAllPoints(); page:SetAllPoints(pageArea); page:SetFrameStrata('DIALOG'); page:Hide()
end
local sticky=CreateFrame('Frame','WWMainStickySummary',main)
sticky:Hide()
sticky:SetPoint('BOTTOMLEFT',main,'BOTTOMLEFT',12,10); sticky:SetPoint('BOTTOMRIGHT',main,'BOTTOMRIGHT',-12,10); sticky:SetHeight(34)
local metrics={}
local labels={Localise('window.metric.score'),Localise('window.metric.targets')}
local targetsTile
for i,label in ipairs(labels) do
 local tile=CreateFrame('Frame',nil,sticky); tile:SetSize(i==1 and 145 or 175,32); tile:SetPoint('LEFT',sticky,'LEFT',i==1 and 0 or 152,0)
 UI.StylePanel(tile,theme.bg2,theme.border)
 local name=fontString(tile,'LEFT',tile,'LEFT',6,0,10,true,theme.muted,'LEFT'); name:SetText(label)
 local value=fontString(tile,'RIGHT',tile,'RIGHT',-6,0,13,true,theme.white,'RIGHT'); value:SetText('—')
 metrics[i]={name=name,value=value,tile=tile}
 if i==2 then targetsTile=tile end
end
local targetLabelKeys={hit='targets.hit',spellhit='targets.spellhit',rangedhit='targets.rangedhit',expertise='targets.expertise',arp='targets.arp',defense='targets.defense',priority='targets.priority'}
local currentSummary
if targetsTile then
 targetsTile:EnableMouse(true)
 targetsTile:SetScript('OnEnter',function(self)
  if not currentSummary then return end
  GameTooltip:SetOwner(self,'ANCHOR_TOP')
  GameTooltip:SetText(Localise('window.metric.targets'),theme.accent[1],theme.accent[2],theme.accent[3])
  local keys={}; for key,cap in pairs(currentSummary.caps or {}) do if type(cap)=='number' and cap>0 then keys[#keys+1]=key end end
  table.sort(keys)
  if #keys==0 then GameTooltip:AddLine(Localise('window.no-caps'),theme.muted[1],theme.muted[2],theme.muted[3]) end
  for _,key in ipairs(keys) do
   local cap=currentSummary.caps[key]
   local achieved=(currentSummary.totals or {})[key] or 0
   local color=achieved>=cap and theme.success or {0.90,0.70,0.20}
   GameTooltip:AddDoubleLine(Localise(targetLabelKeys[key] or key),string.format('%.0f / %.0f',achieved,cap),theme.text[1],theme.text[2],theme.text[3],color[1],color[2],color[3])
  end
  GameTooltip:Show()
 end)
 targetsTile:SetScript('OnLeave',function() GameTooltip:Hide() end)
end
local scoreTile=metrics[1] and metrics[1].tile
if scoreTile then
 scoreTile:EnableMouse(true)
 scoreTile:SetScript('OnEnter',function(self)
  if not currentSummary or WeightsWatcher.searchRunning then return end
  GameTooltip:SetOwner(self,'ANCHOR_TOP')
  GameTooltip:SetText(Localise('window.metric.score-by-slot'),theme.accent[1],theme.accent[2],theme.accent[3])
  GameTooltip:AddLine(Localise('window.metric.score-by-slot-note'),theme.muted[1],theme.muted[2],theme.muted[3],true)
  local groups={{key='items',title=Localise('results.breakdown.items'),stats={}},{key='enchants',title=Localise('results.breakdown.enchants'),stats={}},{key='gems',title=Localise('results.breakdown.gems'),stats={}}}
  local function collect(target,lines)
   for _,line in ipairs(lines or {}) do
    local entry=target.stats[line.stat] or {raw=0,score=0}; target.stats[line.stat]=entry
    entry.raw=entry.raw+(line.value or 0); entry.score=entry.score+(line.score or 0)
   end
  end
  for _,row in ipairs(currentSummary.items or {}) do
   local b=row.scoreBreakdown or {}; collect(groups[1],b.item)
   if b.enchant then collect(groups[2],b.enchant.stats) end
   for _,gem in ipairs(b.gems or {}) do collect(groups[3],gem.stats) end
  end
  for _,group in ipairs(groups) do
   local keys,total={},0
   for key,item in pairs(group.stats) do keys[#keys+1]=key; total=total+item.score end
   table.sort(keys)
   if #keys>0 then
    GameTooltip:AddLine(' ')
    GameTooltip:AddDoubleLine(group.title,string.format('%.2f',total),theme.accent[1],theme.accent[2],theme.accent[3],theme.white[1],theme.white[2],theme.white[3])
    for _,key in ipairs(keys) do
     local item=group.stats[key]
     GameTooltip:AddDoubleLine('  '..key,string.format('%.2f raw / %.2f weighted',item.raw,item.score),theme.text[1],theme.text[2],theme.text[3],theme.white[1],theme.white[2],theme.white[3])
    end
   end
  end
  GameTooltip:Show()
 end)
 scoreTile:SetScript('OnLeave',function() GameTooltip:Hide() end)
end
local recalc=UI.CreateButton(sticky,'WWMainRecalculateButton',Localise('window.recalculate'),104,25,false)
recalc:SetPoint('RIGHT',sticky,'RIGHT',-8,0)
recalc:SetScript('OnClick',function() if WeightsWatcher.searchRunning then if WeightsWatcher.CancelMainWindowSearch then WeightsWatcher.CancelMainWindowSearch() end else WeightsWatcher.BestSet() end end)
function WeightsWatcher.SetMainWindowStatus(message,kind) end
function WeightsWatcher.SetMainWindowSearchState(running)
 recalc:SetText(running and Localise('window.cancel') or Localise('window.recalculate'))
 if WWBestSetRecalculateButton then WWBestSetRecalculateButton:SetText(running and Localise('window.cancel') or Localise('window.recalculate')) end
 if WeightsWatcher.RefreshBestSetResults then WeightsWatcher.RefreshBestSetResults() end
end
function WeightsWatcher.RefreshMainWindowSummary(result)
 local function setValue(index,text,color)
  metrics[index].value:SetText(text or '—')
  local c=color or theme.white; metrics[index].value:SetTextColor(c[1],c[2],c[3])
 end
 currentSummary=result
 if not result then
  setValue(1,WeightsWatcher.searchRunning and Localise('set.search.short') or '—',WeightsWatcher.searchRunning and theme.accent or theme.muted)
  setValue(2,'—',theme.muted)
  return
 end
 local score=WeightsWatcher.searchRunning and Localise('set.search.short') or string.format('%.2f',result.totalScore or 0)
 setValue(1,score,WeightsWatcher.searchRunning and theme.accent or theme.white)
 local total,met=0,0
 for key,cap in pairs(result.caps or {}) do
  if type(cap)=='number' and cap>0 then
   total=total+1
   if ((result.totals or {})[key] or 0)>=cap then met=met+1 end
  end
 end
 setValue(2,total>0 and string.format('%d / %d',met,total) or Localise('window.no-caps'),total>0 and met==total and theme.success or theme.white)
end
local currentTab
local function applyTab(key)
 currentTab=key; main.activeTab=key
 ww_mainWindowSwitching=true
 for name,page in pairs(pageFrames) do
  if name==key then page:Show() else page:Hide() end
  UI.SetButtonActive(tabs[name],name==key)
 end
 sticky:Hide()
 ww_mainWindowSwitching=false
 if key=='set' and WeightsWatcher.RefreshBestSetResults then WeightsWatcher.RefreshBestSetResults() end
end
function WeightsWatcher.SelectMainWindowTab(key)
 if not pageFrames[key] then key='set' end
 applyTab(key)
end
function WeightsWatcher.OpenMainWindow(key)
 key=key or 'weights'
 if key=='configuration' then key='config' end
 if key=='targets' then key='weights' end
 if key=='recommended' then key='set' end
 main:Show(); WeightsWatcher.SelectMainWindowTab(key)
 return true
end
local function hideMain()
 ww_mainWindowSwitching=true
 main:Hide()
 for _,page in pairs(pageFrames) do page:Hide() end
 ww_mainWindowSwitching=false
end
local function closeMain() hideMain() end
close:SetScript('OnClick',closeMain)
main:SetScript('OnHide',function(self)
 if ww_mainWindowSwitching then return end
 -- Escape invokes Hide on UISpecialFrames. Restore the window until pending
 -- weight edits have been confirmed, then close through the same safe path.
 self:Show()
 hideMain()
end)
if UISpecialFrames then
 for i=#UISpecialFrames,1,-1 do
  if UISpecialFrames[i]=='ww_weights' or UISpecialFrames[i]=='ww_config' or UISpecialFrames[i]=='WWBestSetResults' then table.remove(UISpecialFrames,i) end
 end
 table.insert(UISpecialFrames,'WWMainWindow')
end
local sizeApplied=false
main:SetScript('OnShow',function()
 if sizeApplied or not settings or not settings.GetWindowSize then return end
 local geometry=settings.GetWindowGeometry and settings.GetWindowGeometry() or settings.GetWindowSize()
 if type(geometry)=='table' and type(geometry.width)=='number' and type(geometry.height)=='number' then
  local left=type(geometry.left)=='number' and geometry.left or (main:GetLeft() or 12)
  local bottom=type(geometry.bottom)=='number' and geometry.bottom or (main:GetBottom() or 12)
  applyGeometry(left,bottom,geometry.width,geometry.height)
 end
 sizeApplied=true
end)
main:SetScript('OnSizeChanged',function() end)
function WeightsWatcher.MainWindowTab() return currentTab end
for key,page in pairs(pageFrames) do if page then page:Hide() end; UI.SetButtonActive(tabs[key],key=='weights') end
currentTab='weights'; main.activeTab='weights'
WeightsWatcher.SetMainWindowStatus('WeightsWatcher · set-aware optimizer')
 return main
end
