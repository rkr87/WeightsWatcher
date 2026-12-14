local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

-- Idealized WotLK stat enchants used by the set advisor.
-- Proc values are expected-average stats, not peak proc values; assumptions are
-- kept explicit so the recommendation can display them and be audited.
local options = {
 head = {
  {name='Arcanum of Torment', stats={['attack power']=50,['critical strike rating']=20}},
  {name='Arcanum of the Stalwart Protector', stats={stamina=37,['defense rating']=20}},
  {name='Arcanum of the Savage Gladiator', stats={stamina=30,['resilience rating']=25}},
  {name='Arcanum of Triumph', stats={['attack power']=50,['resilience rating']=20}},
  {name='Arcanum of Dominance', stats={['spell power']=29,['resilience rating']=20}},
  {name='Arcanum of Burning Mysteries', stats={['spell power']=30,['critical strike rating']=20}},
  {name='Arcanum of the Eclipsed Moon', stats={['spell power']=30,['critical strike rating']=20}},
  {name='Arcanum of the Fleeing Shadow', stats={['shadow resistance']=25,stamina=30}},
 },
 shoulder = {
  {name='Greater Inscription of the Axe', stats={['attack power']=40,['critical strike rating']=15}},
  {name='Master’s Inscription of the Axe', stats={['attack power']=120}, profession='Inscription'},
  {name='Greater Inscription of the Storm', stats={['spell power']=24,['critical strike rating']=15}},
  {name='Master’s Inscription of the Storm', stats={['spell power']=70}, profession='Inscription'},
  {name='Greater Inscription of the Crag', stats={['spell power']=24,['mp5']=8}},
  {name='Greater Inscription of the Pinnacle', stats={['dodge rating']=20,['defense rating']=15}},
  {name='Greater Inscription of the Gladiator', stats={stamina=30,['resilience rating']=15}},
  {name='Inscription of Triumph', stats={['attack power']=40,['resilience rating']=15}},
  {name='Inscription of Dominance', stats={['spell power']=23,['resilience rating']=15}},
 },
 cloak = {
  {name='Major Agility', stats={agility=22}}, {name='Greater Speed', stats={['haste rating']=23}},
  {name='Speed', stats={['haste rating']=15}}, {name='Spell Piercing', stats={['spell penetration']=35}},
  {name='Mighty Armor', stats={armor=225}}, {name='Wisdom', stats={spirit=10}},
  {name='Springy Arachnoweave', stats={['spell power']=27}, profession='Tailoring'},
  {name='Flexweave Underlay', stats={agility=23}, profession='Engineering'},
  {name='Swordguard Embroidery (estimated average)', stats={['attack power']=100}, profession='Tailoring',proc='400 AP for 15s; estimated 25% uptime'},
  {name='Lightweave Embroidery (estimated average)', stats={['spell power']=73.75}, profession='Tailoring',proc='295 spell power for 15s; estimated 25% uptime'},
 },
 chest = {
  {name='Powerful Stats', stats={['all stats']=10}}, {name='Greater Defense', stats={['defense rating']=22}},
  {name='Exceptional Resilience', stats={['resilience rating']=20}}, {name='Super Health', stats={}},
  {name='Super Stats', stats={['all stats']=8}},
 },
 wrist = {
  {name='Greater Assault', stats={['attack power']=50}}, {name='Striking', stats={['attack power']=38}},
  {name='Superior Spellpower', stats={['spell power']=30}}, {name='Major Agility', stats={agility=15}},
  {name='Stats', stats={['all stats']=6}}, {name='Haste', stats={['haste rating']=15}},
  {name='Major Stamina', stats={stamina=40}}, {name='Expertise', stats={['expertise rating']=15}},
  {name='Fur Lining – Attack Power', stats={['attack power']=114}, profession='Leatherworking'},
  {name='Fur Lining – Spell Power', stats={['spell power']=67}, profession='Leatherworking'},
  {name='Fur Lining – Stamina', stats={stamina=90}, profession='Leatherworking'},
 },
 hands = {
  {name='Crusher', stats={['attack power']=44}}, {name='Exceptional Spellpower', stats={['spell power']=28}},
  {name='Major Agility', stats={agility=20}}, {name='Precision', stats={['hit rating']=20}},
  {name='Major Strength', stats={strength=15}}, {name='Haste', stats={['haste rating']=15}},
  {name='Expertise', stats={['expertise rating']=15}},
  {name='Hyperspeed Accelerators (estimated average)', stats={['haste rating']=68}, profession='Engineering',proc='340 haste for 12s each 60s'},
  {name='Reticulated Armor Webbing', stats={armor=885}, profession='Engineering'},
 },
 legs = {
  {name='Icescale Leg Armor', stats={['attack power']=75,['critical strike rating']=22}},
  {name='Nerubian Leg Reinforcements', stats={['attack power']=75,['critical strike rating']=22}},
  {name='Jormungar Leg Reinforcements', stats={stamina=55,agility=22}},
  {name='Sapphire Spellthread', stats={['spell power']=50,stamina=30}},
  {name='Brilliant Spellthread', stats={['spell power']=50,spirit=20}},
 },
 feet = {
  {name='Icewalker', stats={['critical strike rating']=12,['hit rating']=12}},
  {name='Tuskarr’s Vitality', stats={stamina=15}}, {name='Greater Assault', stats={['attack power']=32}},
  {name='Superior Agility', stats={agility=16}}, {name='Greater Fortitude', stats={stamina=22}},
  {name='Nitro Boosts', stats={['critical strike rating']=24}, profession='Engineering'},
 },
 ring = {
  {name='Assault', stats={['attack power']=40}, profession='Enchanting'},
  {name='Greater Spellpower', stats={['spell power']=23}, profession='Enchanting'},
  {name='Stamina', stats={stamina=30}, profession='Enchanting'},
 },
 weapon = {
  {name='Massacre (two-handed)', stats={['attack power']=110}, twoHanded=true},
  {name='Superior Potency', stats={['attack power']=65}}, {name='Greater Potency', stats={['attack power']=50}},
  {name='Exceptional Agility', stats={agility=26}}, {name='Accuracy', stats={['critical strike rating']=25,['hit rating']=25}},
  {name='Berserking (estimated average)', stats={['attack power']=100}, proc='400 AP for 15s; estimated 25% uptime'},
  {name='Mongoose (estimated average)', stats={agility=30}, proc='120 agility for 15s; estimated 25% uptime; haste-percent component omitted',legacy=true,minItemLevel=35},
  {name='Executioner (estimated average)', stats={['armor penetration rating']=30}, proc='120 armor penetration for 15s; estimated 25% uptime'},
  {name='Black Magic (estimated average)', stats={['haste rating']=58}, proc='250 haste for 10s; estimated 23% uptime'},
 },
 shield = {
  {name='Major Stamina', stats={stamina=18}}, {name='Greater Intellect', stats={intellect=25}},
  {name='Defense', stats={['defense rating']=20}},
 },
 ranged = {
  {name='Heartseeker Scope', stats={['critical strike rating']=40}},
  {name='Diamond-cut Refractor Scope', stats={['ranged weapon damage']=15}},
 },
}

-- Older enchants remain valid on low-item-level gear. Every unmarked option
-- below is a Northrend-era enchant and requires item level 60; these are never
-- proposed for heirlooms, even when the client reports their scaled item level.
for _,list in pairs(options) do
 for _,option in ipairs(list) do
  if not option.legacy then option.minItemLevel=60; option.northrend=true end
 end
end
local professionSpellIDs = {
 Enchanting=7411, Engineering=4036, Blacksmithing=2018, Jewelcrafting=25229,
 Tailoring=3908, Leatherworking=2108, Inscription=45357,
}
function WeightsWatcher.HasProfession(profession)
 if not profession then return true end
 local known=false
 if GetProfessions and GetProfessionInfo then
  local a,b,c,d,e=GetProfessions()
  for _,index in pairs({a,b,c,d,e}) do
   if index then local name=GetProfessionInfo(index); if name==profession then known=true end end
  end
 end
 if not known and IsSpellKnown and professionSpellIDs[profession] then
  known=IsSpellKnown(professionSpellIDs[profession]) and true or false
 end
 if not known and GetNumSkillLines and GetSkillLineInfo then
  local localized=GetSpellInfo and professionSpellIDs[profession] and GetSpellInfo(professionSpellIDs[profession])
  for i=1,GetNumSkillLines() do
   local name=GetSkillLineInfo(i)
   if name and (name==profession or (localized and name==localized)) then known=true; break end
  end
 end
 return known
end

local statNames={'agility','armor','attack power','critical strike rating','defense rating','dodge rating','expertise rating','haste rating','hit rating','intellect','mp5','resilience rating','spell power','spirit','stamina','strength'}
local function weightStats(stats,scale)
 local score=0
 for stat,value in pairs(stats) do
  if stat=='all stats' then
   for _,name in ipairs({'strength','agility','stamina','intellect','spirit'}) do score=score+(WeightsWatcher.getWeight(name,value,scale) or 0) end
  else score=score+(WeightsWatcher.getWeight(stat,value,scale) or 0) end
 end
 if ww_vars.options.tooltip.normalizeWeights then
  local n=0; for _,v in pairs(scale) do if type(v)=='number' then n=n+math.abs(v) end end
  if n>0 then score=score/n else score=0 end
 end
 return score
end
local function enchantSlotKey(slot,loc)
 if slot==1 then return 'head' elseif slot==3 then return 'shoulder' elseif slot==5 then return 'chest'
 elseif slot==8 then return 'feet' elseif slot==9 then return 'wrist'
 elseif slot==10 then return 'hands' elseif slot==15 then return 'cloak' elseif slot==11 or slot==12 then return 'ring'
 elseif slot==16 or slot==17 then return loc=='INVTYPE_SHIELD' and 'shield' or 'weapon'
 elseif slot==18 then return 'ranged' elseif slot==7 then return 'legs' end
end
function WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality)
 local choices={{name='No stat enchant',stats={},score=0}}
 local key=enchantSlotKey(slot,loc)
 local heirloom=(itemQuality==7 or itemQuality=='7')
 for _,option in ipairs(options[key] or {}) do
  local levelOK=not option.minItemLevel or (type(itemLevel)=='number' and itemLevel>=option.minItemLevel)
  local expansionOK=not option.northrend or not heirloom
  if levelOK and expansionOK and WeightsWatcher.HasProfession(option.profession) and (not option.twoHanded or loc=='INVTYPE_2HWEAPON') then
   choices[#choices+1]={name=option.name,stats=option.stats or {},proc=option.proc,score=weightStats(option.stats or {},scale),twoHanded=option.twoHanded}
  end
 end
 return choices
end
function WeightsWatcher.BestIdealEnchant(slot,loc,scale,subtype,itemLevel,itemQuality)
 local choices=WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality)
 local best,bestScore=choices[1],0
 for _,option in ipairs(choices) do if option.score>bestScore then best,bestScore=option,option.score end end
 return best,bestScore
end
local displayStatNames={
 ['attack power']='AP',['critical strike rating']='crit rating',['armor penetration rating']='armor penetration rating',
 ['hit rating']='hit rating',['spell hit rating']='spell hit rating',['expertise rating']='expertise rating',
 ['haste rating']='haste rating',['defense rating']='defense rating',['dodge rating']='dodge rating',
 ['resilience rating']='resilience rating',['spell power']='spell power',['all stats']='all stats',
 ['mp5']='mana per 5 sec',agility='agility',armor='armor',intellect='intellect',spirit='spirit',stamina='stamina',strength='strength',
 ['shadow resistance']='shadow resistance',['spell penetration']='spell penetration',['ranged weapon damage']='ranged weapon damage',
}
function WeightsWatcher.IdealEnchantStatText(stats)
 local parts={}
 for stat,value in pairs(stats or {}) do
  if type(value)=='number' and value~=0 then
   local label=displayStatNames[stat] or stat
   parts[#parts+1]=string.format('%+g %s',value,label)
  end
 end
 table.sort(parts)
 return table.concat(parts,', ')
end
function WeightsWatcher.IdealEnchantOptions() return options end
function WeightsWatcher.GetProfessionFlags()
 local result={}; for name in pairs(professionSpellIDs) do result[name]=WeightsWatcher.HasProfession(name) end; return result
end
