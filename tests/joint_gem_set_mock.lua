-- Proves gem variants are selected jointly with equipment/enchant choices around rating targets.
local items={
 ['91']={loc='INVTYPE_HEAD',ilvl=80,name='Socketed Helm',stats={},sockets={'red'}},
 ['92']={loc='INVTYPE_FEET',ilvl=80,name='Boots',stats={},sockets={}},
}
local links={['91']='item:91:0:0:0:0:0:0:0:80',['92']='item:92:0:0:0:0:0:0:0:80'}
function strsplit(sep,s) local a={}; for part in (s..sep):gmatch('(.-)'..sep) do a[#a+1]=part end; return unpack(a) end
function strjoin(sep,...) return table.concat({...},sep) end
function GetItemInfo(link)
 local id=link:match('item:(%d+)'); local item=items[id]; if not item then return nil end
 return item.name,link,4,item.ilvl,60,'Armor','Plate',1,item.loc
end
function GetInventoryItemLink() return nil end
function GetContainerNumSlots(bag) return bag==0 and 2 or 0 end
function GetContainerItemLink(bag,slot) return bag==0 and links[tostring(90+slot)] end
function GetContainerItemID() return nil end
function UnitClass() return 'Warrior','WARRIOR' end
function UnitLevel() return 80 end
function GetNumSkillLines() return 0 end
function getglobal() return {GetText=function() return nil end} end
BankFrame={IsShown=function() return false end}
WeightsWatcherHiddenTooltip={ClearLines=function() end,SetHyperlink=function() end,NumLines=function() return 1 end}
ww_vars={
 weightsList={WARRIOR={Joint={['hit rating']=1,['attack power']=1,['critical strike rating']=0}}},
 options={tooltip={normalizeWeights=false},gems={qualityLimit=1,breakSocketColors=true,neverBreakSocketColors=false,sources={Mock=true},types={Normal=true}}},
}
ww_charVars={activeWeights={'WARRIOR',WARRIOR={'Joint'}}}
ww_setOptions={profiles={WARRIOR={Joint={caps={hit=20},priority=2}}}}
ww_englishStats=setmetatable({},{__index=function(_,key) return key end})
ww_englishSocketColors={red='red',yellow='yellow',blue='blue',meta='meta'}
ww_bareItemCache=setmetatable({},{__index=function(_,bareLink)
 local id=bareLink:match('item:(%d+)'); local i=items[id]
 return {normalStats=i.stats,socketBonusStat={},sockets=i.sockets}
end})
ww_weightIdealCache=setmetatable({},{__index=function() error('dynamic gem optimizer must not use the local best-gem cache') end})
ww_gems={Mock={Normal={[1]={
 [1001]={'red','Power Ruby',{['attack power']=30}},
 [1002]={'blue','Hit Ruby',{['hit rating']=20}},
}}}}
WeightsWatcher={
 playerClass='WARRIOR',
 getWeight=function(stat,value,scale) return (scale[stat] or 0)*value end,
 matchesSocket=function(color,socketColor) return color==socketColor or color=='prismatic' end,
 calculateWeight=function(bare,item,scale)
  local score=0
  for stat,value in pairs(bare.normalStats or {}) do score=score+(scale[ww_englishStats[stat] or stat] or 0)*value end
  if item.socketBonusActive and bare.socketBonusStat then for stat,value in pairs(bare.socketBonusStat) do score=score+(scale[stat] or 0)*value end end
  for _,group in pairs(item.gemStats or {}) do
   local best=0
   for _,gem in pairs(group) do local value=0; for stat,amount in pairs(gem[3] or {}) do value=value+(scale[ww_englishStats[stat] or stat] or 0)*amount end; best=math.max(best,value) end
   score=score+best
  end
  return score
 end,
}
assert(loadfile('ideal_enhancements.lua'))()
assert(loadfile('setaware.lua'))()
WeightsWatcher.BestSet()
local result=WeightsWatcher.bestSetResults[1]
assert(result and result.totals.hit==20,'set optimizer should fill hit cap using a gem')
local chosen={}; for _,row in ipairs(result.items) do if row.link then chosen[row.targetSlot]=row end end
assert(chosen[1] and chosen[1].idealGems[1]=='Hit Ruby','helm should select the hit gem over higher raw AP gem')
assert(chosen[8] and chosen[8].idealEnchant=='Greater Assault','boots should take AP after gem fills hit cap')
