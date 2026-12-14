local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

-- Experimental whole-set evaluation for the 3.3.5 client.
-- Caps are gear-rating budgets, not character-sheet caps.
local defaults = { hit = 0, spellhit = 0, rangedhit = 0, expertise = 0, arp = 0, defense = 0 }
local statNames = { hit = 'hit rating', spellhit = 'spell hit rating', rangedhit = 'ranged hit rating', expertise = 'expertise rating', arp = 'armor penetration rating', defense = 'defense rating' }
local slots = { [1]='Head', [2]='Neck', [3]='Shoulder', [5]='Chest', [6]='Waist', [7]='Legs', [8]='Feet', [9]='Wrist', [10]='Hands', [11]='Finger 1', [12]='Finger 2', [13]='Trinket 1', [14]='Trinket 2', [15]='Back', [16]='Main hand', [17]='Off hand', [18]='Ranged' }
local equipSlots = { INVTYPE_HEAD={1}, INVTYPE_NECK={2}, INVTYPE_SHOULDER={3}, INVTYPE_CHEST={5}, INVTYPE_ROBE={5}, INVTYPE_WAIST={6}, INVTYPE_LEGS={7}, INVTYPE_FEET={8}, INVTYPE_WRIST={9}, INVTYPE_HAND={10}, INVTYPE_FINGER={11,12}, INVTYPE_TRINKET={13,14}, INVTYPE_CLOAK={15}, INVTYPE_WEAPON={16,17}, INVTYPE_WEAPONMAINHAND={16}, INVTYPE_WEAPONOFFHAND={17}, INVTYPE_2HWEAPON={16}, INVTYPE_SHIELD={17}, INVTYPE_HOLDABLE={17}, INVTYPE_RANGED={18}, INVTYPE_RANGEDRIGHT={18}, INVTYPE_THROWN={18}, INVTYPE_RELIC={18} }
local armor = { WARRIOR=4, PALADIN=4, DEATHKNIGHT=4, HUNTER=3, SHAMAN=3, ROGUE=2, DRUID=2, MAGE=1, PRIEST=1, WARLOCK=1 }
local armorRank = { Cloth=1, Leather=2, Mail=3, Plate=4 }
local shieldClasses = { WARRIOR=true, PALADIN=true, SHAMAN=true }
local relicClass = { Idol='DRUID', Libram='PALADIN', Totem='SHAMAN', Sigil='DEATHKNIGHT' }
local weaponSkills = { ['One-Handed Axes']='Axes', ['Two-Handed Axes']='Two-Handed Axes', ['One-Handed Maces']='Maces', ['Two-Handed Maces']='Two-Handed Maces', ['One-Handed Swords']='Swords', ['Two-Handed Swords']='Two-Handed Swords', Daggers='Daggers', Staves='Staves', Polearms='Polearms', ['Fist Weapons']='Fist Weapons', Bows='Bows', Guns='Guns', Crossbows='Crossbows', Wands='Wands', Thrown='Thrown' }
-- BankFrame can be replaced or hidden by a bank addon; use banker events.
local bankerOpen=false
local cachedBankItems={}
local cachedBankSlots,cachedBankBags=0,0
local cachedBankValid=false
if CreateFrame then
 local watcher=CreateFrame('Frame')
 watcher:RegisterEvent('BANKFRAME_OPENED'); watcher:RegisterEvent('BANKFRAME_CLOSED'); watcher:RegisterEvent('BAG_UPDATE')
 watcher:SetScript('OnEvent',function(_,event)
  if event=='BANKFRAME_OPENED' then bankerOpen=true
  elseif event=='BANKFRAME_CLOSED' then bankerOpen=false end
  if bankerOpen and (event=='BANKFRAME_OPENED' or event=='BAG_UPDATE') and WeightsWatcher.CacheBankItems then WeightsWatcher.CacheBankItems() end
 end)
end
function WeightsWatcher.IsBankAccessible()
 return bankerOpen or (BankFrame and BankFrame:IsShown()) or false
end
-- Some 3.3.5 clients expose main-bank items through inventory slots even
-- when their container link is unavailable. Never read the bank while closed.
function WeightsWatcher.GetStoredItemLink(bag,slot)
 local ok,link=pcall(GetContainerItemLink,bag,slot)
 if ok and link then return link end
 if not ok and bag~=(BANK_CONTAINER or -1) then error(link) end
 if bag==(BANK_CONTAINER or -1) and WeightsWatcher.IsBankAccessible() and BankButtonIDToInvSlotID then
  local ok,inv=pcall(BankButtonIDToInvSlotID,slot,false)
  if ok and inv then return GetInventoryItemLink('player',inv) end
 end
end
function WeightsWatcher.CacheBankItems()
 if not WeightsWatcher.IsBankAccessible() then return false end
 local fresh,slotCount,bagCount={},0,0
 local function readBag(bag)
  local ok,count=pcall(GetContainerNumSlots,bag)
  if not ok or type(count)~='number' then if bag==(BANK_CONTAINER or -1) then count=28 else return end end
  if bag==(BANK_CONTAINER or -1) and count<28 then count=28 end
  slotCount=slotCount+count
  if bag~=(BANK_CONTAINER or -1) and count>0 then bagCount=bagCount+1 end
  for slot=1,count do
   local got,link=pcall(WeightsWatcher.GetStoredItemLink,bag,slot)
   if got and link then
    local place=bag==(BANK_CONTAINER or -1) and ('bank slot '..slot) or ('bank bag '..(bag-4)..' slot '..slot)
    fresh[#fresh+1]={link=link,where=place,bag=bag,bagSlot=slot}
   end
  end
 end
 readBag(BANK_CONTAINER or -1)
 for bag=5,11 do readBag(bag) end
 cachedBankItems=fresh; cachedBankSlots=slotCount; cachedBankBags=bagCount; cachedBankValid=true
 return true
end
local function settings()
 if not _G.ww_setOptions then _G.ww_setOptions = {} end
 return _G.ww_setOptions
end
-- Existing shared settings are copied into each template the first time it is used.
function WeightsWatcher.SetProfile(class, name)
 local root=settings()
 root.profiles=root.profiles or {}
 root.profiles[class]=root.profiles[class] or {}
 local profile=root.profiles[class][name]
 if not profile then
  profile={caps={},priority=root.priority or 0}
  for k,v in pairs(defaults) do profile.caps[k]=(root.caps and root.caps[k]) or v end
  root.profiles[class][name]=profile
 end
 profile.caps=profile.caps or {}
 for k,v in pairs(defaults) do if profile.caps[k]==nil then profile.caps[k]=v end end
 return profile
end
local function bare(link)
 local item, id, enchant, g1,g2,g3,g4,suffix,unique,level = strsplit(':', link)
 if not level then return nil end
 level = strsplit('|', level)
 return strjoin(':','item',id,'0:0:0:0:0',suffix,unique,level)
end
-- Compare tooltips with and without the permanent enchant, keeping gems absent in both.
local function enchantStats(link)
 local _,id,enchant,_,_,_,_,suffix,unique,level=strsplit(':',link)
 if not level or not enchant or enchant=='0' or enchant=='' then return {}, false end
 level=strsplit('|',level)
 local enchanted=strjoin(':','item',id,enchant,'0:0:0:0',suffix,unique,level)
 local plain=bare(link)
 local full=ww_bareItemCache[enchanted].normalStats
 local base=ww_bareItemCache[plain].normalStats
 local diff={}
 for k,v in pairs(full) do if type(v)=='number' then local d=v-(base[k] or 0); if d~=0 then diff[ww_englishStats[k] or k]=d end end end
 for k,v in pairs(base) do if type(v)=='number' and full[k]==nil and v~=0 then diff[ww_englishStats[k] or k]=-v end end
 return diff,true
end
-- Link enchant ID is enough to decide whether a total line is relevant, even
-- when the enchant's effect is not understood by the parser.
function WeightsWatcher.HasPermanentEnchant(link)
 if not link then return false end
 local _,_,enchant = strsplit(':',link)
 return enchant ~= nil and enchant ~= '' and enchant ~= '0'
end
function WeightsWatcher.IsIdealEnchantApplied(link,expected,proc)
 local actual,hasEnchant=enchantStats(link)
 if not hasEnchant then return false end
 local expectedStats={}
 for stat,value in pairs(expected or {}) do
  if stat=='all stats' then
   for _,name in ipairs({'strength','agility','stamina','intellect','spirit'}) do expectedStats[name]=(expectedStats[name] or 0)+value end
  elseif type(value)=='number' then expectedStats[stat]=(expectedStats[stat] or 0)+value end
 end
 local hasExpected=false; for _,value in pairs(expectedStats) do if value~=0 then hasExpected=true end end
 if not hasExpected then return false end
 local hasActual=false; for _,value in pairs(actual or {}) do if type(value)=='number' and value~=0 then hasActual=true end end
 -- Some proc enchants expose no passive stat in the legacy tooltip parser.
 if proc and not hasActual then return true end
 for stat,value in pairs(expectedStats) do if math.abs((actual[stat] or 0)-value)>0.01 then return false end end
 for stat,value in pairs(actual or {}) do if math.abs((expectedStats[stat] or 0)-value)>0.01 then return false end end
 return true
end
function WeightsWatcher.EnchantWeight(link,scale)
 local stats=enchantStats(link); local extra=0
 for k,v in pairs(stats) do extra=extra+WeightsWatcher.getWeight(k,v,scale) end
 if ww_vars.options.tooltip.normalizeWeights then
  local n=0; for _,v in pairs(scale) do if type(v)=='number' then n=n+math.abs(v) end end
  if n>0 then extra=extra/n else extra=0 end
 end
 return extra
end
local function itemData(link, class, scale, includeEnchant)
 local b=bare(link); if not b then return nil end
 local info=ww_bareItemCache[b]; local gems=ww_itemCache[link]
 local totals={}
 local function add(stats)
  if stats then for k,v in pairs(stats) do local key=ww_englishStats[k] or k; if type(v)=='number' then totals[key]=(totals[key] or 0)+v end end end
 end
 add(info.normalStats)
 if includeEnchant ~= false then
  local enchant=enchantStats(link)
  for k,v in pairs(enchant) do totals[k]=(totals[k] or 0)+v end
 end
 if gems.socketBonusActive then add(info.socketBonusStat) end
 for _, variants in pairs(gems.gemStats) do
  -- Actual gems normally have one variant; choose the same variant as the base scorer.
  local best,bestScore
  for _, gem in ipairs(variants) do
   local score=0; for k,v in pairs(gem[3]) do score=score+WeightsWatcher.getWeight(ww_englishStats[k],v,scale) end
   if not bestScore or score>bestScore then best,bestScore=gem,score end
  end
  if best then add(best[3]) end
 end
 local extra=includeEnchant ~= false and WeightsWatcher.EnchantWeight(link,scale) or 0
 return {link=link, score=ww_weightCache[class][scale.name][link]+extra, stats=totals}
end
local function score(set, caps, scale, priority)
 local raw, totals=0,{}
 for _,item in pairs(set) do if item then
  raw=raw+item.score
  for key,name in pairs(statNames) do totals[key]=(totals[key] or 0)+(item.stats[name] or 0) end
 end end
 local norm=1
 if ww_vars.options.tooltip.normalizeWeights then
  norm=0; for _,v in pairs(scale) do if type(v)=='number' then norm=norm+math.abs(v) end end
  if norm==0 then norm=1 end
 end
 for key,cap in pairs(caps) do
  if cap>0 then
   local amount=totals[key] or 0
   local weight=math.max(0,scale[statNames[key]] or 0)
   if key=='spellhit' or key=='rangedhit' then
    local common=totals.hit or 0
    local total=amount+common
    if total>0 then weight=(amount*weight+common*math.max(0,scale[statNames.hit] or 0))/total end
    amount=total
   end
   raw=raw-math.max(0,amount-cap)*weight/norm
   raw=raw-math.max(0,cap-amount)*weight*(priority or 0)/norm
  end
 end
 totals.spellhit=(totals.spellhit or 0)+(totals.hit or 0)
 totals.rangedhit=(totals.rangedhit or 0)+(totals.hit or 0)
 return raw,totals
end
local function equipped(class,scale,includeEnchant)
 local set={}; for slot in pairs(slots) do local link=GetInventoryItemLink('player',slot); if link then set[slot]=itemData(link,class,scale,includeEnchant) end end; return set
end
local function copy(t) local x={}; for k,v in pairs(t) do x[k]=v end; return x end
local function placement(set, item, slot, loc)
 local t=copy(set); t[slot]=item
 if slot==16 and loc=='INVTYPE_2HWEAPON' then t[17]=nil end
 if slot==17 and t[16] then local _,_,_,_,_,_,_,_,mainloc=GetItemInfo(t[16].link); if mainloc=='INVTYPE_2HWEAPON' then t[16]=nil end end
 return t
end
local function activeScale()
 local class=WeightsWatcher.playerClass
 local selected=settings().selectedScale
 if selected and ww_vars.weightsList[class] and ww_vars.weightsList[class][selected] then return class,selected,ww_vars.weightsList[class][selected] end
 local list=ww_charVars.activeWeights[class]
 if list then for _,name in ipairs(list) do if ww_vars.weightsList[class] and ww_vars.weightsList[class][name] then return class,name,ww_vars.weightsList[class][name] end end end
end
function WeightsWatcher.SetSelectedScale(name)
 local class=WeightsWatcher.playerClass
 if ww_vars.weightsList[class] and ww_vars.weightsList[class][name] then settings().selectedScale=name; return true end
 return false
end
function WeightsWatcher.GetSelectedScale()
 local class,name=activeScale()
 return class or WeightsWatcher.playerClass,name
end
-- Lookups use names, but never mutate the user's scale.
local function namedScale(scale,name) local t={name=name}; for k,v in pairs(scale) do t[k]=v end; return t end
-- Pure formatting helper: comparison and set deltas share one parenthesised group.
local function coloredDelta(value)
 local text=string.format('%+.2f',value)
 if value<0 then return '|cffff0000'..text..'|r' elseif value>0 then return '|cff00ff00'..text..'|r' end
 return text
end
function WeightsWatcher.FormatComparison(itemScore, comparisons, swaps)
 local result=string.format('%.2f',itemScore)
 local function join(values)
  local parts={}; for _,value in ipairs(values) do parts[#parts+1]=coloredDelta(value) end
  return table.concat(parts,'/')
 end
 local c=join(comparisons or {}); local s=join(swaps or {})
 if c~='' or s~='' then result=result..' ('..c..(c~='' and s~='' and '||' or '')..s..')' end
 return result
end
-- Returns the requested slot deltas and cap-crossing warnings, without touching the visible tooltip.
function WeightsWatcher.SetSwapDeltas(link,class,name,requestedSlots,includeEnchant)
 if not settings().enabled then return end
 local _,_,_,_,_,_,_,_,loc=GetItemInfo(link); if not equipSlots[loc] then return end
 local baseScale=ww_vars.weightsList[class] and ww_vars.weightsList[class][name]; if not baseScale then return end
 local scale=namedScale(baseScale,name); local old=equipped(class,scale,includeEnchant); local profile=WeightsWatcher.SetProfile(class,name); local caps=profile.caps
 local oldScore,oldTotals=score(old,caps,scale,profile.priority); local candidate=itemData(link,class,scale,includeEnchant); if not candidate then return end
 local deltas,warnings={},{}
 for _,slot in ipairs(requestedSlots) do
  local new=placement(old,candidate,slot,loc); local newScore,totals=score(new,caps,scale,profile.priority)
  table.insert(deltas,newScore-oldScore)
  for key,cap in pairs(caps) do if cap>0 and (oldTotals[key] or 0)>=cap and (totals[key] or 0)<cap then
   table.insert(warnings,string.format('%s: below %s target: %.2f / %.2f',slots[slot],key,totals[key] or 0,cap))
  end end
 end
 return deltas,warnings
end
local function canUse(link,loc,subtype,minlevel)
 local class=WeightsWatcher.playerClass
 if minlevel and minlevel>UnitLevel('player') then return false end
 if armorRank[subtype] and (armorRank[subtype] > (armor[class] or 0) or ((class=='HUNTER' or class=='SHAMAN') and UnitLevel('player')<40 and armorRank[subtype]>2) or ((class=='WARRIOR' or class=='PALADIN') and UnitLevel('player')<40 and armorRank[subtype]>3)) then return false end
 if loc=='INVTYPE_SHIELD' and not shieldClasses[class] then return false end
 if loc=='INVTYPE_RELIC' and relicClass[subtype]~=class then return false end
 local allowedWeapons={
  WARRIOR='Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Daggers|Staves|Polearms|Fist Weapons|Bows|Guns|Crossbows|Thrown',
  PALADIN='Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Polearms',
  DEATHKNIGHT='Axes|Two-Handed Axes|Maces|Two-Handed Maces|Swords|Two-Handed Swords|Polearms',
  HUNTER='Axes|Two-Handed Axes|Swords|Two-Handed Swords|Daggers|Staves|Polearms|Fist Weapons|Bows|Guns|Crossbows',
  SHAMAN='Axes|Two-Handed Axes|Maces|Two-Handed Maces|Daggers|Staves|Fist Weapons',
  ROGUE='Axes|Maces|Swords|Daggers|Fist Weapons|Bows|Guns|Crossbows|Thrown',
  DRUID='Maces|Two-Handed Maces|Daggers|Staves|Polearms|Fist Weapons',
  PRIEST='Maces|Daggers|Staves|Wands', MAGE='Swords|Daggers|Staves|Wands', WARLOCK='Swords|Daggers|Staves|Wands',
 }
 local skill=weaponSkills[subtype]
 if skill and not ('|'..(allowedWeapons[class] or '')..'|'):find('|'..skill..'|',1,true) then return false end
 -- Read restrictions not retained by the original parser.
 local tip=WeightsWatcherHiddenTooltip; tip:ClearLines(); tip:SetHyperlink(link)
 for i=2,tip:NumLines() do
  local f=getglobal('WeightsWatcherHiddenTooltipTextLeft'..i); local text=f and f:GetText()
  if text then
   local classes=text:match('^Classes: (.+)'); if classes then local localized=UnitClass('player'); if not (', '..classes..', '):find(', '..localized..', ',1,true) then return false end end
   -- Restrictions other than level/class cannot safely be inferred from item info.
   -- Other requirements are not reliably inferred; verify in game.
  end
 end
 return true
end
local function uniqueInfo(link)
 local tip=WeightsWatcherHiddenTooltip; tip:ClearLines(); tip:SetHyperlink(link)
 for i=2,tip:NumLines() do local f=getglobal('WeightsWatcherHiddenTooltipTextLeft'..i); local text=f and f:GetText(); if text and text:match('^Unique') then return true end end
 return false
end
local function valid(set)
 local seen, unique={},{}
 for _,item in pairs(set) do if item then
  if seen[item.id] then return false end; seen[item.id]=true
  local id=item.link:match('item:(%d+)')
  if item.unique then if unique[id] then return false end; unique[id]=true end
 end end
 return true
end
local function output(msg) print('|cff66ccffWeightsWatcher set:|r '..msg) end
local bestSetLinks = nil
local function itemKey(link)
 return link and link:match('(item:[^|%]%s]+)')
end
function WeightsWatcher.BestSetTooltip(tooltip, link)
 local entry=bestSetLinks and bestSetLinks[itemKey(link)]
 if entry then for _,result in ipairs(entry) do tooltip:AddLine('Recommended set ('..result.scale..'): '..table.concat(result.slots, ', '), 0.3, 1, 0.3) end end
end
local function addIdealStats(target, source)
 for key,value in pairs(source or {}) do if type(value)=='number' then
  local name=ww_englishStats[key] or key; target[name]=(target[name] or 0)+value
 end end
end
local function bestGemVariant(group,scale)
 local best,bestScore
 for _,gem in ipairs(group or {}) do
  local value=0
  for key,amount in pairs(gem[3] or {}) do value=value+WeightsWatcher.getWeight(ww_englishStats[key] or key,amount,scale) end
  if not best or value>bestScore then best,bestScore=gem,value end
 end
 return best,bestScore or 0
end
local function cappedStatNames(caps)
 local seen,names={},{}
 for key,cap in pairs(caps or {}) do if cap>0 then
  local name=statNames[key]
  if name and not seen[name] then seen[name]=true; names[#names+1]=name end
  if (key=='spellhit' or key=='rangedhit') and not seen[statNames.hit] then seen[statNames.hit]=true; names[#names+1]=statNames.hit end
 end end
 table.sort(names)
 return names
end
local function capSignature(stats,names)
 local parts={}; for _,name in ipairs(names) do parts[#parts+1]=string.format('%.17g',stats[name] or 0) end
 return table.concat(parts,';')
end
local function allConfiguredGemOptions(socketColor,scale,capNames,allowMismatch,extraSocket)
 local choices={{stats={},score=0,name=nil,matched=false}}
 if not ww_gems then return choices end
 local qualityLimit=(ww_vars.options.gems and ww_vars.options.gems.qualityLimit) or 7
 local bySignature={}
 for source,types in pairs(ww_gems) do
  if ww_vars.options.gems.sources[source] then
   for gemType,qualities in pairs(types) do
    if ww_vars.options.gems.types[gemType] and (gemType~='Jewelcrafter-Only' or not WeightsWatcher.HasProfession or WeightsWatcher.HasProfession('Jewelcrafting')) then
     for quality=qualityLimit,1,-1 do
      for _,gemInfo in pairs(qualities[quality] or {}) do
       local color=gemInfo[1]
       local matches=not extraSocket and socketColor and WeightsWatcher.matchesSocket(color,socketColor) or false
       local eligible
       if extraSocket then eligible=color~='meta'
       elseif socketColor=='meta' then eligible=matches
       else eligible=color~='meta' and (matches or allowMismatch) end
       if eligible then
        local stats={}; addIdealStats(stats,gemInfo[3])
        local gemScore=WeightsWatcher.calculateWeight({normalStats={}},{socketBonusActive=false,gemStats={{gemInfo}}},scale)
        local signature=capSignature(stats,capNames)..(matches and '|M' or '|X')
        local old=bySignature[signature]
        if not old or gemScore>old.score then bySignature[signature]={stats=stats,score=gemScore,name=gemInfo[2],gemInfo=gemInfo,matched=matches} end
       end
      end
     end
    end
   end
  end
 end
 for _,option in pairs(bySignature) do choices[#choices+1]=option end
 table.sort(choices,function(a,b) if a.score~=b.score then return a.score>b.score end; return (a.name or '')<(b.name or '') end)
 return choices
end
local function idealGemLoadouts(info,scale,caps,slot)
 local socketNames=info.sockets or {}
 local capNames=cappedStatNames(caps)
 local allowMismatch=ww_vars.options.gems.breakSocketColors or not ww_vars.options.gems.neverBreakSocketColors
 local states={{stats={},score=0,labels={},allMatched=true}}
 local function applySocketOptions(options,isRealSocket)
  local nextStates,positions={},{}
  for _,state in ipairs(states) do for _,option in ipairs(options) do
   local stats=copy(state.stats); addIdealStats(stats,option.stats)
   local labels=copy(state.labels); if option.name then labels[#labels+1]=option.name end
   local matched=state.allMatched and (not isRealSocket or option.matched)
   local key=capSignature(stats,capNames)..(matched and '|M' or '|X')
   local oldIndex=positions[key]
   local score=state.score+option.score
   if not oldIndex then
    local new={stats=stats,score=score,labels=labels,allMatched=matched}; nextStates[#nextStates+1]=new; positions[key]=#nextStates
   elseif score>nextStates[oldIndex].score then
    nextStates[oldIndex]={stats=stats,score=score,labels=labels,allMatched=matched}
   end
  end end
  states=nextStates
 end
 for _,socket in ipairs(socketNames) do
  local color=ww_englishSocketColors[socket] or socket
  applySocketOptions(allConfiguredGemOptions(color,scale,capNames,allowMismatch,false),true)
 end
 local extraSockets=(slot==6 and 1 or 0)
 if (slot==9 or slot==10) and WeightsWatcher.HasProfession and WeightsWatcher.HasProfession('Blacksmithing') then extraSockets=1 end
 for i=1,extraSockets do
  local options=allConfiguredGemOptions(nil,scale,capNames,true,true)
  for _,option in ipairs(options) do if option.name then option.name=option.name..(slot==6 and ' (belt buckle)' or ' (Blacksmithing socket)') end end
  applySocketOptions(options,false)
 end
 local bonusActive=#socketNames>0
 local bonusScore=0
 local bonusStats={}
 if bonusActive then
  bonusScore=WeightsWatcher.calculateWeight({normalStats={},socketBonusStat=info.socketBonusStat},{socketBonusActive=true,gemStats={}},scale)
  addIdealStats(bonusStats,info.socketBonusStat)
 end
 local result={}
 for _,state in ipairs(states) do
  local active=bonusActive and state.allMatched
  local stats=copy(state.stats); if active then addIdealStats(stats,bonusStats) end
  result[#result+1]={stats=stats,score=state.score+(active and bonusScore or 0),labels=state.labels,socketBonusActive=active}
 end
 return result
end
local function idealizedItemVariants(link,class,scale,loc,slot,subtype,itemLevel,itemQuality,caps)
 local baseLink=bare(link); if not baseLink then return nil end
 local info=ww_bareItemCache[baseLink]
 if not info then return nil end
 local baseStats={}; addIdealStats(baseStats,info.normalStats)
 local baseScore=0
 local gemLoadouts
 if ww_gems and WeightsWatcher.calculateWeight and ww_vars.options.gems then
  baseScore=WeightsWatcher.calculateWeight(info,{socketBonusActive=false,gemStats={}},scale)
  gemLoadouts=idealGemLoadouts(info,scale,caps,slot)
 else
  local ideal=ww_weightIdealCache[class][scale.name][baseLink]
  if not ideal then return nil end
  local gemStats={}; local labels={}
  for _,group in ipairs(ideal.gemStats or {}) do
   local gem=bestGemVariant(group,scale)
   if gem then addIdealStats(gemStats,gem[3]); labels[#labels+1]=gem[2] end
  end
  if ideal.socketBonusActive then addIdealStats(gemStats,info.socketBonusStat) end
  local extraSockets=(slot==6 and 1 or 0)
  if (slot==9 or slot==10) and WeightsWatcher.HasProfession and WeightsWatcher.HasProfession('Blacksmithing') then extraSockets=1 end
  local extraGem,extraScore
  if extraSockets>0 and ideal.bestGems and ideal.bestGems.overall then
   local gemData=WeightsWatcher.getGemStats({ideal.bestGems.overall})
   extraGem=gemData and gemData[1] and bestGemVariant(gemData[1],scale)
   if extraGem then extraScore=(ideal.bestGems.overallScore or 0)*extraSockets; addIdealStats(gemStats,extraGem[3]); labels[#labels+1]=extraGem[2] end
  end
  gemLoadouts={{stats=gemStats,score=(ideal.score or baseScore)-baseScore+(extraScore or 0),labels=labels,socketBonusActive=ideal.socketBonusActive}}
 end
 local choices=WeightsWatcher.IdealEnchantChoices and WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality)
 if not choices then
  local enchant,enchantScore
  if WeightsWatcher.BestIdealEnchant then enchant,enchantScore=WeightsWatcher.BestIdealEnchant(slot,loc,scale,subtype,itemLevel,itemQuality) end
  choices={{name=enchant and enchant.name or 'No stat enchant',stats=enchant and enchant.stats or {},proc=enchant and enchant.proc,score=enchantScore or 0}}
 end
 local variants={}
 for _,gems in ipairs(gemLoadouts) do for _,enchant in ipairs(choices) do
  local stats=copy(baseStats); addIdealStats(stats,gems.stats); addIdealStats(stats,enchant.stats)
  variants[#variants+1]={link=link,score=baseScore+(gems.score or 0)+(enchant.score or 0),stats=stats,loc=loc,
   idealEnchant=enchant.name or 'No stat enchant',enchantProc=enchant.proc,
   idealEnchantStats=copy(enchant.stats or {}),idealGems=copy(gems.labels or {}),
   socketBonusActive=gems.socketBonusActive and true or false}
 end end
 return variants
end
local function calculateBestSet(class,name,base,diagnosticOnly)
 local displayName=(class==WeightsWatcher.playerClass and name or class..' / '..name)
 local scale=namedScale(base,name); local savedProfile=WeightsWatcher.SetProfile(class,name); local profile={caps=copy(savedProfile.caps),priority=savedProfile.priority or 0}; local caps=profile.caps; local set={}; local candidates={}; local serial=0; local variantSerial=0; local skipped=0; local bagFound=0; local bankFound=0; local bankSlots=0; local bankBags=0; local uncached=0; local scanErrors=0
 local observed=diagnosticOnly and {} or nil
 local function add(link,location,slot,bag,bagSlot)
  if not link then return end
  local _,_,quality,itemLevel,minlevel,itemType,subtype,_,loc=GetItemInfo(link)
  local record
  if observed then record={link=link,where=location,sourceSlot=slot,bag=bag,bagSlot=bagSlot,itemType=itemType,subtype=subtype,equipLoc=loc,minLevel=minlevel,itemLevel=itemLevel,quality=quality}; observed[#observed+1]=record end
  if not loc then skipped=skipped+1; if record then record.reason='item info unavailable' end; return end
  local possible=equipSlots[loc]; if not possible then if record then record.reason='unsupported or non-equipment slot' end; return end
  if not slot and itemType=='Weapon' and not weaponSkills[subtype] then skipped=skipped+1; if record then record.reason='unknown weapon subtype' end; return end
  if not slot and not canUse(link,loc,subtype,minlevel) then skipped=skipped+1; if record then record.reason='class, level or item restriction' end; return end
  local variants=idealizedItemVariants(link,class,scale,loc,possible[1],subtype,itemLevel,quality,caps)
  if not variants or #variants==0 then skipped=skipped+1; if record then record.reason='item data unavailable' end; return end
  serial=serial+1
  local physicalID=serial
  local unique=uniqueInfo(link)
  -- Enchant choices with the same capped-rating contributions are equivalent
  -- to the set objective; retain only their highest-score version per item.
  local capNames={}
  for key,cap in pairs(caps) do if cap>0 then
   capNames[#capNames+1]=statNames[key]
   if key=='spellhit' or key=='rangedhit' then capNames[#capNames+1]=statNames.hit end
  end end
  table.sort(capNames)
  local kept,indexBySignature={},{}
  for _,item in ipairs(variants) do
   local parts={}; for _,stat in ipairs(capNames) do parts[#parts+1]=string.format('%.17g',item.stats[stat] or 0) end
   local signature=table.concat(parts,';'); local index=indexBySignature[signature]
   if not index then kept[#kept+1]=item; indexBySignature[signature]=#kept
   elseif item.score>kept[index].score then kept[index]=item end
  end
  local equippedChoice
  for _,item in ipairs(kept) do
   variantSerial=variantSerial+1
   item.id=physicalID; item.variantID=variantSerial; item.unique=unique
   item.loc=loc; item.where=location; item.sourceSlot=slot; item.bag=bag; item.bagSlot=bagSlot
   if not equippedChoice or item.score>equippedChoice.score then equippedChoice=item end
   if record then
    record.candidateID=record.candidateID or item.variantID
    record.candidateVariants=record.candidateVariants or {}
    record.candidateVariants[#record.candidateVariants+1]=item.variantID
   end
  end
  if record and equippedChoice then
   record.score=equippedChoice.score; record.stats=copy(equippedChoice.stats)
   record.idealEnchant=equippedChoice.idealEnchant; record.idealEnchantStats=copy(equippedChoice.idealEnchantStats)
   record.idealGems=copy(equippedChoice.idealGems)
  end
  if slot then set[slot]=equippedChoice end
  for _,s in ipairs(possible) do
   -- Off-hand weapons only when Dual Wield is actually known. Avoid Titan's Grip.
   local allowed=true
   if s==17 and (loc=='INVTYPE_WEAPON' or loc=='INVTYPE_WEAPONOFFHAND') then
    allowed=IsSpellKnown and IsSpellKnown(674) or false
   end
   if allowed then
    candidates[s]=candidates[s] or {}
    for _,item in ipairs(kept) do candidates[s][#candidates[s]+1]=item end
   end
  end
 end
 for slot=1,18 do if slots[slot] then local link=GetInventoryItemLink('player',slot); if link then add(link,'equipped',slot) end end end
 local bank=WeightsWatcher.IsBankAccessible()
 -- The base bank has 28 slots in 3.3.5a; bags 5 through 11 are the
 -- seven purchased bank-bag containers. Never depend on bags being open.
 local function scanBag(bag,isBank)
  local ok,count=pcall(GetContainerNumSlots,bag)
  if not ok or type(count)~='number' then
   scanErrors=scanErrors+1
   if isBank and bag==(BANK_CONTAINER or -1) then count=28 else return end
  end
  if isBank and bag==(BANK_CONTAINER or -1) and count<28 then count=28 end
  if isBank then bankSlots=bankSlots+count; if bag~=-1 and count>0 then bankBags=bankBags+1 end end
  for slot=1,count do
   local got,link=pcall(WeightsWatcher.GetStoredItemLink,bag,slot)
   if not got then scanErrors=scanErrors+1
   elseif link then
    if isBank then bankFound=bankFound+1 else bagFound=bagFound+1 end
    local place=bag==-1 and ('bank slot '..slot) or (isBank and ('bank bag '..(bag-4)..' slot '..slot) or ('bag '..bag..' slot '..slot))
    add(link,place,nil,bag,slot)
   elseif GetContainerItemID then
    local success,id=pcall(GetContainerItemID,bag,slot)
    if success and id then uncached=uncached+1; if GetItemInfo then GetItemInfo(id) end end
   end
  end
 end
 for bag=0,4 do scanBag(bag,false) end
 if bank then
  if WeightsWatcher.CacheBankItems then WeightsWatcher.CacheBankItems() end
  scanBag(BANK_CONTAINER or -1,true)
  for bag=5,11 do scanBag(bag,true) end
 else
  bankSlots=cachedBankSlots; bankBags=cachedBankBags
  for _,cached in ipairs(cachedBankItems) do
   bankFound=bankFound+1
   add(cached.link,'cached '..cached.where,nil,cached.bag,cached.bagSlot)
  end
 end
 local original=score(set,caps,scale,profile.priority)
 if diagnosticOnly then
  local mapping,items,equippedIDs={},{},{}
  for slot,list in pairs(candidates) do
   mapping[slot]={}
   for _,item in ipairs(list) do
    mapping[slot][#mapping[slot]+1]=item.variantID
    if not items[item.variantID] then
     items[item.variantID]={id=item.id,physicalID=item.id,variantID=item.variantID,link=item.link,score=item.score,stats=copy(item.stats),loc=item.loc,where=item.where,unique=item.unique,sourceSlot=item.sourceSlot,bag=item.bag,bagSlot=item.bagSlot,idealEnchant=item.idealEnchant,enchantProc=item.enchantProc,idealEnchantStats=copy(item.idealEnchantStats),idealGems=copy(item.idealGems)}
    end
   end
  end
  for slot,item in pairs(set) do if item and item.variantID then equippedIDs[slot]=item.variantID end end
  local weights={}; for key,value in pairs(base) do if type(value)=='number' or type(value)=='boolean' then weights[key]=value elseif type(value)=='table' then weights[key]=copy(value) end end
  return {class=class,name=name,weights=weights,caps=copy(caps),priority=profile.priority,normalized=ww_vars.options.tooltip.normalizeWeights and true or false,
          originalScore=original,items=items,candidates=mapping,equipped=equippedIDs,observed=observed,bankOpen=bank and true or false,
          bagCount=bagFound,bankCount=bankFound,bankSlots=bankSlots,bankBags=bankBags,skipped=skipped,uncached=uncached,scanErrors=scanErrors}
 end
 -- A candidate for a single, non-unique slot can safely replace another
 -- if all enabled cap contributions are identical and its raw score is higher.
 -- Never apply this across rings, trinkets, weapons or unique items.
 local order={1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
 local single={ [1]=true,[2]=true,[3]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[15]=true,[18]=true }
 local relevant={}
 for key,cap in pairs(caps) do if cap>0 then
  relevant[statNames[key]]=true
  if key=='spellhit' or key=='rangedhit' then relevant[statNames.hit]=true end
 end end
 local names={}; for name in pairs(relevant) do names[#names+1]=name end; table.sort(names)
 local removed=0
 for _,slot in ipairs(order) do
  local list=candidates[slot] or {}; candidates[slot]=list
  table.sort(list,function(a,b)
   if a.score~=b.score then return a.score>b.score end
   if a.link~=b.link then return a.link<b.link end
   return (a.variantID or a.id)<(b.variantID or b.id)
  end)
  if single[slot] then
   local seen,kept={},{}
   for _,item in ipairs(list) do
    if item.unique then kept[#kept+1]=item else
     local signature={}; for _,name in ipairs(names) do signature[#signature+1]=string.format('%.17g',item.stats[name] or 0) end
     local key=table.concat(signature,';')
     if not seen[key] then seen[key]=true; kept[#kept+1]=item else removed=removed+1 end
    end
   end
   candidates[slot]=kept
  end
 end
 -- Raw-score maxima are an upper bound. Tighten it using rating excess
 -- already unavoidable and targets that remaining items cannot reach.
 local suffix={[#order+1]=0}; local maxRemaining={}; local enabled={}
 local norm=1
 if ww_vars.options.tooltip.normalizeWeights then
  norm=0; for _,v in pairs(scale) do if type(v)=='number' then norm=norm+math.abs(v) end end
  if norm==0 then norm=1 end
 end
 -- Stronger dominance: bound the largest possible loss from changing capped
 -- ratings. Only remove an item when higher raw score exceeds that bound.
 -- Keep two independent dominators for interchangeable ring/trinket slots.
 local dpInputMode=true; local dpDims,dpProduct=0,1
 for key,cap in pairs(caps) do if cap>0 then
  dpDims=dpDims+1; dpProduct=dpProduct*(cap+1)
  if key=='spellhit' or key=='rangedhit' or cap~=math.floor(cap) or cap>500 or (scale[statNames[key]] or 0)<0 or dpProduct>30000 then dpInputMode=false end
  for _,slot in ipairs(order) do for _,item in ipairs(candidates[slot]) do
   local v=item.stats[statNames[key]] or 0
   if v<0 or v~=math.floor(v) then dpInputMode=false end
  end end
 end end
 if dpDims==0 then dpInputMode=false end
 local function dominates(a,b)
  if a.unique or b.unique then return false end
  local loss=0
  for key,cap in pairs(caps) do if cap>0 then
   local x=(a.stats[statNames[key]] or 0)-(b.stats[statNames[key]] or 0)
   local w=math.max(0,scale[statNames[key]] or 0)
   if key=='spellhit' or key=='rangedhit' then
    local h=(a.stats[statNames.hit] or 0)-(b.stats[statNames.hit] or 0)
    local hw=math.max(0,scale[statNames.hit] or 0)
    -- Mixed weights make the effective penalty weight depend on the set.
    if hw~=w then if x~=0 or h~=0 then return false end
    else x=x+h end
   end
   loss=loss+math.abs(x)*w*math.max(1,profile.priority or 0)/norm
  end end
  return a.score-b.score>loss+0.0000001
 end
 if not dpInputMode then
 for _,slot in ipairs(order) do
  if single[slot] or slot==11 or slot==13 then
   local list=candidates[slot]; local kept={}; local needed=single[slot] and 1 or 2
   for i,b in ipairs(list) do
    local count=0
    for j=1,i-1 do if dominates(list[j],b) then count=count+1; if count>=needed then break end end end
    if count>=needed then removed=removed+1 else kept[#kept+1]=b end
   end
   candidates[slot]=kept
   if slot==11 or slot==13 then candidates[slot+1]=kept end
  end
 end
 end
 for key,cap in pairs(caps) do if cap>0 then
  local safe=true; local weight=math.max(0,scale[statNames[key]] or 0)
  if key=='spellhit' or key=='rangedhit' then weight=math.min(weight,math.max(0,scale[statNames.hit] or 0)) end
  for _,slot in ipairs(order) do for _,item in ipairs(candidates[slot]) do
   if (item.stats[statNames[key]] or 0)<0 or ((key=='spellhit' or key=='rangedhit') and (item.stats[statNames.hit] or 0)<0) then safe=false end
  end end
  if safe and weight>0 then enabled[key]=weight/norm; maxRemaining[key]={[#order+1]=0} end
 end end
 local function contribution(item,key)
  local n=item.stats[statNames[key]] or 0
  if key=='spellhit' or key=='rangedhit' then n=n+(item.stats[statNames.hit] or 0) end
  return n
 end
 for i=#order,1,-1 do
  local list=candidates[order[i]]
  suffix[i]=suffix[i+1]+math.max(0,(list[1] and list[1].score or 0))
  for key in pairs(enabled) do
   local max=0; for _,item in ipairs(list) do max=math.max(max,contribution(item,key)) end
   maxRemaining[key][i]=maxRemaining[key][i+1]+max
  end
 end

 -- Lagrangian cap bounds: either side of a capped-stat penalty is an
 -- upper bound on the penalty curve. For each combination of sides, take
 -- the best adjusted score per remaining slot. This avoids imagining that
 -- every high-hit item keeps its full value after the cap has been reached.
 local dualKeys={}
 for key in pairs(enabled) do
  local sameWeight=true
  if key=='spellhit' or key=='rangedhit' then
   sameWeight=math.max(0,scale[statNames[key]] or 0)==math.max(0,scale[statNames.hit] or 0)
  end
  if sameWeight then dualKeys[#dualKeys+1]=key end
 end
 table.sort(dualKeys)
 -- Sample intermediate slopes too. Each one gives a mathematically safe
 -- upper bound, often much tighter for a finite pool of hit-rating items.
 while #dualKeys>3 do table.remove(dualKeys) end
 local steps=(#dualKeys<=1 and 9) or (#dualKeys==2 and 5) or 3
 local duals={}
 local function makeDual(slopes)
  local d={slopes=copy(slopes),constant=0,suffix={[#order+1]=0}}
  for key,slope in pairs(d.slopes) do d.constant=d.constant-slope*caps[key] end
  for i=#order,1,-1 do
   local bestAdjusted=0
   for _,item in ipairs(candidates[order[i]]) do
    local n=item.score
    for key,slope in pairs(d.slopes) do n=n+slope*contribution(item,key) end
    bestAdjusted=math.max(bestAdjusted,n)
   end
   d.suffix[i]=d.suffix[i+1]+bestAdjusted
  end
  duals[#duals+1]=d
 end
 local function buildDual(index,slopes)
  if index>#dualKeys then makeDual(slopes); return end
  local key=dualKeys[index]; local w=enabled[key]
  for i=0,steps-1 do
   slopes[key]=-w+(w+w*(profile.priority or 0))*i/(steps-1)
   buildDual(index+1,slopes)
  end
  slopes[key]=nil
 end
 buildDual(1,{})

 local best,bestScore=nil,-math.huge
 local nodes=0
 -- Exact capped-rating DP for common independent cap dimensions. Instead of
 -- traversing every gear combination, retain only the best base score at each
 -- attainable capped-rating vector. Ring/trinket and weapon-slot constraints
 -- are resolved inside their group before the DP. Unsupported interactions
 -- safely fall back to the complete branch-and-bound search below.
 local function solveCappedDP()
  local keys,product={},1
  for key,cap in pairs(caps) do if cap>0 then
   if key=='spellhit' or key=='rangedhit' then return false end
   local w=scale[statNames[key]] or 0
   if w<0 or cap~=math.floor(cap) or cap>500 then return false end
   keys[#keys+1]=key; product=product*(cap+1)
   if product>30000 then return false end
  end end
  if #keys==0 then return false end
  table.sort(keys)
  local capStats,coeff={},{}
  for i,key in ipairs(keys) do
   capStats[i]=caps[key]; coeff[i]=math.max(0,scale[statNames[key]] or 0)/norm
  end
  local groups={}
  local function singleGroup(slot)
   local opts={{items={},base=0,ratings={}}}
   for _,item in ipairs(candidates[slot] or {}) do
    local opt={items={[slot]=item},base=item.score,ratings={}}
    for j,key in ipairs(keys) do
     local amount=item.stats[statNames[key]] or 0
     if amount<0 or amount~=math.floor(amount) then return false end
     opt.base=opt.base-coeff[j]*amount; opt.ratings[j]=amount
    end
    opts[#opts+1]=opt
   end
   groups[#groups+1]={opts=opts,slot=slot}
   return true
  end
  local simple={1,2,3,5,6,7,8,9,10,15,18}
  for _,slot in ipairs(simple) do if not singleGroup(slot) then return false end end
  local function linkItemID(item) return tonumber(item.link:match('item:(%d+)')) end
  local function pairGroup(firstSlot,label)
   local pool=candidates[firstSlot] or {}; local opts={{items={},base=0,ratings={}}}
   local function addPair(a,b)
    local opt={items={},base=0,ratings={}}
    if a then opt.items[firstSlot]=a; opt.base=opt.base+a.score end
    if b then opt.items[firstSlot+1]=b; opt.base=opt.base+b.score end
    for j,key in ipairs(keys) do
     local amount=((a and a.stats[statNames[key]]) or 0)+((b and b.stats[statNames[key]]) or 0)
     if amount<0 or amount~=math.floor(amount) then return false end
     opt.base=opt.base-coeff[j]*amount; opt.ratings[j]=amount
    end
    opts[#opts+1]=opt; return true
   end
   if not addPair(pool[1],nil) then return false end
   for i=2,#pool do if not addPair(pool[i],nil) then return false end end
   for i=1,#pool do for j=i+1,#pool do
    local a,b=pool[i],pool[j]
    if a.id~=b.id and not(a.unique and b.unique and linkItemID(a)==linkItemID(b)) then
     if not addPair(a,b) then return false end
    end
   end end
   groups[#groups+1]={opts=opts,label=label}; return true
  end
  if not pairGroup(11,'rings') or not pairGroup(13,'trinkets') then return false end
  local weapons={{items={},base=0,ratings={}}}
  local mains,offs=candidates[16] or {},candidates[17] or {}
  local function addWeapons(a,b)
   local opt={items={},base=0,ratings={}}
   if a then opt.items[16]=a; opt.base=opt.base+a.score end
   if b then opt.items[17]=b; opt.base=opt.base+b.score end
   for j,key in ipairs(keys) do
    local amount=((a and a.stats[statNames[key]]) or 0)+((b and b.stats[statNames[key]]) or 0)
    if amount<0 or amount~=math.floor(amount) then return false end
    opt.base=opt.base-coeff[j]*amount; opt.ratings[j]=amount
   end
   weapons[#weapons+1]=opt; return true
  end
  for _,a in ipairs(mains) do if not addWeapons(a,nil) then return false end end
  for _,b in ipairs(offs) do if not addWeapons(nil,b) then return false end end
  for _,a in ipairs(mains) do for _,b in ipairs(offs) do
   local legal=a.id~=b.id and a.loc~='INVTYPE_2HWEAPON'
   if a.unique and b.unique and linkItemID(a)==linkItemID(b) then legal=false end
   if legal and not addWeapons(a,b) then return false end
  end end
  groups[#groups+1]={opts=weapons,label='weapons'}
  -- A unique-equip item shared by two independent groups needs a cross-group
  -- constraint; use the general exact search rather than approximating it.
  local uniqueGroup={}
  for gi,g in ipairs(groups) do for _,opt in ipairs(g.opts) do for _,item in pairs(opt.items) do
   if item.unique then local id=linkItemID(item); if uniqueGroup[id] and uniqueGroup[id]~=gi then return false end; uniqueGroup[id]=gi end
  end end end
  local states={}; local zero={}; for i=1,#keys do zero[i]=0 end
  local function stateKey(v) local a={}; for i=1,#v do a[i]=tostring(v[i]) end; return table.concat(a,':') end
  states[stateKey(zero)]={ratings=zero,base=0,set={}}
  for _,group in ipairs(groups) do
   local nextStates={}
   for _,state in pairs(states) do for _,opt in ipairs(group.opts) do
    nodes=nodes+1; if nodes%3000==0 then coroutine.yield(nodes) end
    local ratings={}; for i=1,#keys do ratings[i]=math.min(capStats[i],state.ratings[i]+(opt.ratings[i] or 0)) end
    local k=stateKey(ratings); local base=state.base+opt.base; local old=nextStates[k]
    if not old or base>old.base then
     local newSet=copy(state.set); for slot,item in pairs(opt.items) do newSet[slot]=item end
     nextStates[k]={ratings=ratings,base=base,set=newSet}
    end
   end end
   states=nextStates
  end
  for _,state in pairs(states) do
   local value=state.base
   for i=1,#keys do value=value+coeff[i]*state.ratings[i]-coeff[i]*(profile.priority or 0)*(capStats[i]-state.ratings[i]) end
   if value>bestScore then bestScore=value; best=state.set end
  end
  return true
 end
 local dpSuccess=solveCappedDP()
 local partial,used,unique={}, {}, {}
 local currentRating={}
 local function search(index,raw)
  nodes=nodes+1
  if nodes%3000==0 then coroutine.yield(nodes) end
  local bound=raw+suffix[index]
  for key,weight in pairs(enabled) do
   local now=currentRating[key] or 0; local cap=caps[key]
   bound=bound-(math.max(0,now-cap)+math.max(0,cap-now-maxRemaining[key][index])*(profile.priority or 0))*weight
  end
  for _,d in ipairs(duals) do
   local upper=raw+d.constant+d.suffix[index]
   for key,slope in pairs(d.slopes) do upper=upper+slope*(currentRating[key] or 0) end
   bound=math.min(bound,upper)
  end
  -- We only need one optimal set, not every set with the same score.
  -- Equal upper bounds cannot improve the best result already found.
  if best and bound<=bestScore then return end
  if index>#order then
   local value=score(partial,caps,scale,profile.priority)
   if value>bestScore then bestScore=value; best=copy(partial) end
   return
  end
  local slot=order[index]
  for _,item in ipairs(candidates[slot]) do
   local id=item.link:match('item:(%d+)')
   local legal=not used[item.id] and not (item.unique and unique[id])
   if slot==17 and partial[16] and partial[16].loc=='INVTYPE_2HWEAPON' then legal=false end
   -- Interchangeable ring and trinket slots have identical scores; only
   -- enumerate one ordering of a pair (and put a lone item in the first).
   if slot==12 or slot==14 then local first=partial[slot-1]; if not first or item.id<=first.id then legal=false end end
   if legal then
    partial[slot]=item; used[item.id]=true
    if item.unique then unique[id]=true end
    for key in pairs(enabled) do currentRating[key]=(currentRating[key] or 0)+contribution(item,key) end
    search(index+1,raw+item.score)
    for key in pairs(enabled) do currentRating[key]=currentRating[key]-contribution(item,key) end
    if item.unique then unique[id]=nil end
    used[item.id]=nil; partial[slot]=nil
   end
  end
  search(index+1,raw) -- empty slot is a valid candidate
 end
 if not dpSuccess then search(1,0) end
 set=best or {}

 local final,totals=score(set,caps,scale,profile.priority)
 for slot=1,18 do
  local item=set[slot]
  if item then
   local key=itemKey(item.link)
   if key then
    local entries=bestSetLinks[key]
    if not entries then entries={}; bestSetLinks[key]=entries end
    local entry
    for _,existing in ipairs(entries) do if existing.class==class and existing.name==name then entry=existing; break end end
    if not entry then entry={class=class,name=name,scale=displayName,slots={}}; table.insert(entries,entry) end
    table.insert(entry.slots,slots[slot])
   end
  end
 end
 local rows={}
 for i=1,18 do if slots[i] then
  local item=set[i]
  rows[#rows+1]={slot=slots[i],targetSlot=i,link=item and item.link,where=item and item.where,sourceSlot=item and item.sourceSlot,bag=item and item.bag,bagSlot=item and item.bagSlot,idealEnchant=item and item.idealEnchant,enchantProc=item and item.enchantProc,idealEnchantStats=item and copy(item.idealEnchantStats or {}),idealGems=item and copy(item.idealGems or {})}
 end end
 return {class=class,name=name,displayName=displayName,delta=final-original,items=rows,
         bankOpen=bank and true or false,bankCached=(not bank and cachedBankValid),bagCount=bagFound,bankCount=bankFound,
         skipped=skipped,uncached=uncached,scanErrors=scanErrors,bankSlots=bankSlots,bankBags=bankBags,caps=copy(caps),totals=totals,nodes=nodes,dominated=removed,optimal=true}

end
-- Run every checked template, not merely the template currently selected for editing.
function WeightsWatcher.CancelBestSetSearch(reason)
 bestSetLinks={}; WeightsWatcher.bestSetResults={}; WeightsWatcher.searchStatus=reason or 'Search cancelled. Recalculate.'
end
function WeightsWatcher.BestSet()
 local templates={}
 for _,class in ipairs(ww_charVars.activeWeights or {}) do
  for _,name in ipairs(ww_charVars.activeWeights[class] or {}) do
   local base=ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
   if base then templates[#templates+1]={class=class,name=name,base=base} end
  end
 end
 if #templates==0 then WeightsWatcher.bestSetResults={}; WeightsWatcher.searchStatus='No active weight templates. Enable one in Weights.'; if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end; return end
 bestSetLinks={}; WeightsWatcher.bestSetResults={}; WeightsWatcher.searchStatus='Searching complete sets…'
 local job=coroutine.create(function()
  for i,t in ipairs(templates) do
   WeightsWatcher.searchLabel='Searching '..t.name..' ('..i..'/'..#templates..')'
   WeightsWatcher.searchStatus=WeightsWatcher.searchLabel..': scanning items...'
   local result=calculateBestSet(t.class,t.name,t.base)
   WeightsWatcher.bestSetResults[#WeightsWatcher.bestSetResults+1]=result
  end
  WeightsWatcher.searchStatus=nil; WeightsWatcher.searchLabel=nil
 end)
 local function step()
  local ok,nodes=coroutine.resume(job)
  if not ok then WeightsWatcher.searchStatus='Search failed: '..tostring(nodes); return true end
  if coroutine.status(job)=='dead' then return true end
  WeightsWatcher.searchStatus=(WeightsWatcher.searchLabel or 'Searching')..': '..tostring(nodes or 0)..' search steps checked'
  return false,nodes
 end
 if WeightsWatcher.ScheduleBestSetSearch then
  WeightsWatcher.ScheduleBestSetSearch(step)
 else
  local done=false; while not done do done=step() end
 end
 if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end
end

function WeightsWatcher.CaptureSearchDiagnostic()
 local report={formatVersion=1,characterClass=WeightsWatcher.playerClass,level=UnitLevel('player'),professions=WeightsWatcher.GetProfessionFlags and WeightsWatcher.GetProfessionFlags() or {},searchStatus=WeightsWatcher.searchStatus,templates={}}
 if GetBuildInfo then local version,build,date,interface=GetBuildInfo(); report.client={version=version,build=build,interface=interface} end
 if GetLocale then report.locale=GetLocale() end
 for _,class in ipairs(ww_charVars.activeWeights or {}) do
  for _,name in ipairs(ww_charVars.activeWeights[class] or {}) do
   local scale=ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
   if scale then report.templates[#report.templates+1]=calculateBestSet(class,name,scale,true) end
  end
 end
 if #report.templates==0 then output('No active weight templates; enable one before capturing.'); return end
 settings().diagnostic=report
 output('Diagnostic captured for '..#report.templates..' templates. Type /reload to save it.')
 output('Upload this character’s WTF/Account/<account>/<realm>/<character>/SavedVariables/WeightsWatcher.lua file.')
end
function WeightsWatcher.SetCommand(msg)
 local cmd,arg,value=msg:match('^(%S+)%s*(%S*)%s*(%S*)')
 if cmd=='diagnose' then WeightsWatcher.CaptureSearchDiagnostic(); return true end
 if cmd=='bestset' then WeightsWatcher.BestSet(); return true end
 if cmd=='sets' then if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end; return true end
 if cmd=='setcompare' then if arg=='on' then settings().enabled=true elseif arg=='off' then settings().enabled=false end; output('Tooltip set comparison '..(settings().enabled and 'on' or 'off')..'. Use /ww setcompare on|off'); return true end
 if cmd=='caps' or cmd=='cappriority' then
  local class,name=WeightsWatcher.GetSelectedScale()
  if not name then output('Select or enable a weight template first.'); return true end
  local profile=WeightsWatcher.SetProfile(class,name)
  if cmd=='cappriority' then
   local n=tonumber(arg); if n and n>=0 then profile.priority=n end
   output(name..' below-target penalty multiplier: '..(profile.priority or 0)..'. Use /ww cappriority <number>.'); return true
  end
  output('Targets for '..name..'. Select another template in the Rating targets panel.')
  local caps=profile.caps
  if arg~='' then local n=tonumber(value); if caps[arg] and n and n>=0 then caps[arg]=n; output(arg..' target set to '..n..' gear rating.') else output('Use /ww caps hit|spellhit|rangedhit|expertise|arp|defense <rating>; 0 disables.') end end
  for k,v in pairs(caps) do output(k..' = '..v) end
  output('Targets are gear-only rating budgets; adjust for talents, buffs and your build.'); return true
 end
 return false
end
