"""Optimizer replay against the uploaded SavedVariables snapshot.

This checks the search path with the diagnostic's captured item scores/stats.
The snapshot doesn't contain unenchanted bases or gem/socket metadata, so it
cannot validate the new ideal-gem/ideal-enchant calculations.
"""
from lupa.lua51 import LuaRuntime

lua = LuaRuntime(unpack_returned_tuples=True)
lua.execute(r'''
dofile('/home/user/uploads/WeightsWatcher.lua.txt')
local diag=ww_setOptions.diagnostic
assert(diag and diag.formatVersion==1)
replayRecordsByTemplate={}; local observedById, inv, containers, infoById={},{},{},{}
for _,template in ipairs(diag.templates) do
 local records={}
 for _,item in pairs(template.items) do local gameId=item.link and item.link:match('item:(%d+)'); if gameId then records[gameId]=item end end
 replayRecordsByTemplate[template.name]=records
 for _,record in ipairs(template.observed) do
  local id=record.link and record.link:match('item:(%d+)')
  if id then
   observedById[id]=record
   infoById[id]=record
   if record.where=='equipped' and record.sourceSlot then inv[record.sourceSlot]=record.link end
   if record.bag~=nil and record.bagSlot then
    containers[record.bag]=containers[record.bag] or {}
    containers[record.bag][record.bagSlot]=record.link
   end
  end
 end
end
-- Rebuild the equipped map from each template, used below per active scale.
function strsplit(sep,s) local a={}; for part in (s..sep):gmatch('(.-)'..sep) do a[#a+1]=part end; return unpack(a) end
function strjoin(sep,...) return table.concat({...},sep) end
function GetInventoryItemLink(_,slot) return inv[slot] end
function GetContainerNumSlots(bag)
 local max=0; for slot in pairs(containers[bag] or {}) do if slot>max then max=slot end end
 return max
end
function GetContainerItemLink(bag,slot) return containers[bag] and containers[bag][slot] end
function GetContainerItemID() return nil end
function GetItemInfo(link)
 local id=link and link:match('item:(%d+)'); local rec=id and infoById[id]
 if not rec then return nil end
 return link:match('%[(.-)%]') or ('item '..id),link,4,rec.itemLevel or 60,rec.minLevel or 1,
        rec.itemType or 'Armor',rec.subtype or 'Plate',1,rec.equipLoc or rec.loc
end
function UnitClass() return 'Warrior','WARRIOR' end
function UnitLevel() return 60 end
function IsSpellKnown(id) return id==674 end
function GetNumSkillLines() return 0 end
function getglobal(name)
 local text=(name:match('TextLeft(%d+)')=='2' and 'Unique' or nil)
 return {GetText=function() return text end}
end
WeightsWatcherHiddenTooltip={ClearLines=function() end,SetHyperlink=function() end,NumLines=function() return 2 end}
BankFrame={IsShown=function() return true end}
BANK_CONTAINER=-1
ww_englishStats=setmetatable({},{__index=function(_,key) return key end})
WeightsWatcher={playerClass='WARRIOR',getWeight=function(stat,value,scale) return (scale[stat] or 0)*value end}
replayRecords=nil
local function findRecord(link)
 local id=link and link:match('item:(%d+)'); return id and replayRecords[id]
end
ww_bareItemCache=setmetatable({},{__index=function(_,link)
 local rec=findRecord(link); return {normalStats=rec and rec.stats or {},socketBonusStat={}}
end})
ww_weightIdealCache=setmetatable({},{__index=function(_,class)
 return setmetatable({},{__index=function(_,name)
  return setmetatable({},{__index=function(_,bareLink)
   local rec=findRecord(bareLink)
   return {score=rec and rec.score or 0,gemStats={},socketBonusActive=false,bestGems={overall={}}}
  end})
 end})
end})
-- Preserve captured total scores (including whatever was installed at capture).
-- They are regression inputs only, not treated as a fresh ideal-enhancement build.
dofile('/home/user/WeightsWatcher/ideal_enhancements.lua')
WeightsWatcher.getGemStats=function() return {} end
WeightsWatcher.BestIdealEnchant=function() return {name='Captured snapshot (not re-enchanted)',stats={}},0 end
WeightsWatcher.IdealEnchantChoices=function() return {{name='Captured snapshot (not re-enchanted)',stats={},score=0}} end
''')

# Use each saved template independently and compare its old equipped score.
count = lua.eval('#ww_setOptions.diagnostic.templates')
for i in range(1, count + 1):
    template = lua.eval(f'ww_setOptions.diagnostic.templates[{i}]')
    name = template['name']
    lua.execute(f"""
    local t=ww_setOptions.diagnostic.templates[{i}]
    replayRecords=replayRecordsByTemplate[t.name]
    ww_vars=ww_vars or {{options={{tooltip={{}}}}}}
    local equippedLinks={{}}
    for slot,id in pairs(t.equipped) do local item=t.items[id]; if item then equippedLinks[slot]=item.link end end
    GetInventoryItemLink=function(_,slot) return equippedLinks[slot] end
    ww_vars.weightsList={{WARRIOR={{['{name}']=t.weights}}}}
    ww_vars.options.tooltip.normalizeWeights=t.normalized and true or false
    ww_charVars.activeWeights={{'WARRIOR',WARRIOR={{'{name}'}}}}
    ww_setOptions.profiles=ww_setOptions.profiles or {{}}
    ww_setOptions.profiles.WARRIOR=ww_setOptions.profiles.WARRIOR or {{}}
    ww_setOptions.profiles.WARRIOR['{name}']={{caps=t.caps,priority=t.priority}}
    """)
    lua.execute("dofile('/home/user/WeightsWatcher/setaware.lua'); WeightsWatcher.BestSet()")
    result=lua.eval('WeightsWatcher.bestSetResults[1]')
    assert result is not None, f"{name}: no search result; {lua.eval('WeightsWatcher.searchStatus')}"
    expected={'Arms60PvE':7.208791208791197,'Arms60PvP':2.5954198473282304}[name]
    assert abs(result['delta']-expected)<1e-8, f"{name}: {result['delta']} != diagnostic replay reference {expected}"
    assert result['bagCount']==31 and result['bankCount']==62 and result['skipped']==0
    print(f"{name}: captured-score optimizer replay passed; delta={result['delta']:.12f}, nodes={result['nodes']}, scanned bag/bank={result['bagCount']}/{result['bankCount']}")
