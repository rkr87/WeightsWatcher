local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate or _G
setfenv(1, ns)

-- Experimental whole-set evaluation for the 3.3.5 client.
-- Caps are gear-rating budgets, not character-sheet caps.
local maxSearchNodes = SET_SEARCH_NODE_LIMIT
local maxCandidatesPerSlot = SET_SEARCH_CANDIDATE_LIMIT
local yieldInterval = SET_SEARCH_YIELD_INTERVAL
local function weightScales() return SettingsRepository.GetWeightScales() end
local function activeWeights() return SettingsRepository.GetActiveWeights() end
local function normalizeWeights()
 local settings=SettingsRepository.GetOptions() or {}
 return settings.tooltip and settings.tooltip.normalizeWeights==true or false
end
local statNames = { hit = 'hit rating', spellhit = 'spell hit rating', rangedhit = 'ranged hit rating', expertise = 'expertise rating', arp = 'armor penetration rating', defense = 'defense rating' }
local slots = { [1]='slot.head', [2]='slot.neck', [3]='slot.shoulder', [5]='slot.chest', [6]='slot.waist', [7]='slot.legs', [8]='slot.feet', [9]='slot.wrist', [10]='slot.hands', [11]='slot.finger1', [12]='slot.finger2', [13]='slot.trinket1', [14]='slot.trinket2', [15]='slot.back', [16]='slot.main-hand', [17]='slot.off-hand', [18]='slot.ranged' }
local function slotName(slot) return Localise(slots[slot]) end
local equipSlots = { INVTYPE_HEAD={1}, INVTYPE_NECK={2}, INVTYPE_SHOULDER={3}, INVTYPE_CHEST={5}, INVTYPE_ROBE={5}, INVTYPE_WAIST={6}, INVTYPE_LEGS={7}, INVTYPE_FEET={8}, INVTYPE_WRIST={9}, INVTYPE_HAND={10}, INVTYPE_FINGER={11,12}, INVTYPE_TRINKET={13,14}, INVTYPE_CLOAK={15}, INVTYPE_WEAPON={16,17}, INVTYPE_WEAPONMAINHAND={16}, INVTYPE_WEAPONOFFHAND={17}, INVTYPE_2HWEAPON={16}, INVTYPE_SHIELD={17}, INVTYPE_HOLDABLE={17}, INVTYPE_RANGED={18}, INVTYPE_RANGEDRIGHT={18}, INVTYPE_THROWN={18}, INVTYPE_RELIC={18} }
local Client = ClientState
function WeightsWatcher.IsBankAccessible() return Client.IsBankAccessible() end
function WeightsWatcher.GetStoredItemLink(bag, slot) return Client.GetStoredItemLink(bag, slot) end
function WeightsWatcher.CacheBankItems() return Client.CacheBankItems() end
function WeightsWatcher.GetSetOptions()
 return SettingsRepository.GetSetOptions()
end
-- Existing shared settings are copied into each template the first time it is used.
function WeightsWatcher.SetProfile(class, name)
 return SettingsRepository.GetOrCreateProfile(class, name)
end
local function bare(link)
 local item, id, enchant, g1,g2,g3,g4,suffix,unique,level = strsplit(':', link)
 if not level then return nil end
 level = strsplit('|', level)
 return strjoin(':','item',id,'0:0:0:0:0',suffix,unique,level)
end
WeightsWatcher.BareItemLink = bare
local function score(set, caps, scale, priority)
 return Domain.ScoreSet(set, caps, scale, priority, normalizeWeights())
end

local function equipped(class,scale,includeEnchant)
 local set={}; for slot in pairs(slots) do local link=Client.GetInventoryItemLink('player',slot); if link then set[slot]=WeightsWatcher.ScoreItem(link,class,scale,includeEnchant) end end; return set
end
local function copy(t) local x={}; for k,v in pairs(t) do x[k]=v end; return x end
local function placement(set, item, slot, loc)
 local t=copy(set); t[slot]=item
 if slot==16 and loc=='INVTYPE_2HWEAPON' then t[17]=nil end
 if slot==17 and t[16] then local _,_,_,_,_,_,_,_,mainloc=Client.GetItemInfo(t[16].link); if mainloc=='INVTYPE_2HWEAPON' then t[16]=nil end end
 return t
end
local function activeScale()
 local class=WeightsWatcher.playerClass
 local selected=WeightsWatcher.GetSetOptions().selectedScale
 if selected and weightScales()[class] and weightScales()[class][selected] then return class,selected,weightScales()[class][selected] end
 local list=activeWeights()[class]
 if list then for _,name in ipairs(list) do if weightScales()[class] and weightScales()[class][name] then return class,name,weightScales()[class][name] end end end
end
function WeightsWatcher.SetSelectedScale(name)
 local class=WeightsWatcher.playerClass
 if weightScales()[class] and weightScales()[class][name] then WeightsWatcher.GetSetOptions().selectedScale=name; return true end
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
function WeightsWatcher.SetSwapDeltas(link,class,name,requestedSlots,includeEnchant,integerWarnings)
 if not WeightsWatcher.GetSetOptions().enabled then return end
 local _,_,_,_,_,_,_,_,loc=Client.GetItemInfo(link); if not equipSlots[loc] then return end
 local baseScale=weightScales()[class] and weightScales()[class][name]; if not baseScale then return end
 local scale=namedScale(baseScale,name); local old=equipped(class,scale,includeEnchant); local profile=WeightsWatcher.SetProfile(class,name); local caps=profile.caps
 local oldScore,oldTotals=score(old,caps,scale,profile.priority); local candidate=WeightsWatcher.ScoreItem(link,class,scale,includeEnchant); if not candidate then return end
 local deltas,warnings={},{}
 for _,slot in ipairs(requestedSlots) do
  local new=placement(old,candidate,slot,loc); local newScore,totals=score(new,caps,scale,profile.priority)
  table.insert(deltas,newScore-oldScore)
  for key,cap in pairs(caps) do if cap>0 and (oldTotals[key] or 0)>=cap and (totals[key] or 0)<cap then
   local format=integerWarnings and '%.0f' or '%.2f'
   table.insert(warnings,Localise('set.target.warning',{stat=key,actual=string.format(format,totals[key] or 0),target=string.format(format,cap)}))
  end end
 end
 return deltas,warnings
end
local function canUse(link,loc,subtype,minlevel)
 local allowed=Domain.CanEquipItem(WeightsWatcher.playerClass,Client.GetCharacterLevel(),loc,subtype,minlevel)
 return allowed and Client.CanUseClassRestrictedItem(link)
end

local function uniqueInfo(link) return Client.IsUniqueItem(link) end
local function valid(set)
 local seen, unique={},{}
 for _,item in pairs(set) do if item then
  if seen[item.id] then return false end; seen[item.id]=true
  local id=item.link:match('item:(%d+)')
  if item.unique then if unique[id] then return false end; unique[id]=true end
 end end
 return true
end
function WeightsWatcher.ReportSetMessage(message)
 WeightsWatcher.Services.chat.PrintLocalMessage(Localise('set.command.output', { message = message }))
end
local function output(msg) WeightsWatcher.ReportSetMessage(msg) end
local bestSetLinks = nil
local function itemKey(link)
 return link and link:match('(item:[^|%]%s]+)')
end
function WeightsWatcher.GetFixedItemChoices(targetSlot)
 targetSlot=tonumber(targetSlot)
 if not slots[targetSlot] then return {} end
 local choices,seen={},{}
 local function add(link,where,bag,bagSlot)
  if not link then return end
  local key=itemKey(link)
  if not key or seen[key] then return end
  local _,_,quality,itemLevel,minLevel,itemType,subtype,_,loc=Client.GetItemInfo(link)
  local possible=loc and equipSlots[loc]
  local fits=false; for _,slot in ipairs(possible or {}) do if slot==targetSlot then fits=true end end
  if not fits or not Domain.CanEquipItem(WeightsWatcher.playerClass,Client.GetCharacterLevel(),loc,subtype,minLevel) or not Client.CanUseClassRestrictedItem(link) then return end
  seen[key]=true
  choices[#choices+1]={link=link,name=Client.GetItemName and Client.GetItemName(link) or (Client.GetItemInfo(link)),where=where,bag=bag,bagSlot=bagSlot,quality=quality,itemLevel=itemLevel}
 end
 for slot=1,18 do add(Client.GetInventoryItemLink('player',slot),'equipped',nil,nil) end
 for bag=0,4 do
  local count=Client.GetContainerNumSlots(bag) or 0
  for bagSlot=1,count do add(WeightsWatcher.GetStoredItemLink(bag,bagSlot),'bags',bag,bagSlot) end
 end
 if Client.IsBankAccessible() and WeightsWatcher.CacheBankItems then WeightsWatcher.CacheBankItems() end
 local bankItems=Client.GetBankCache()
 for _,item in ipairs(bankItems or {}) do add(item.link,'bank cache',item.bag,item.bagSlot) end
 table.sort(choices,function(a,b) return (a.name or '')<(b.name or '') end)
 return choices
end
function WeightsWatcher.BestSetTooltipEntries(link)
 return bestSetLinks and bestSetLinks[itemKey(link)] or {}
end
local function calculateBestSet(class,name,base,diagnosticOnly)
 local scale=namedScale(base,name); local savedProfile=WeightsWatcher.SetProfile(class,name); local profile={caps=copy(savedProfile.caps),priority=savedProfile.priority or 0}; local caps=profile.caps; local set={}; local candidates={}; local serial=0; local variantSerial=0; local skipped=0; local bagFound=0; local bankFound=0; local bankSlots=0; local bankBags=0; local uncached=0; local scanErrors=0
 local observed=diagnosticOnly and {} or nil
 local function add(link,location,slot,bag,bagSlot)
  if not link then return end
  local _,_,quality,itemLevel,minlevel,itemType,subtype,_,loc=Client.GetItemInfo(link)
  local record
  if observed then record={link=link,where=location,sourceSlot=slot,bag=bag,bagSlot=bagSlot,itemType=itemType,subtype=subtype,equipLoc=loc,minLevel=minlevel,itemLevel=itemLevel,quality=quality}; observed[#observed+1]=record end
  if not loc then skipped=skipped+1; if record then record.reason='item-info-unavailable' end; return end
  local possible=equipSlots[loc]; if not possible then if record then record.reason='unsupported-equipment-slot' end; return end
  if itemType=='Weapon' and not Domain.IsKnownWeaponSubtype(subtype) then skipped=skipped+1; if record then record.reason='unknown-weapon-subtype' end; return end
  if not canUse(link,loc,subtype,minlevel) then skipped=skipped+1; if record then record.reason='item-restriction' end; return end
  local variants=WeightsWatcher.IdealizedItemVariants(link,class,scale,loc,possible[1],subtype,itemLevel,quality,caps)
  if not variants or #variants==0 then skipped=skipped+1; if record then record.reason='item-data-unavailable' end; return end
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
   record.gemSlotCount=equippedChoice.gemSlotCount; record.bonusGemSlots=equippedChoice.bonusGemSlots
  end
  if slot then set[slot]=equippedChoice end
  for _,s in ipairs(possible) do
   -- Off-hand weapons only when Dual Wield is actually known. Avoid Titan's Grip.
   local allowed=true
   if s==17 and (loc=='INVTYPE_WEAPON' or loc=='INVTYPE_WEAPONOFFHAND') then
    allowed=Client.IsSpellKnown(674)
   end
   if allowed then
    candidates[s]=candidates[s] or {}
    for _,item in ipairs(kept) do
     candidates[s][#candidates[s]+1]=item
     if #candidates[s] > maxCandidatesPerSlot then error('set-candidate-space-too-complex', 0) end
    end
   end
  end
 end
 for slot=1,18 do if slots[slot] then local link=Client.GetInventoryItemLink('player',slot); if link then add(link,'equipped',slot) end end end
 local bank=WeightsWatcher.IsBankAccessible()
 local cachedBankItems,cachedBankSlots,cachedBankBags,cachedBankValid=Client.GetBankCache()
 -- The base bank has 28 slots in 3.3.5a; bags 5 through 11 are the
 -- seven purchased bank-bag containers. Never depend on bags being open.
 local function scanBag(bag,isBank)
  local ok,count=pcall(Client.GetContainerNumSlots,bag)
  if not ok or type(count)~='number' then
   scanErrors=scanErrors+1
   if isBank and bag==Client.GetBankContainerID() then count=28 else return end
  end
  if isBank and bag==Client.GetBankContainerID() and count<28 then count=28 end
  if isBank then bankSlots=bankSlots+count; if bag~=-1 and count>0 then bankBags=bankBags+1 end end
  for slot=1,count do
   local got,link=pcall(WeightsWatcher.GetStoredItemLink,bag,slot)
   if not got then scanErrors=scanErrors+1
   elseif link then
    if isBank then bankFound=bankFound+1 else bagFound=bagFound+1 end
    local place=bag==-1 and ('bank slot '..slot) or (isBank and ('bank bag '..(bag-4)..' slot '..slot) or ('bag '..bag..' slot '..slot))
    add(link,place,nil,bag,slot)
   elseif Client.GetContainerItemID then
    local success,id=pcall(Client.GetContainerItemID,bag,slot)
    if success and id then uncached=uncached+1; Client.GetItemInfo(id) end
   end
  end
 end
 for bag=0,4 do scanBag(bag,false) end
 if bank then
  if WeightsWatcher.CacheBankItems then WeightsWatcher.CacheBankItems() end
  scanBag(BANK_CONTAINER or -1,true)
  for bag=5,11 do scanBag(bag,true) end
 else
  local cachedBankItems, cachedBankSlots, cachedBankBags = Client.GetBankCache()
  bankSlots=cachedBankSlots; bankBags=cachedBankBags
  for _,cached in ipairs(cachedBankItems) do
   bankFound=bankFound+1
   add(cached.link,'cached '..cached.where,nil,cached.bag,cached.bagSlot)
  end
 end
 for fixedSlot,fixedLink in pairs(savedProfile.fixedItems or {}) do
  fixedSlot=tonumber(fixedSlot)
  if not slots[fixedSlot] or type(fixedLink)~='string' then error('fixed-item-not-eligible',0) end
  local key=itemKey(fixedLink)
  local exists=false
  for _,candidate in ipairs(candidates[fixedSlot] or {}) do if itemKey(candidate.link)==key then exists=true; break end end
  if not exists then add(fixedLink,'fixed item',nil,nil,nil) end
  local locked={}
  for _,candidate in ipairs(candidates[fixedSlot] or {}) do
   if itemKey(candidate.link)==key then
    local fixedCandidate=copy(candidate)
    fixedCandidate.fixed=true
    locked[#locked+1]=fixedCandidate
   end
  end
  if #locked==0 then error('fixed-item-not-eligible',0) end
  candidates[fixedSlot]=locked
 end
 -- Compare recommendations with the player's real equipped gear: actual gems,
 -- actual permanent enchants, and parsed use effects, not each item's highest
 -- raw-scoring hypothetical enchant variant.
 local originalSet={}
 for slot in pairs(slots) do
  local link=Client.GetInventoryItemLink('player',slot)
  if link then
   local ok,item=pcall(WeightsWatcher.ScoreItem,link,class,scale,true)
   if ok and item then originalSet[slot]=item end
  end
 end
 for slot,item in pairs(set) do if not originalSet[slot] then originalSet[slot]=item end end
 local original=score(originalSet,caps,scale,profile.priority)
 if diagnosticOnly then
  local mapping,items,equippedIDs={},{},{}
  for slot,list in pairs(candidates) do
   mapping[slot]={}
   for _,item in ipairs(list) do
    mapping[slot][#mapping[slot]+1]=item.variantID
    if not items[item.variantID] then
     items[item.variantID]={id=item.id,physicalID=item.id,variantID=item.variantID,link=item.link,score=item.score,stats=copy(item.stats),loc=item.loc,where=item.where,unique=item.unique,sourceSlot=item.sourceSlot,bag=item.bag,bagSlot=item.bagSlot,idealEnchant=item.idealEnchant,enchantProc=item.enchantProc,idealEnchantStats=copy(item.idealEnchantStats),idealGems=copy(item.idealGems),gemSlotCount=item.gemSlotCount,bonusGemSlots=item.bonusGemSlots,idealBonusEnhancement=item.idealBonusEnhancement}
    end
   end
  end
  for slot,item in pairs(set) do if item and item.variantID then equippedIDs[slot]=item.variantID end end
  local weights={}; for key,value in pairs(base) do if type(value)=='number' or type(value)=='boolean' then weights[key]=value elseif type(value)=='table' then weights[key]=copy(value) end end
  return {class=class,name=name,weights=weights,caps=copy(caps),priority=profile.priority,normalized=normalizeWeights() and true or false,
          originalScore=original,items=items,candidates=mapping,equipped=equippedIDs,observed=observed,bankOpen=bank and true or false,
          bagCount=bagFound,bankCount=bankFound,bankSlots=bankSlots,bankBags=bankBags,skipped=skipped,uncached=uncached,scanErrors=scanErrors}
 end
 local displayCandidates={}; for slot,list in pairs(candidates) do displayCandidates[slot]=copy(list) end
 local set,optimizerScore,nodes,removed=WeightsWatcher.OptimizeSet(candidates,caps,scale,profile.priority,normalizeWeights())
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
    if not entry then entry={class=class,name=name,slots={}}; table.insert(entries,entry) end
    table.insert(entry.slots,slotName(slot))
   end
  end
 end
 local topCandidatesBySlot={}
 for slot,list in pairs(displayCandidates) do
  local byItem={}
  for _,candidate in ipairs(list) do
   local key=itemKey(candidate.link)
   local old=byItem[key]
   if not old or (candidate.score or 0)>(old.score or 0) then byItem[key]=candidate end
  end
  local ranked={}; for _,candidate in pairs(byItem) do ranked[#ranked+1]=candidate end
  table.sort(ranked,function(a,b) if (a.score or 0)~=(b.score or 0) then return (a.score or 0)>(b.score or 0) end; return (a.link or '')<(b.link or '') end)
  topCandidatesBySlot[slot]={}
  for _,candidate in ipairs(ranked) do
   if (candidate.score or 0)>0 then
    topCandidatesBySlot[slot][#topCandidatesBySlot[slot]+1]={link=candidate.link,score=candidate.score or 0,quality=select(3,Client.GetItemInfo(candidate.link)),where=candidate.where}
    if #topCandidatesBySlot[slot]>=5 then break end
   end
  end
 end
 local rows={}
 for i=1,18 do if slots[i] then
  local item=set[i]
  local counterfactual={}; for slot,current in pairs(set) do counterfactual[slot]=current end
  counterfactual[i]=originalSet[i]
  local slotDelta=final-score(counterfactual,caps,scale,profile.priority)
  if item and originalSet[i] and itemKey(item.link)==itemKey(originalSet[i].link) then
   -- The same physical item with the same stat vector is not an upgrade just
   -- because the optimizer labels the equivalent applied enchant differently.
   local sameStats=true
   for key,value in pairs(item.stats or {}) do if (originalSet[i].stats or {})[key]~=value then sameStats=false; break end end
   if sameStats then for key,value in pairs(originalSet[i].stats or {}) do if (item.stats or {})[key]~=value then sameStats=false; break end end end
   if sameStats then slotDelta=0 end
  end
  local slotCandidates=copy(topCandidatesBySlot[i] or {})
  if item then
   local selectedKey=itemKey(item.link)
   for _,candidate in ipairs(slotCandidates) do if itemKey(candidate.link)==selectedKey then candidate.score=item.score or 0 end end
   table.sort(slotCandidates,function(a,b) if (a.score or 0)~=(b.score or 0) then return (a.score or 0)>(b.score or 0) end; return (a.link or '')<(b.link or '') end)
  end
  rows[#rows+1]={slot=slotName(i),targetSlot=i,link=item and item.link,fixed=(savedProfile.fixedItems and (savedProfile.fixedItems[i] or savedProfile.fixedItems[tostring(i)])) and true or false,where=item and item.where,sourceSlot=item and item.sourceSlot,bag=item and item.bag,bagSlot=item and item.bagSlot,idealEnchant=item and item.idealEnchant,enchantProc=item and item.enchantProc,idealEnchantStats=item and copy(item.idealEnchantStats or {}),idealEnchantTooltipChoices=item and copy(item.idealEnchantTooltipChoices or {}),idealEnchantAlternatives=item and copy(item.idealEnchantAlternatives or {}),idealGems=item and copy(item.idealGems or {}),gemSlotCount=item and item.gemSlotCount or 0,bonusGemSlots=item and item.bonusGemSlots or 0,score=item and item.score or 0,scoreBreakdown=item and copy(item.scoreBreakdown or {}),topCandidates=slotCandidates,scoreDelta=slotDelta}
 end end
 return {class=class,name=name,delta=final-original,totalScore=final,items=rows,
         bankOpen=bank and true or false,bankCached=(not bank and (function() local _,_,_,valid=Client.GetBankCache(); return valid end)()),bagCount=bagFound,bankCount=bankFound,
         skipped=skipped,uncached=uncached,scanErrors=scanErrors,bankSlots=bankSlots,bankBags=bankBags,caps=copy(caps),totals=totals,nodes=nodes,dominated=removed,optimal=true}

end
-- Run every checked template, not merely the template currently selected for editing.
function WeightsWatcher.CancelBestSetSearch(reason)
 bestSetLinks={}; WeightsWatcher.bestSetResults={}; WeightsWatcher.searchStatus=reason or Localise('set.search.cancelled')
end
function WeightsWatcher.BestSet()
 local templates={}
 for _,class in ipairs(activeWeights() or {}) do
  for _,name in ipairs(activeWeights()[class] or {}) do
   local base=weightScales()[class] and weightScales()[class][name]
   if base and WeightsWatcher.SetProfile(class,name).includeInSet~=false then templates[#templates+1]={class=class,name=name,base=base} end
  end
 end
 if #templates==0 then WeightsWatcher.bestSetResults={}; WeightsWatcher.searchStatus=Localise('set.search.no-templates'); if WeightsWatcher.ShowBestSetResults then WeightsWatcher.ShowBestSetResults() end; return end
 bestSetLinks={}; WeightsWatcher.bestSetResults={}; WeightsWatcher.searchErrorCode=nil; WeightsWatcher.searchStatus=Localise('set.search.running')
 local job=coroutine.create(function()
  for i,t in ipairs(templates) do
   WeightsWatcher.searchLabel=Localise('set.search.label',{profile=t.name,current=i,total=#templates})
   WeightsWatcher.searchStatus=Localise('set.search.scanning',{label=WeightsWatcher.searchLabel})
   local result=calculateBestSet(t.class,t.name,t.base)
   WeightsWatcher.bestSetResults[#WeightsWatcher.bestSetResults+1]=result
  end
  WeightsWatcher.searchStatus=nil; WeightsWatcher.searchLabel=nil
 end)
 local function step()
  local ok,nodes=coroutine.resume(job)
  if not ok then
   local code=tostring(nodes):match('([%w%-]+%-too%-complex)') or 'set-search-failed'
   WeightsWatcher.searchErrorCode=code
   WeightsWatcher.searchStatus=Localise(code=='set-search-too-complex' and 'set.search.too-complex' or 'set.search.failed',{code=code})
   WeightsWatcher.bestSetResults={}; bestSetLinks={}
   return true
  end
  if coroutine.status(job)=='dead' then return true end
  WeightsWatcher.searchStatus=Localise('set.search.progress',{label=WeightsWatcher.searchLabel or Localise('set.search.running'),count=tostring(nodes or 0)})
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
 local report={formatVersion=1,characterClass=WeightsWatcher.playerClass,level=Client.GetCharacterLevel(),professions=WeightsWatcher.GetProfessionFlags and WeightsWatcher.GetProfessionFlags() or {},searchStatus=WeightsWatcher.searchStatus,templates={}}
 report.client=Client.GetClientBuild()
 report.locale=Client.GetClientLocale()
 for _,class in ipairs(activeWeights() or {}) do
  for _,name in ipairs(activeWeights()[class] or {}) do
   local scale=weightScales()[class] and weightScales()[class][name]
   if scale and WeightsWatcher.SetProfile(class,name).includeInSet~=false then
    local ok, template = pcall(calculateBestSet,class,name,scale,true)
    if ok then report.templates[#report.templates+1]=template
    else report.error={code=tostring(template):match('([%w%-]+%-too%-complex)') or 'set-search-failed'}; break end
   end
  end
 end
 if report.error then WeightsWatcher.GetSetOptions().diagnostic=report; output(Localise('set.diagnostic.stopped',{code=report.error.code})); return end
 if #report.templates==0 then output(Localise('set.diagnostic.none')); return end
 WeightsWatcher.GetSetOptions().diagnostic=report
 output(Localise('set.diagnostic.captured',{count=#report.templates}))
 output(Localise('set.diagnostic.upload'))
end
