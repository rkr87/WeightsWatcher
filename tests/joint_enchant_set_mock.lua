-- Proves the set solver jointly selects item and enchant alternatives around a hit cap.
local items={
 ['81']={loc='INVTYPE_HAND',ilvl=80,name='Hands'},
 ['82']={loc='INVTYPE_FEET',ilvl=80,name='Boots'},
}
local links={['81']='item:81:0:0:0:0:0:0:0:80',['82']='item:82:0:0:0:0:0:0:0:80'}
function strsplit(sep,s) local a={}; for part in (s..sep):gmatch('(.-)'..sep) do a[#a+1]=part end; return unpack(a) end
function strjoin(sep,...) return table.concat({...},sep) end
function GetItemInfo(link)
 local id=link:match('item:(%d+)'); local item=items[id]; if not item then return nil end
 return item.name,link,4,item.ilvl,60,'Armor','Plate',1,item.loc
end
function GetInventoryItemLink() return nil end
function GetContainerNumSlots(bag) return bag==0 and 2 or 0 end
function GetContainerItemLink(bag,slot) return bag==0 and links[tostring(80+slot)] end
function GetContainerItemID() return nil end
function UnitClass() return 'Warrior','WARRIOR' end
function UnitLevel() return 80 end
function GetNumSkillLines() return 0 end
function getglobal() return {GetText=function() return nil end} end
BankFrame={IsShown=function() return false end}
WeightsWatcherHiddenTooltip={ClearLines=function() end,SetHyperlink=function() end,NumLines=function() return 1 end}
ww_vars={weightsList={WARRIOR={Joint={['hit rating']=1,['attack power']=1,['critical strike rating']=0}}},options={tooltip={normalizeWeights=false}}}
ww_charVars={activeWeights={'WARRIOR',WARRIOR={'Joint'}}}
ww_setOptions={profiles={WARRIOR={Joint={caps={hit=20},priority=2}}}}
ww_englishStats=setmetatable({},{__index=function(_,key) return key end})
local itemStats={['81']={},['82']={}}
ww_bareItemCache=setmetatable({},{__index=function(_,bareLink) local id=bareLink:match('item:(%d+)'); return {normalStats=itemStats[id] or {},socketBonusStat={},sockets={}} end})
ww_weightIdealCache=setmetatable({},{__index=function(_,class) return setmetatable({},{__index=function(_,scaleName) return setmetatable({},{__index=function(_,bareLink)
 local id=bareLink:match('item:(%d+)'); return {score=0,gemStats={},socketBonusActive=false,bestGems={overall={}}}
end}) end}) end})
WeightsWatcher={playerClass='WARRIOR',getWeight=function(stat,value,scale) return (scale[stat] or 0)*value end}
function WeightsWatcher.getGemStats() return {} end
assert(loadfile('ideal_enhancements.lua'))()
assert(loadfile('setaware.lua'))()
WeightsWatcher.BestSet()
local result=WeightsWatcher.bestSetResults[1]
assert(result and result.totals.hit==20,'joint result should land exactly on hit cap')
local chosen={}
for _,row in ipairs(result.items) do if row.link then chosen[row.targetSlot]=row end end
assert(chosen[10] and chosen[10].idealEnchant=='Precision','gloves should choose +20 hit rather than +44 AP')
assert(chosen[8] and chosen[8].idealEnchant=='Greater Assault','boots should take AP after hit cap is filled')
assert(math.abs(result.delta-92)<0.001,'expected score delta +92, got '..result.delta)
