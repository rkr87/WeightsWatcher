-- Unified shell smoke test: tabs, command routing, close and fixed summary state.
local mt
mt={__index=function(t,k)
 if k=='CreateFontString' or k=='CreateTexture' then return function() return setmetatable({scripts={}},mt) end end
 if k=='Left' or k=='Middle' or k=='Right' or k=='GetFontString' or k=='hooks' or k=='title' or k=='closeButton' or k=='defaultsButton' or k=='newWeightButton' or k=='weightFrame' or k=='category' or k=='class' or k=='shown' then return nil end
 if k=='SetScript' then return function(self,name,fn) self.scripts[name]=fn end end
 if k=='HookScript' then return function(self,name,fn) self.hooks=self.hooks or {}; self.hooks[name]=fn end end
 if k=='GetName' then return function(self) return self.name end end
 if k=='IsShown' then return function(self) return self.shown end end
 if k=='Show' then return function(self) self.shown=true end end
 if k=='Hide' then return function(self) self.shown=false end end
 if k=='Enable' then return function(self) self.enabled=true end end
 if k=='Disable' then return function(self) self.enabled=false end end
 if k=='SetText' then return function(self,v) self.text=v end end
 if k=='SetTextColor' then return function(self,r,g,b) self.color={r,g,b} end end
 return function() end
end}
function CreateFrame(kind,name,parent,template) local f=setmetatable({name=name,scripts={},parent=parent},mt); if name then _G[name]=f end; return f end
UIParent={}; UISpecialFrames={}
ww_config=CreateFrame('Frame','ww_config',UIParent); ww_config.title=CreateFrame('Frame',nil,ww_config); ww_config.closeButton=CreateFrame('Button',nil,ww_config)
ww_weights=CreateFrame('Frame','ww_weights',UIParent); ww_weights.title=CreateFrame('Frame',nil,ww_weights); ww_weights.closeButton=CreateFrame('Button',nil,ww_weights); ww_weights.rightPanel=CreateFrame('Frame',nil,ww_weights)
WWBestSetResults=CreateFrame('Frame','WWBestSetResults',UIParent)
ww_localization={config='config',weights='weights'}
function ww_configDiscardChanges(fn) fn() end
local selectedScale
function ww_configSelectWeight(weight) selectedScale=weight.name end
function UnitName() return 'Mockchar' end
function UnitClass() return 'Warrior','WARRIOR' end
WeightsWatcher={playerClass='WARRIOR',SetSelectedScale=function() end}
assert(loadfile('ui_theme.lua'))()
ww_commandHandler=function() end
assert(loadfile('main_window.lua'))()
assert(not WWMainWindow.shown)
ww_configSelectWeight({category={class='WARRIOR'},name='Arms'})
assert(selectedScale=='Arms')
WeightsWatcher.OpenMainWindow('set')
assert(WWMainWindow.shown and WWMainWindow.activeTab=='set')
assert(WWBestSetResults.shown and not ww_config.shown and not ww_weights.shown)
WWMainTab2.scripts.OnClick()
assert(ww_weights.shown and WWMainWindow.activeTab=='weights' and not WWBestSetResults.shown)
ww_commandHandler('config')
assert(ww_config.shown and WWMainWindow.activeTab=='config' and not ww_weights.shown)
WeightsWatcher.RefreshMainWindowSummary({delta=4.25,caps={hit=80,expertise=22},totals={hit=80,expertise=19}})
assert(WWMainStickySummary.shown==nil or WWMainStickySummary.shown==false)
assert(WWMainWindowCloseButton.scripts.OnClick)
WWMainWindowCloseButton.scripts.OnClick()
assert(not WWMainWindow.shown and not ww_config.shown and not ww_weights.shown)
