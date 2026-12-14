-- Focused catalogue/profession/proc estimates. Uses mocks, not a WoW client.
local professions={}
function GetNumSkillLines() return #professions end
function GetSkillLineInfo(i) return professions[i] end
WeightsWatcher={
 getWeight=function(stat,value,scale) return (scale[stat] or 0)*value end,
}
ww_vars={options={tooltip={normalizeWeights=false}}}
assert(loadfile('ideal_enhancements.lua'))()
local ap={['attack power']=1}
local enchant,score=WeightsWatcher.BestIdealEnchant(9,'INVTYPE_WRIST',ap,nil,80,4)
assert(enchant.name=='Greater Assault' and score==50,enchant.name..':'..score)
enchant,score=WeightsWatcher.BestIdealEnchant(9,'INVTYPE_WRIST',{['attack power']=-1},nil,80,4)
assert(enchant.name=='No stat enchant' and score==0)
professions={'Leatherworking'}
enchant,score=WeightsWatcher.BestIdealEnchant(9,'INVTYPE_WRIST',ap,nil,80,4)
assert(enchant.name=='Fur Lining – Attack Power' and score==114,enchant.name..':'..score)
professions={}
local sp={['spell power']=1}
enchant,score=WeightsWatcher.BestIdealEnchant(15,'INVTYPE_CLOAK',sp,nil,80,4)
assert(enchant.name~='Lightweave Embroidery (estimated average)')
professions={'Tailoring'}
enchant,score=WeightsWatcher.BestIdealEnchant(15,'INVTYPE_CLOAK',sp,nil,80,4)
assert(enchant.name=='Lightweave Embroidery (estimated average)' and score==73.75,enchant.name..':'..score)
assert(enchant.proc:match('25%% uptime'))
local haste={['haste rating']=1}
professions={'Engineering'}
enchant,score=WeightsWatcher.BestIdealEnchant(10,'INVTYPE_HAND',haste,nil,80,4)
assert(enchant.name=='Hyperspeed Accelerators (estimated average)' and score==68,enchant.name..':'..score)
enchant,score=WeightsWatcher.BestIdealEnchant(9,'INVTYPE_WRIST',ap,nil,59,4)
assert(enchant.name=='No stat enchant' and score==0,'Northrend enchant must be filtered below item level 60')
enchant,score=WeightsWatcher.BestIdealEnchant(9,'INVTYPE_WRIST',ap,nil,80,7)
assert(enchant.name=='No stat enchant' and score==0,'Northrend enchant must not be recommended on heirlooms')
local agi={agility=1}
enchant,score=WeightsWatcher.BestIdealEnchant(16,'INVTYPE_WEAPON',agi,nil,40,7)
assert(enchant.name=='Mongoose (estimated average)' and score==30,'legacy level-35 proc should remain eligible on heirloom')
enchant,score=WeightsWatcher.BestIdealEnchant(16,'INVTYPE_WEAPON',agi,nil,34,4)
assert(enchant.name=='No stat enchant' and score==0,'legacy enchants must respect their own item-level floor')
assert(WeightsWatcher.IdealEnchantStatText({['attack power']=50,['critical strike rating']=20})=='+20 crit rating, +50 AP')
local options=WeightsWatcher.IdealEnchantOptions()
assert(options.weapon[6].proc and options.weapon[7].proc and options.weapon[8].proc and options.weapon[9].proc)

