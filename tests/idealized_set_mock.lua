-- End-to-end set scoring smoke test: base item + selected gem + best enchant.
local link='item:77:0:0:0:0:0:0:0:80'
function strsplit(sep,s) local a={}; for part in (s..sep):gmatch('(.-)'..sep) do a[#a+1]=part end; return unpack(a) end
function strjoin(sep,...) return table.concat({...},sep) end
function GetItemInfo(value)
 local id=type(value)=='number' and tostring(value) or value:match('item:(%d+)')
 if id~='77' then return nil end
 return 'Idealized Helm',link,4,80,80,'Armor','Plate',1,'INVTYPE_HEAD'
end
function GetInventoryItemLink() return nil end
function GetContainerNumSlots(bag) return bag==0 and 1 or 0 end
function GetContainerItemLink(bag,slot) return bag==0 and slot==1 and link or nil end
function GetContainerItemID() return nil end
function UnitClass() return 'Warrior','WARRIOR' end
function UnitLevel() return 80 end
function GetNumSkillLines() return 0 end
function getglobal() return {GetText=function() return nil end} end
BankFrame={IsShown=function() return false end}
WeightsWatcherHiddenTooltip={ClearLines=function() end,SetHyperlink=function() end,NumLines=function() return 1 end}
ww_vars={weightsList={WARRIOR={Test={strength=1,['attack power']=1,['critical strike rating']=0.5}}},options={tooltip={normalizeWeights=false}}}
ww_charVars={activeWeights={'WARRIOR',WARRIOR={'Test'}}}
ww_setOptions={profiles={}}
ww_englishStats=setmetatable({},{__index=function(_,key) return key end})
local baseStats={strength=10}
ww_bareItemCache=setmetatable({},{__index=function(_,bareLink) return {normalStats=baseStats,socketBonusStat={},sockets={}} end})
ww_weightIdealCache=setmetatable({},{__index=function(_,class) return setmetatable({},{__index=function(_,scaleName) return setmetatable({},{__index=function(_,bareLink)
 return {score=15,gemStats={{{'Red','Bold Ruby',{strength=5}}}},socketBonusActive=false,bestGems={overall={123},overallScore=5}}
end}) end}) end})
WeightsWatcher={playerClass='WARRIOR',getWeight=function(stat,value,scale) return (scale[stat] or 0)*value end}
function WeightsWatcher.getGemStats(ids) return {{{'Red','Bold Ruby',{strength=5}}}} end
assert(loadfile('ideal_enhancements.lua'))()
assert(loadfile('setaware.lua'))()
WeightsWatcher.BestSet()
assert(WeightsWatcher.bestSetResults[1].items[1].link==link)
assert(WeightsWatcher.bestSetResults[1].items[1].idealEnchant=='Arcanum of Torment')
assert(WeightsWatcher.bestSetResults[1].items[1].idealEnchantStats['attack power']==50)
assert(WeightsWatcher.bestSetResults[1].items[1].idealGems[1]=='Bold Ruby')
WeightsWatcher.CaptureSearchDiagnostic()
local found
for _,template in ipairs(ww_setOptions.diagnostic.templates) do
 for _,item in pairs(template.items) do if item.link==link then found=item end end
end
assert(found and found.score==75,found and found.score)
assert(found.stats.strength==15 and found.stats['attack power']==50 and found.stats['critical strike rating']==20)

