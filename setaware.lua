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
local function settings()
 if not ww_setOptions then ww_setOptions = {} end
 return ww_setOptions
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
local function calculateBestSet(class,name,base)
 local displayName=(class==WeightsWatcher.playerClass and name or class..' / '..name)
 local scale=namedScale(base,name); local profile=WeightsWatcher.SetProfile(class,name); local caps=profile.caps; local set=equipped(class,scale); local candidates={}; local serial=0; local skipped=0; local bagFound=0; local bankFound=0
 local function add(link,location,slot,bag,bagSlot)
  if not link then return end
  local _,_,_,_,minlevel,itemType,subtype,_,loc=GetItemInfo(link)
  if not loc then skipped=skipped+1; return end
  local possible=equipSlots[loc]; if not possible then return end
  if not slot and itemType=='Weapon' and not weaponSkills[subtype] then skipped=skipped+1; return end
  if not slot and not canUse(link,loc,subtype,minlevel) then skipped=skipped+1; return end
  local item=itemData(link,class,scale); if not item then skipped=skipped+1; return end
  serial=serial+1; item.id=serial; item.loc=loc; item.where=location; item.sourceSlot=slot; item.bag=bag; item.bagSlot=bagSlot; item.unique=uniqueInfo(link)
  if slot then set[slot]=item end
  for _,s in ipairs(possible) do
   -- Off-hand weapons only when Dual Wield is actually known. Avoid Titan's Grip.
   local allowed=true
   if s==17 and (loc=='INVTYPE_WEAPON' or loc=='INVTYPE_WEAPONOFFHAND') then
    allowed=IsSpellKnown and IsSpellKnown(674) or false
   end
   if allowed then candidates[s]=candidates[s] or {}; table.insert(candidates[s],item) end
  end
 end
 for slot in pairs(slots) do local link=GetInventoryItemLink('player',slot); if link then add(link,'equipped',slot) end end
 local bank=BankFrame and BankFrame:IsShown()
 for bag=-1,11 do if (bag>=0 and bag<=4) or (bank and (bag==-1 or bag>=5)) then
  local ok,count=pcall(GetContainerNumSlots,bag); if ok and count then for s=1,count do local link=GetContainerItemLink(bag,s); if link then if bag==-1 or bag>=5 then bankFound=bankFound+1 else bagFound=bagFound+1 end; add(link,bag==-1 and ('bank slot '..s) or ('bag '..bag..' slot '..s),nil,bag,s) end end end
 end end
 local original=score(set,caps,scale,profile.priority)
 -- Coordinate ascent over singles and ring/trinket/weapon pairs. Bounded search, not a proof of optimality.
 local groups={{1},{2},{3},{5},{6},{7},{8},{9},{10},{11,12},{13,14},{15},{16,17},{18}}
 for pass=1,8 do
  local changed=false
  for _,g in ipairs(groups) do
   local bestScore=score(set,caps,scale,profile.priority); local best=nil
   local a=candidates[g[1]] or {}; local b=g[2] and (candidates[g[2]] or {}) or {}
   local function try(t) if valid(t) then local n=score(t,caps,scale,profile.priority); if n>bestScore+0.00001 then bestScore=n; best=t end end end
   for _,it in ipairs(a) do try(placement(set,it,g[1],it.loc)) end
   if g[2] then
    for _,it in ipairs(b) do try(placement(set,it,g[2],it.loc)) end
    -- Prevent quadratic stalls in very large banks; singles remain fully considered.
    if #a*#b<=10000 then for _,x in ipairs(a) do for _,y in ipairs(b) do if x.id~=y.id and not (g[1]==16 and x.loc=='INVTYPE_2HWEAPON') then local t=placement(set,x,g[1],x.loc); t=placement(t,y,g[2],y.loc); try(t) end end end else skipped=skipped+1 end
   end
   if best then set=best; changed=true end
  end
  if not changed then break end
 end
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
  rows[#rows+1]={slot=slots[i],targetSlot=i,link=item and item.link,where=item and item.where,sourceSlot=item and item.sourceSlot,bag=item and item.bag,bagSlot=item and item.bagSlot}
 end end
 return {class=class,name=name,displayName=displayName,delta=final-original,items=rows,
         bankOpen=bank and true or false,bagCount=bagFound,bankCount=bankFound,
         skipped=skipped,caps=copy(caps),totals=totals}

end
-- Run every checked template, not merely the template currently selected for editing.
function WeightsWatcher.BestSet()
 bestSetLinks={}
 local results={}
 for _,class in ipairs(ww_charVars.activeWeights or {}) do
  local names=ww_charVars.activeWeights[class] or {}
  for _,name in ipairs(names) do
   local base=ww_vars.weightsList[class] and ww_vars.weightsList[class][name]
   if base then results[#results+1]=calculateBestSet(class,name,base) end
  end
 end
 WeightsWatcher.bestSetResults=results
 if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end
 if #results==0 then output('Enable at least one weight template first.') end
end
function WeightsWatcher.SetCommand(msg)
 local cmd,arg,value=msg:match('^(%S+)%s*(%S*)%s*(%S*)')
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
