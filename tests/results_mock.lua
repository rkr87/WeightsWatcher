-- Smoke-test result viewer construction, selection, hover, and reopening using UI mocks.
local frames={}; local dropdownInit
local noop=function() end
local mt; mt={__index=function(t,k)
 if k=='CreateFontString' or k=='CreateTexture' then return function() return setmetatable({scripts={}},mt) end end
 if k=='Left' or k=='Middle' or k=='Right' or k=='GetFontString' then return nil end
 if k=='GetWidth' then return function() return 900 end end
 if k=='GetHeight' then return function() return 430 end end
 if k=='SetScript' then return function(self,n,f) self.scripts[n]=f end end
 if k=='GetName' then return function(self) return self.name end end
 if k=='IsShown' then return function(self) return self.shown end end
 if k=='Enable' then return function(self) self.enabled=true end end
 if k=='Disable' then return function(self) self.enabled=false end end
 if k=='Show' then return function(self) self.shown=true end end
 if k=='Hide' then return function(self) self.shown=false end end
 if k=='SetText' then return function(self,v) self.text=v end end
 return noop
end}
function CreateFrame(kind,name,parent,template) local f=setmetatable({name=name,scripts={},parent=parent},mt); frames[#frames+1]=f; if name then _G[name]=f end; return f end
UIParent={}; UISpecialFrames={}; GameTooltip=setmetatable({scripts={}},mt)
function UIDropDownMenu_SetWidth() end
function UIDropDownMenu_SetText(f,v) f.text=v end
function UIDropDownMenu_SetSelectedValue() end
function UIDropDownMenu_CreateInfo() return {} end
local menu={}
function UIDropDownMenu_AddButton(info) menu[#menu+1]=info end
function UIDropDownMenu_Initialize(_,f) dropdownInit=f end
local inventory={}; local containers={[0]={[1]='item:1'},[-1]={[1]='item:2'}}; local cursor
function GetInventoryItemLink(_,s) return inventory[s] end
function GetContainerItemLink(b,s) return containers[b] and containers[b][s] end
function InCombatLockdown() return false end
function CursorHasItem() return cursor~=nil end
function GetCursorInfo() if cursor then return "item" end end
function PickupInventoryItem(s) cursor,inventory[s]=inventory[s],cursor end
function PickupContainerItem(b,s) cursor,containers[b][s]=containers[b][s],cursor end
function GetItemIcon() return 'icon' end
function GetItemInfo() return 'Mock Helm' end
function FauxScrollFrame_GetOffset() return 0 end
function FauxScrollFrame_Update() end
function FauxScrollFrame_OnVerticalScroll() end
function IsShiftKeyDown() return false end
WeightsWatcher={IdealEnchantStatText=function() return '+50 AP' end,bestSetResults={
 {displayName='One',delta=5,bagCount=2,bankCount=0,bankOpen=false,skipped=0,caps={},totals={},items={{slot='Head',targetSlot=1,link='item:1',where='bag 0',bag=0,bagSlot=1,idealEnchant='Torment',idealEnchantStats={['attack power']=50}}}},
 {displayName='Two',delta=-2,bagCount=1,bankCount=3,bankOpen=false,bankCached=true,skipped=1,caps={hit=263},totals={hit=240},items={{slot='Chest',targetSlot=5,link='item:2',where='bank',bag=-1,bagSlot=1}}},
}}
function WeightsWatcher.BestSet() end
function WeightsWatcher.IsBankAccessible() return false end
function WeightsWatcher.GetStoredItemLink(b,s) return GetContainerItemLink(b,s) end
assert(loadfile('ui_theme.lua'))()
assert(loadfile('results.lua'))()
WeightsWatcher.ShowBestSetResults()
assert(WWBestSetResults.shown and WWBestSetDropdown.text=='One')
local firstRow; for _,f in ipairs(frames) do if f.link=='item:1' then firstRow=f end end
assert(firstRow.equip.enabled); assert(firstRow.itemText.text=='Mock Helm',firstRow.itemText.text); assert(firstRow.enchantText.text:find('+50 AP',1,true)); firstRow.equip.scripts.OnClick(); assert(inventory[1]=='item:1' and not cursor); assert(not firstRow.equip.shown)
dropdownInit(WWBestSetDropdown,1); assert(#menu==2); menu[2].func()
assert(WWBestSetDropdown.text=='Two')
local found=false
for _,f in ipairs(frames) do if f.link=='item:2' then found=true; assert(not f.equip.enabled); WWBestSetResults.scripts.OnEvent(WWBestSetResults,'BANKFRAME_OPENED'); assert(f.equip.enabled); WWBestSetResults.scripts.OnEvent(WWBestSetResults,'BANKFRAME_CLOSED'); assert(not f.equip.enabled); WWBestSetResults.scripts.OnEvent(WWBestSetResults,'BANKFRAME_OPENED'); inventory[5]='item:old'; f.equip.scripts.OnClick(); assert(inventory[5]=='item:2' and containers[-1][1]=='item:old' and not cursor); f.scripts.OnEnter(f); f.scripts.OnLeave(f); f.scripts.OnClick(f) end end
assert(found,'selected item must appear on a row')
WeightsWatcher.ShowBestSetResults(); assert(WWBestSetDropdown.text=='Two')
WeightsWatcher.bestSetResults={}; WeightsWatcher.ShowBestSetResults(); assert(WWBestSetDropdown.text=='No calculated sets')
local calls=0
WeightsWatcher.searchStatus='Searching'
WeightsWatcher.ScheduleBestSetSearch(function() calls=calls+1; return calls==2 end)
local runner
for _,f in ipairs(frames) do if f.scripts.OnUpdate then runner=f end end
assert(runner); runner.scripts.OnUpdate(); assert(calls==1); runner.scripts.OnUpdate(); assert(calls==2 and not runner.scripts.OnUpdate)
