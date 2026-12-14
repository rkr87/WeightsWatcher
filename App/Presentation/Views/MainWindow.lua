local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

-- Unified PrioCast-inspired shell for settings, weights/targets and set recommendations.
local UI=WeightsWatcher.UITheme
local theme=UI.theme
local main=CreateFrame('Frame','WWMainWindow',UIParent)
main:SetWidth(940); main:SetHeight(690); main:SetFrameStrata('DIALOG'); main:SetMovable(true); main:EnableMouse(true)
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
titlebar:SetScript('OnDragStart',function() main:StartMoving() end); titlebar:SetScript('OnDragStop',function() main:StopMovingOrSizing() end)
local title=fontString(titlebar,'LEFT',titlebar,'LEFT',12,0,18,true,theme.accent,'LEFT')
title:SetText(Localise('window.title'))
local close=UI.CreateCloseButton(titlebar,'WWMainWindowCloseButton'); close:SetPoint('RIGHT',titlebar,'RIGHT',-7,0)
local tabs={}
local names={{'config',Localise('window.configuration')},{'weights',Localise('window.weights')},{'set',Localise('window.recommended')}}
for index,entry in ipairs(names) do
 local key,label=entry[1],entry[2]
 local button=UI.CreateButton(main,'WWMainTab'..index,label,158,28,false)
 button:SetPoint('TOPLEFT',main,'TOPLEFT',18+(index-1)*164,-41)
 button:SetScript('OnClick',function() WeightsWatcher.SelectMainWindowTab(key) end)
 tabs[key]=button
end
local context=CreateFrame('Frame',nil,main)
context:SetPoint('TOPLEFT',main,'TOPLEFT',12,-76); context:SetPoint('TOPRIGHT',main,'TOPRIGHT',-12,-76); context:SetHeight(29)
UI.StylePanel(context,theme.bg2,theme.border)
local contextText=fontString(context,'LEFT',context,'LEFT',10,0,12,false,theme.text,'LEFT')
local statusFooter=fontString(main,'BOTTOMLEFT',main,'BOTTOMLEFT',14,8,10,false,theme.muted,'LEFT')
local pageArea=CreateFrame('Frame','WWMainPageArea',main)
pageArea:SetPoint('TOPLEFT',main,'TOPLEFT',12,-110); pageArea:SetPoint('BOTTOMRIGHT',main,'BOTTOMRIGHT',-12,70)
UI.StylePanel(pageArea,{0.07,0.07,0.07,0.92},theme.border)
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
sticky:SetPoint('BOTTOMLEFT',main,'BOTTOMLEFT',12,27); sticky:SetPoint('BOTTOMRIGHT',main,'BOTTOMRIGHT',-12,27); sticky:SetHeight(34)
local metrics={}
local labels={Localise('window.metric.score'),Localise('window.metric.hit'),Localise('window.metric.expertise'),Localise('window.metric.targets')}
for i,label in ipairs(labels) do
 local tile=CreateFrame('Frame',nil,sticky); tile:SetSize(125,32); tile:SetPoint('LEFT',sticky,'LEFT',(i-1)*132,0)
 UI.StylePanel(tile,theme.bg2,theme.border)
 local name=fontString(tile,'LEFT',tile,'LEFT',6,0,10,true,theme.muted,'LEFT'); name:SetText(label)
 local value=fontString(tile,'RIGHT',tile,'RIGHT',-6,0,13,true,theme.white,'RIGHT'); value:SetText('—')
 metrics[i]={name=name,value=value}
end
local recalc=UI.CreateButton(sticky,'WWMainRecalculateButton',Localise('window.recalculate'),104,25,false)
recalc:SetPoint('RIGHT',sticky,'RIGHT',-116,0); recalc:SetScript('OnClick',function() WeightsWatcher.BestSet() end)
local cancel=UI.CreateButton(sticky,'WWMainCancelButton',Localise('window.cancel'),105,25,false)
cancel:SetPoint('RIGHT',sticky,'RIGHT',0,0); cancel:SetScript('OnClick',function() if WeightsWatcher.CancelMainWindowSearch then WeightsWatcher.CancelMainWindowSearch() end end)
cancel:Disable()
function WeightsWatcher.SetMainWindowStatus(message,kind)
 if not message or message=='' then statusFooter:SetText(Localise('window.footer')); statusFooter:SetTextColor(theme.muted[1],theme.muted[2],theme.muted[3]); return end
 statusFooter:SetText(message)
 local color=kind=='good' and theme.success or kind=='bad' and theme.error or kind=='warn' and {0.90,0.70,0.20} or theme.muted
 statusFooter:SetTextColor(color[1],color[2],color[3])
end
function WeightsWatcher.SetMainWindowSearchState(running)
 if running then cancel:Enable() else cancel:Disable() end
 if WeightsWatcher.RefreshBestSetResults then WeightsWatcher.RefreshBestSetResults() end
end
function WeightsWatcher.RefreshMainWindowSummary(result)
 local function setValue(index,text,color)
  metrics[index].value:SetText(text or '—')
  local c=color or theme.white; metrics[index].value:SetTextColor(c[1],c[2],c[3])
 end
 if not result then
  setValue(1,WeightsWatcher.searchRunning and 'Searching…' or '—',WeightsWatcher.searchRunning and theme.accent or theme.muted)
  setValue(2,'—',theme.muted); setValue(3,'—',theme.muted); setValue(4,'—',theme.muted); return
 end
 local score=WeightsWatcher.searchRunning and 'Searching…' or string.format('%+.2f',result.delta or 0)
 setValue(1,score,WeightsWatcher.searchRunning and theme.accent or theme.white)
 local function rating(key)
  local cap=(result.caps or {})[key] or 0
  if cap<=0 then return Localise('window.no-target'),theme.muted end
  local value=(result.totals or {})[key] or 0
  return string.format('%.0f / %.0f',value,cap),value>=cap and theme.success or {0.90,0.70,0.20}
 end
 local hit,hitColor=rating('hit'); setValue(2,hit,hitColor)
 local expertise,expertiseColor=rating('expertise'); setValue(3,expertise,expertiseColor)
 local total,met=0,0
 for key,cap in pairs(result.caps or {}) do if cap>0 then total=total+1; if ((result.totals or {})[key] or 0)>=cap then met=met+1 end end end
 setValue(4,total>0 and string.format('%d / %d',met,total) or Localise('window.no-caps'),total>0 and met==total and theme.success or theme.white)
end
local currentTab
local function applyTab(key)
 currentTab=key; main.activeTab=key
 ww_mainWindowSwitching=true
 for name,page in pairs(pageFrames) do
  if name==key then page:Show() else page:Hide() end
  UI.SetButtonActive(tabs[name],name==key)
 end
 if key=='set' then sticky:Show() else sticky:Hide() end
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
local function updateContext()
 local character=UnitName and UnitName('player') or 'Character'
 local class; if UnitClass then local _,className=UnitClass('player'); class=className end
 local _,profile=WeightsWatcher.Services.settings:GetCurrentScale()
 contextText:SetText(Localise('window.context',{character=character or 'Character',class=class or '',profile=profile or ''}))
end
main:SetScript('OnShow', updateContext)
WeightsWatcher.UpdateMainWindowContext = updateContext
function WeightsWatcher.MainWindowTab() return currentTab end
for key,page in pairs(pageFrames) do if page then page:Hide() end; UI.SetButtonActive(tabs[key],key=='weights') end
currentTab='weights'; main.activeTab='weights'
WeightsWatcher.SetMainWindowStatus('WeightsWatcher · set-aware optimizer')
