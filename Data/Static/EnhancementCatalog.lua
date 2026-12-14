local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

-- WotLK stat enchants; proc values are expected averages, not peaks, so recommendations remain auditable.
EnhancementCatalog = EnhancementCatalog or {}
local options = {
 head = {
  {fallbackName='Arcanum of Torment', itemID=44149, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['attack power']=50,['critical strike rating']=20}},
  {fallbackName='Arcanum of the Stalwart Protector', itemID=44150, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={stamina=37,['defense rating']=20}},
  {fallbackName='Arcanum of the Savage Gladiator', itemID=44701, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={stamina=30,['resilience rating']=25}},
  {fallbackName='Arcanum of Triumph', itemID=44069, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['attack power']=50,['resilience rating']=20}},
  {fallbackName='Arcanum of Dominance', itemID=44070, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=29,['resilience rating']=20}},
  {fallbackName='Arcanum of Burning Mysteries', itemID=44159, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=30,['critical strike rating']=20}},
  {fallbackName='Arcanum of the Eclipsed Moon', itemID=44140, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['arcane resistance']=25,stamina=30}},
  {fallbackName='Arcanum of the Fleeing Shadow', itemID=44139, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['shadow resistance']=25,stamina=30}},
  {fallbackName='Arcanum of Blissful Mending', minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=30,mp5=10}},
  {fallbackName='Arcanum of the Frosty Soul', minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['frost resistance']=25,stamina=30}},
  {fallbackName='Arcanum of the Flame’s Soul', minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['fire resistance']=25,stamina=30}},
  {fallbackName='Arcanum of Toxic Warding', minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['nature resistance']=25,stamina=30}},
 },
 shoulder = {
  {fallbackName='Greater Inscription of the Axe', itemID=44133, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['attack power']=40,['critical strike rating']=15}},
  {fallbackName='Master’s Inscription of the Axe', spellID=61117, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=120,['critical strike rating']=15}, profession='Inscription'},
  {fallbackName='Greater Inscription of the Storm', itemID=44135, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=24,['critical strike rating']=15}},
  {fallbackName='Master’s Inscription of the Storm', spellID=61120, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=70,['critical strike rating']=15}, profession='Inscription'},
  {fallbackName='Greater Inscription of the Crag', itemID=44134, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=24,['mp5']=6}},
  {fallbackName='Greater Inscription of the Pinnacle', itemID=44136, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['dodge rating']=20,['defense rating']=15}},
  {fallbackName='Greater Inscription of the Gladiator', itemID=44957, minItemLevel=60, minCharacterLevel=70, northrend=true, stats={stamina=30,['resilience rating']=15}},
  {fallbackName='Inscription of Triumph', itemID=44067, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['attack power']=40,['resilience rating']=15}},
  {fallbackName='Inscription of Dominance', itemID=44068, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['spell power']=23,['resilience rating']=15}},
 },
 cloak = {
  {fallbackName='Major Agility', itemID=44457, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=22}}, {fallbackName='Greater Speed', itemID=39003, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['haste rating']=23}},
  {fallbackName='Speed', itemID=44456, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['haste rating']=15}}, {fallbackName='Spell Piercing', itemID=38973, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell penetration']=35}},
  {fallbackName='Mighty Armor', itemID=39001, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={armor=225}}, {fallbackName='Wisdom', itemID=39004, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={spirit=10}},
  {fallbackName='Springy Arachnoweave', spellID=63765, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=27}, profession='Tailoring'},
  {fallbackName='Flexweave Underlay', spellID=55002, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=23}, profession='Engineering'},
  {fallbackName='Swordguard Embroidery (estimated average)', spellID=55777, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=100}, profession='Tailoring',proc='400 AP for 15s; estimated 25% uptime'},
  {fallbackName='Lightweave Embroidery (estimated average)', spellID=55642, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=73.75}, profession='Tailoring',proc='295 spell power for 15s; estimated 25% uptime'},
 },
 chest = {
  {fallbackName='Powerful Stats', itemID=44465, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['all stats']=10}, enchantID=3832}, {fallbackName='Greater Defense', itemID=39002, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['defense rating']=22}},
  {fallbackName='Exceptional Resilience', itemID=44936, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['resilience rating']=20}}, {fallbackName='Super Health', itemID=39005, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={}},
  {fallbackName='Super Stats', itemID=38989, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['all stats']=8}},
 },
 wrist = {
  {fallbackName='Greater Assault', itemID=44815, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=50}}, {fallbackName='Striking', itemID=38971, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=38}},
  {fallbackName='Superior Spellpower', itemID=44470, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=30}}, {fallbackName='Major Agility', minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=15}},
  {fallbackName='Stats', itemID=38987, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['all stats']=6}}, {fallbackName='Haste', minItemLevel=35, minCharacterLevel=1, northrend=false, legacy=true, stats={['haste rating']=15}},
  {fallbackName='Major Stamina', itemID=44947, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=40}}, {fallbackName='Expertise', itemID=38984, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['expertise rating']=15}},
  {fallbackName='Fur Lining – Attack Power', spellID=57683, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=114}, profession='Leatherworking'},
  {fallbackName='Fur Lining – Spell Power', spellID=57691, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=67}, profession='Leatherworking'},
  {fallbackName='Fur Lining – Stamina', spellID=57690, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=90}, profession='Leatherworking'},
 },
 hands = {
  {fallbackName='Crusher', itemID=44458, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=44}}, {fallbackName='Exceptional Spellpower', itemID=38979, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=28}},
  {fallbackName='Major Agility', itemID=38967, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=20}}, {fallbackName='Precision', itemID=38953, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['hit rating']=20}},
  {fallbackName='Major Strength', itemID=38933, minItemLevel=35, minCharacterLevel=1, northrend=false, legacy=true, stats={strength=15}}, {fallbackName='Haste', minItemLevel=35, minCharacterLevel=1, northrend=false, legacy=true, stats={['haste rating']=15}},
  {fallbackName='Expertise', itemID=38951, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['expertise rating']=15}},
  {fallbackName='Hyperspeed Accelerators (estimated average)', spellID=54758, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['haste rating']=68}, profession='Engineering',proc='340 haste for 12s each 60s'},
  {fallbackName='Reticulated Armor Webbing', spellID=55630, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={armor=885}, profession='Engineering'},
 },
 legs = {
  {fallbackName='Icescale Leg Armor', itemID=38374, minItemLevel=60, minCharacterLevel=80, northrend=true, stats={['attack power']=75,['critical strike rating']=22}},
  {fallbackName='Nerubian Leg Reinforcements', spellID=60584, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=75,['critical strike rating']=22}, profession='Leatherworking'},
  {fallbackName='Jormungar Leg Reinforcements', spellID=60583, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=55,agility=22}, profession='Leatherworking'},
  {fallbackName='Sapphire Spellthread', itemID=41604, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=50,stamina=30}},
  {fallbackName='Brilliant Spellthread', itemID=41602, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=50,spirit=20}},
 },
 feet = {
  {fallbackName='Icewalker', itemID=38986, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['critical strike rating']=12,['hit rating']=12}},
  {fallbackName='Tuskarr’s Vitality', itemID=39006, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=15}}, {fallbackName='Greater Assault', itemID=44469, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=32}},
  {fallbackName='Superior Agility', itemID=38989, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=16}}, {fallbackName='Greater Fortitude', itemID=39000, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=22}},
  {fallbackName='Nitro Boosts', spellID=55016, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['critical strike rating']=24}, profession='Engineering'},
 },
 ring = {
  {fallbackName='Assault', spellID=44645, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=40}, profession='Enchanting'},
  {fallbackName='Greater Spellpower', spellID=44636, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['spell power']=23}, profession='Enchanting'},
  {fallbackName='Stamina', spellID=59636, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=30}, profession='Enchanting'},
 },
 weapon = {
  {fallbackName='Massacre (two-handed)', itemID=44463, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=110}, twoHanded=true},
  {fallbackName='Superior Potency', itemID=44466, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=65}}, {fallbackName='Greater Potency', itemID=44453, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=50}},
  {fallbackName='Exceptional Agility', itemID=38995, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={agility=26}}, {fallbackName='Accuracy', itemID=44497, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['critical strike rating']=25,['hit rating']=25}},
  {fallbackName='Berserking (estimated average)', itemID=44493, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['attack power']=100}, proc='400 AP for 15s; estimated 25% uptime'},
  {fallbackName='Mongoose (estimated average)', itemID=38925, minItemLevel=35, minCharacterLevel=1, northrend=false, stats={agility=30}, proc='120 agility for 15s; estimated 25% uptime; haste-percent component omitted',legacy=true},
  {fallbackName='Executioner (estimated average)', itemID=38948, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['armor penetration rating']=30}, proc='120 armor penetration for 15s; estimated 25% uptime'},
  {fallbackName='Black Magic (estimated average)', itemID=43987, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['haste rating']=58}, proc='250 haste for 10s; estimated 23% uptime'},
 },
 shield = {
  {fallbackName='Major Stamina', itemID=38945, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={stamina=18}}, {fallbackName='Greater Intellect', itemID=44455, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={intellect=25}},
  {fallbackName='Defense', itemID=38954, minItemLevel=60, minCharacterLevel=1, northrend=true, stats={['defense rating']=20}},
 },
 ranged = {
  {fallbackName='Heartseeker Scope', itemID=41167, minItemLevel=60, minCharacterLevel=70, northrend=true, stats={['critical strike rating']=40}},
  {fallbackName='Diamond-cut Refractor Scope', itemID=44739, minItemLevel=60, minCharacterLevel=27, northrend=true, stats={['ranged weapon damage']=15}},
 },
 bonus = {
  {fallbackName='Eternal Belt Buckle', itemID=41611, minItemLevel=1, maxItemLevel=299, minCharacterLevel=70, northrend=false, stats={}, bonusGemSlots=1},
 },
}


-- Curated progression choices from each client era. Values are the enchant's
-- static stat grants; reputation and level gates mirror the item's use rules.
local function add(slot, option)
 local eraFloor=option.expansion=='Classic' and 35 or 60
 option.minItemLevel=option.minItemLevel or eraFloor
 option.minCharacterLevel=option.minCharacterLevel or eraFloor
 option.northrend=option.northrend or option.expansion=='Wrath of the Lich King'
 options[slot][#options[slot]+1]=option
end
-- Classic: Libram arcanums and the strongest 60-era shoulder options.
for _,stat in ipairs({'agility','strength','stamina','intellect','spirit'}) do
 local label=stat:gsub('^%l',string.upper)
 add('head',{fallbackName='Lesser Arcanum of Voracity (+8 '..label..')',itemID=11647,expansion='Classic',minItemLevel=50,minCharacterLevel=50,stats={[stat]=8}})
 add('legs',{fallbackName='Lesser Arcanum of Voracity (+8 '..label..')',itemID=11647,expansion='Classic',minItemLevel=50,minCharacterLevel=50,stats={[stat]=8}})
end
add('shoulder',{fallbackName='Might of the Scourge',itemID=23548,expansion='Classic',minItemLevel=60,minCharacterLevel=60,stats={['attack power']=26,['critical strike rating']=14}})
add('shoulder',{fallbackName='Power of the Scourge',itemID=23545,expansion='Classic',minItemLevel=60,minCharacterLevel=60,stats={['spell power']=15,['critical strike rating']=14}})
add('shoulder',{fallbackName='Fortitude of the Scourge',itemID=23547,expansion='Classic',minItemLevel=60,minCharacterLevel=60,stats={stamina=16,armor=100}})
add('shoulder',{fallbackName='Resilience of the Scourge',itemID=23546,expansion='Classic',minItemLevel=60,minCharacterLevel=60,stats={['mp5']=5}})
add('shoulder',{fallbackName='Zandalar Signet of Might',spellID=24422,expansion='Classic',minItemLevel=55,minCharacterLevel=55,requiredRep={faction='Zandalar Tribe',standing='Exalted'},stats={['attack power']=30}})
add('shoulder',{fallbackName='Zandalar Signet of Mojo',spellID=24421,expansion='Classic',minItemLevel=55,minCharacterLevel=55,requiredRep={faction='Zandalar Tribe',standing='Exalted'},stats={['spell power']=18}})
-- Burning Crusade: representative best-in-slot head, shoulder and slot enchants.
add('head',{fallbackName='Glyph of Ferocity',itemID=29192,expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='Cenarion Expedition',standing='Revered'},stats={['attack power']=34,['hit rating']=16}})
add('head',{fallbackName='Glyph of Power',itemID=29191,expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction="The Sha'tar",standing='Revered'},stats={['spell power']=22,['hit rating']=14}})
add('head',{fallbackName='Glyph of the Defender',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='Keepers of Time',standing='Revered'},stats={['defense rating']=16,['dodge rating']=17}})
add('head',{fallbackName='Glyph of the Gladiator',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='Shattered Sun Offensive',standing='Revered'},stats={stamina=18,['resilience rating']=20}})
add('shoulder',{fallbackName='Greater Inscription of Vengeance',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Aldor',standing='Exalted'},stats={['attack power']=30,['critical strike rating']=10}})
add('shoulder',{fallbackName='Greater Inscription of the Blade',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Scryers',standing='Exalted'},stats={['attack power']=20,['critical strike rating']=15}})
add('shoulder',{fallbackName='Greater Inscription of Discipline',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Aldor',standing='Exalted'},stats={['spell power']=18,['critical strike rating']=10}})
add('shoulder',{fallbackName='Greater Inscription of the Orb',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Scryers',standing='Exalted'},stats={['spell power']=12,['critical strike rating']=15}})
add('shoulder',{fallbackName='Greater Inscription of Warding',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Aldor',standing='Exalted'},stats={['dodge rating']=15,['defense rating']=10}})
add('shoulder',{fallbackName='Greater Inscription of the Knight',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Scryers',standing='Exalted'},stats={['defense rating']=15,['dodge rating']=10}})
add('shoulder',{fallbackName='Greater Inscription of Faith',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Aldor',standing='Exalted'},stats={['spell power']=33,mp5=4}})
add('shoulder',{fallbackName='Greater Inscription of the Oracle',expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,requiredRep={faction='The Scryers',standing='Exalted'},stats={['spell power']=22,mp5=6}})
add('cloak',{fallbackName='Enchant Cloak - Agility (+3)',expansion='Classic',stats={agility=3}})
add('cloak',{fallbackName='Greater Agility',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={agility=12}})
add('chest',{fallbackName='Enchant Chest - Greater Stats',expansion='Classic',stats={['all stats']=4}})
add('wrist',{fallbackName='Enchant Bracer - Superior Stamina',expansion='Classic',stats={stamina=9}})
add('wrist',{fallbackName='Enchant Bracer - Greater Strength',expansion='Classic',stats={strength=9}})
add('hands',{fallbackName='Enchant Gloves - Greater Agility',expansion='Classic',stats={agility=7}})
add('hands',{fallbackName='Enchant Gloves - Greater Strength',expansion='Classic',stats={strength=7}})
add('feet',{fallbackName='Enchant Boots - Greater Agility',expansion='Classic',stats={agility=7}})
add('feet',{fallbackName='Enchant Boots - Greater Stamina',expansion='Classic',stats={stamina=7}})
add('weapon',{fallbackName='Crusader (estimated average)',expansion='Classic',minItemLevel=50,minCharacterLevel=50,stats={strength=20},proc='100 Strength for 15s; estimated 20% uptime'})
add('shield',{fallbackName='Enchant Shield - Greater Stamina',expansion='Classic',stats={stamina=7}})
add('chest',{fallbackName='Exceptional Stats',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['all stats']=6}})
add('chest',{fallbackName='Exceptional Resilience',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['resilience rating']=15}})
add('wrist',{fallbackName='Assault',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['attack power']=24}})
add('wrist',{fallbackName='Spellpower',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['spell power']=15}})
add('hands',{fallbackName='Major Strength',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={strength=15}})
add('hands',{fallbackName='Superior Agility',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={agility=15}})
add('legs',{fallbackName='Nethercobra Leg Armor',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['attack power']=50,['critical strike rating']=12}})
add('feet',{fallbackName="Cat's Swiftness",expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={agility=6}})
add('ring',{fallbackName='Enchant Ring - Stats',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,profession='Enchanting',stats={['all stats']=4}})
add('weapon',{fallbackName='Major Spellpower',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={['spell power']=40}})
add('shield',{fallbackName='Major Stamina',expansion='Burning Crusade',minItemLevel=60,minCharacterLevel=60,stats={stamina=18}})
add('ranged',{fallbackName='Stabilized Eternium Scope',itemID=23765,expansion='Burning Crusade',minItemLevel=70,minCharacterLevel=70,stats={['critical strike rating']=28}})
add('ranged',{fallbackName='Thorium Scope',itemID=10548,expansion='Classic',minItemLevel=50,minCharacterLevel=50,stats={['ranged weapon damage']=7}})

-- Reputation-bound Wrath arcanums and inscriptions cannot be recommended early.
local wrathRep={
 ['Arcanum of Torment']={faction='Knights of the Ebon Blade',standing='Revered'},
 ['Arcanum of the Stalwart Protector']={faction='Argent Crusade',standing='Revered'},
 ['Arcanum of Burning Mysteries']={faction='Kirin Tor',standing='Revered'},
 ['Arcanum of Blissful Mending']={faction='The Wyrmrest Accord',standing='Revered'},
 ['Arcanum of the Frosty Soul']={faction='The Sons of Hodir',standing='Honored'},
 ['Arcanum of the Flame’s Soul']={faction='Kirin Tor',standing='Honored'},
 ['Arcanum of Toxic Warding']={faction='Knights of the Ebon Blade',standing='Honored'},
 ['Arcanum of the Eclipsed Moon']={faction='The Wyrmrest Accord',standing='Honored'},
 ['Arcanum of the Fleeing Shadow']={faction='Argent Crusade',standing='Honored'},
 ['Greater Inscription of the Axe']={faction='The Sons of Hodir',standing='Exalted'},
 ['Greater Inscription of the Storm']={faction='The Sons of Hodir',standing='Exalted'},
 ['Greater Inscription of the Crag']={faction='The Sons of Hodir',standing='Exalted'},
 ['Greater Inscription of the Pinnacle']={faction='The Sons of Hodir',standing='Exalted'},
}
for slot,list in pairs(options) do
 for _,option in ipairs(list) do
  if option.fallbackName=='Mongoose (estimated average)' then option.expansion='Burning Crusade'; option.minCharacterLevel=60 end
  if not option.expansion then option.expansion=option.legacy and 'Classic' or 'Wrath of the Lich King' end
  if wrathRep[option.fallbackName] then option.requiredRep=wrathRep[option.fallbackName] end
  if option.expansion=='Wrath of the Lich King' and option.minItemLevel and not option.minCharacterLevel then option.minCharacterLevel=60 end
  if option.expansion=='Wrath of the Lich King' and slot=='head' and (option.minCharacterLevel or 0)<80 then option.minCharacterLevel=80 end
  if option.expansion=='Wrath of the Lich King' and slot=='shoulder' then
   if option.fallbackName=='Master’s Inscription of the Axe' or option.fallbackName=='Master’s Inscription of the Storm' then
    option.minCharacterLevel=80; option.minProfessionSkill=400
   elseif option.fallbackName and option.fallbackName:match('Greater Inscription') and not option.minCharacterLevel then option.minCharacterLevel=80 end
  end
 end
end


EnhancementCatalog.options = options
EnhancementCatalog.professionSpellIDs = {
 Enchanting=7411, Engineering=4036, Blacksmithing=2018, Jewelcrafting=25229,
 Tailoring=3908, Leatherworking=2108, Inscription=45357,
}
