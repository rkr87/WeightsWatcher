local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local Client = ClientState
local statNames = { hit = 'hit rating', spellhit = 'spell hit rating', rangedhit = 'ranged hit rating', expertise = 'expertise rating', arp = 'armor penetration rating', defense = 'defense rating' }
local function copy(values)
 local result = {}; for key, value in pairs(values or {}) do result[key] = value end; return result
end
local function gemOptions()
 local settings=SettingsRepository.GetOptions() or {}
 return settings.gems or {}
end
function WeightsWatcher.CanAddBlacksmithSocket()
 return Client.GetCharacterLevel and Client.GetCharacterLevel()>=70
  and WeightsWatcher.HasProfessionAtSkill
  and WeightsWatcher.HasProfessionAtSkill('Blacksmithing',400) or false
end

local function addIdealStats(target, source)
 for key,value in pairs(source or {}) do if type(value)=='number' then
  local name=ww_englishStats[key] or key; target[name]=(target[name] or 0)+value
 end end
end
local function normalizedWeightDivisor(scale)
 local settings=SettingsRepository.GetOptions() or {}
 if not (settings.tooltip and settings.tooltip.normalizeWeights) then return 1 end
 local total=0; for _,value in pairs(scale or {}) do if type(value)=='number' then total=total+math.abs(value) end end
 return total>0 and total or 1
end
local function weightedStatLines(stats,scale)
 local lines,divisor={},normalizedWeightDivisor(scale)
 for stat,value in pairs(stats or {}) do if type(value)=='number' and value~=0 then
  local score=WeightsWatcher.getWeight(ww_englishStats[stat] or stat,value,scale)/divisor
  lines[#lines+1]={stat=ww_englishStats[stat] or stat,value=value,score=score}
 end end
 table.sort(lines,function(a,b) return a.stat<b.stat end)
 return lines
end
local function gemBreakdown(labels,scale,socketBonusStats)
 local result={}
 for index,gemID in ipairs(labels or {}) do
  local gem=GemCatalog.GetInfo(gemID)
  if gem and gem.info then result[#result+1]={index=index,id=gemID,stats=weightedStatLines(gem.info[2],scale)} end
 end
 if socketBonusStats then
  local lines=weightedStatLines(socketBonusStats,scale)
  if #lines>0 then result[#result+1]={name=Localise('results.breakdown.socket-bonus'),stats=lines} end
 end
 return result
end
local function bestGemVariant(group,scale)
 local best,bestScore
 for _,gem in ipairs(group or {}) do
  local value=0
  for key,amount in pairs(gem[2] or {}) do value=value+WeightsWatcher.getWeight(ww_englishStats[key] or key,amount,scale) end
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
 local choices={{stats={},score=0,id=nil,matched=false}}
 local catalog=GemCatalog.GetCatalog()
 if not catalog then return choices end
 local options=gemOptions()
 local qualityLimit=options.qualityLimit or 7
 local firstTier=qualityLimit==0 and GemCatalog.GetMaximumTier() or qualityLimit
 local lastTier=qualityLimit==0 and firstTier or 1
 local bySignature={}
 for source,types in pairs(catalog) do
  if options.sources and options.sources[source] then
   for gemType,qualities in pairs(types) do
    if options.types and (options.types[gemType] or gemType=='Jewelcrafter-Only') and (gemType~='Jewelcrafter-Only' or (WeightsWatcher.HasProfession and WeightsWatcher.HasProfession('Jewelcrafting'))) then
     for quality=firstTier,lastTier,-1 do
      for gemID,gemInfo in pairs(qualities[quality] or {}) do
       local color=gemInfo[1]
       local matches=not extraSocket and socketColor and WeightsWatcher.matchesSocket(color,socketColor) or false
       local eligible
       if extraSocket then eligible=color~='meta'
       elseif socketColor=='meta' then eligible=matches
       else eligible=color~='meta' and (matches or allowMismatch) end
       if eligible then
        local stats={}; addIdealStats(stats,gemInfo[2])
        local gemScore=WeightsWatcher.calculateWeight({normalStats={}},{socketBonusActive=false,gemStats={{gemInfo}}},scale)
        local signature=capSignature(stats,capNames)..(matches and '|M' or '|X')
        local id=tonumber(gemID) or gemID
        local old=bySignature[signature]
        if not old or gemScore>old.score or (gemScore==old.score and id<old.id) then
         bySignature[signature]={stats=stats,score=gemScore,id=id,gemInfo=gemInfo,matched=matches}
        end
       end
      end
     end
    end
   end
  end
 end
 for _,option in pairs(bySignature) do choices[#choices+1]=option end
 table.sort(choices,function(a,b) if a.score~=b.score then return a.score>b.score end; return (a.id or 0)<(b.id or 0) end)
 return choices
end
local function idealGemLoadouts(info,scale,caps,bonusSockets)
 local socketNames=info.sockets or {}
 local capNames=cappedStatNames(caps)
 local gemSettings=gemOptions()
 local allowMismatch=gemSettings.breakSocketColors or not gemSettings.neverBreakSocketColors
 local states={{stats={},score=0,labels={},allMatched=true}}
 local function applySocketOptions(options,isRealSocket)
  local nextStates,positions={},{}
  for _,state in ipairs(states) do for _,option in ipairs(options) do
   local stats=copy(state.stats); addIdealStats(stats,option.stats)
   local labels=copy(state.labels); if option.id then labels[#labels+1]=option.id end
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
  if #nextStates > SET_GEM_LOADOUT_STATE_LIMIT then error('gem-loadout-too-complex', 0) end
  states=nextStates
 end
 for _,socket in ipairs(socketNames) do
  local color=ww_englishSocketColors[socket] or socket
  applySocketOptions(allConfiguredGemOptions(color,scale,capNames,allowMismatch,false),true)
 end
 local extraSockets=bonusSockets or 0
 for i=1,extraSockets do
  applySocketOptions(allConfiguredGemOptions(nil,scale,capNames,true,true),false)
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
  result[#result+1]={stats=stats,score=state.score+(active and bonusScore or 0),labels=state.labels,socketBonusActive=active,bonusGemSlots=extraSockets}
 end
 return result
end
local function rankedEnchantAlternatives(link,choices,scale)
 local _,currentID=(link or ''):match('item:(%d+):(%d+)')
 local result,seen={},{}
 local function matchesApplied(choice)
  if not currentID or currentID=='0' then return false end
  if choice.enchantID and tostring(choice.enchantID)==currentID then return true end
  -- Proc effects are sometimes unobservable in the item tooltip; don't infer
  -- an applied proc from missing stats unless its enchant ID matches exactly.
  if choice.proc then return false end
  return WeightsWatcher.IsIdealEnchantApplied and WeightsWatcher.IsIdealEnchantApplied(link,choice.stats,choice.proc,choice.name) or false
 end
 local current
 if currentID and currentID~='0' then
  for _,choice in ipairs(choices or {}) do
   if matchesApplied(choice) and (not current or (choice.score or 0)>(current.score or 0)) then
    current=copy(choice); current.applied=true
   end
  end
  if not current then
   local score=0
   if WeightsWatcher.EnchantWeight then local ok,value=pcall(WeightsWatcher.EnchantWeight,link,scale); if ok and type(value)=='number' then score=value end end
   current={name=Localise('enhancement.current'),score=score,stats={},reasons={},applied=true}
  end
  result[#result+1]=current
 end
 if current then seen[tostring(current.enchantID or current.name or currentID)]=true end
 local function professionOnly(choice)
  local codes=choice.reasonCodes or {}
  if #codes==0 then return false end
  for _,code in ipairs(codes) do if code~='profession' and code~='profession-skill' then return false end end
  return true
 end
 local better={}
 for _,choice in ipairs(choices or {}) do
  local key=tostring(choice.enchantID or choice.name or '')
  if not seen[key] and not matchesApplied(choice) and (choice.score or 0)>0
    and (#(choice.reasons or {})==0 or professionOnly(choice)) then
   better[#better+1]=copy(choice); seen[key]=true
  end
 end
 table.sort(better,function(a,b) if a.score~=b.score then return a.score>b.score end return a.name<b.name end)
 for i=1,math.min(5,#better) do result[#result+1]=better[i] end
 table.sort(result,function(a,b) if a.score~=b.score then return a.score>b.score end if a.applied~=b.applied then return a.applied end return (a.name or '')<(b.name or '') end)
 return result
end
function WeightsWatcher.IdealizedItemVariants(link,class,scale,loc,slot,subtype,itemLevel,itemQuality,caps)
 local baseLink=WeightsWatcher.BareItemLink(link); if not baseLink then return nil end
 local info=ItemReadModel.GetBareItemInfo(baseLink)
 if not info then return nil end
 local savedOptions=SettingsRepository.GetOptions() or {}
 local gemSettings=savedOptions.gems or {}
 local characterLevel=Client.GetCharacterLevel and Client.GetCharacterLevel()
 local bonusChoices=WeightsWatcher.IdealBonusChoices and WeightsWatcher.IdealBonusChoices(slot,itemLevel,characterLevel) or {}
 local bonusGemSlots=0
 for _,bonus in ipairs(bonusChoices) do bonusGemSlots=bonusGemSlots+(bonus.bonusGemSlots or 0) end
 local idealBonusEnhancement=bonusChoices[1] and bonusChoices[1].name or nil
 if (slot==9 or slot==10) and WeightsWatcher.CanAddBlacksmithSocket() then bonusGemSlots=bonusGemSlots+1 end
 local baseStats={}; addIdealStats(baseStats,info.normalStats)
 local baseScore=0
 local gemLoadouts
 if GemCatalog.GetCatalog() and WeightsWatcher.calculateWeight and type(savedOptions.gems)=='table' then
  baseScore=WeightsWatcher.calculateWeight(info,{socketBonusActive=false,gemStats={}},scale)
  gemLoadouts=idealGemLoadouts(info,scale,caps,bonusGemSlots)
 else
  local ideal=ItemReadModel.GetIdealItemState(class, scale.name, baseLink)
  if not ideal then return nil end
  local gemStats={}; local labels={}
  for _,group in ipairs(ideal.gemStats or {}) do
   local gem=bestGemVariant(group,scale)
   if gem then addIdealStats(gemStats,gem[2]); labels[#labels+1]=gem[3] end
  end
  if ideal.socketBonusActive then addIdealStats(gemStats,info.socketBonusStat) end
  local extraSockets=bonusGemSlots
  local extraGem,extraScore
  if extraSockets>0 and ideal.bestGems and ideal.bestGems.overall then
   local gemData=WeightsWatcher.getGemStats({ideal.bestGems.overall})
   extraGem=gemData and gemData[1] and bestGemVariant(gemData[1],scale)
   if extraGem then extraScore=(ideal.bestGems.overallScore or 0)*extraSockets; addIdealStats(gemStats,extraGem[2]); labels[#labels+1]=extraGem[3] end
  end
  gemLoadouts={{stats=gemStats,score=(ideal.score or baseScore)-baseScore+(extraScore or 0),labels=labels,socketBonusActive=ideal.socketBonusActive}}
 end
 local enchantTooltipChoices=WeightsWatcher.IdealEnchantTooltipChoices and WeightsWatcher.IdealEnchantTooltipChoices(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel) or {}
 local enchantAlternatives=rankedEnchantAlternatives(link,enchantTooltipChoices,scale)
 local choices=WeightsWatcher.IdealEnchantChoices and WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 if not choices then
  local enchant,enchantScore
  if WeightsWatcher.BestIdealEnchant then enchant,enchantScore=WeightsWatcher.BestIdealEnchant(slot,loc,scale,subtype,itemLevel,itemQuality,Client.GetCharacterLevel()) end
  choices={{name=enchant and enchant.name or Localise('results.no-enchant'),stats=enchant and enchant.stats or {},proc=enchant and enchant.proc,score=enchantScore or 0}}
 end
 local variants={}
 for _,gems in ipairs(gemLoadouts) do for _,enchant in ipairs(choices) do
  local stats=copy(baseStats); addIdealStats(stats,gems.stats); addIdealStats(stats,enchant.stats)
  if #variants >= SET_ITEM_VARIANT_LIMIT then error('set-item-variants-too-complex', 0) end
  variants[#variants+1]={link=link,score=baseScore+(gems.score or 0)+(enchant.score or 0),stats=stats,loc=loc,
   idealEnchant=enchant.name or Localise('results.no-enchant'),enchantProc=enchant.proc,
   idealEnchantStats=copy(enchant.stats or {}),idealEnchantTooltipChoices=enchantTooltipChoices,idealEnchantAlternatives=copy(enchantAlternatives),idealGems=copy(gems.labels or {}),
   scoreBreakdown={item=weightedStatLines(info.normalStats,scale),enchant={name=enchant.name or Localise('results.no-enchant'),stats=weightedStatLines(enchant.stats,scale)},gems=gemBreakdown(gems.labels,scale,gems.socketBonusActive and info.socketBonusStat or nil)},
   gemSlotCount=#(info.sockets or {}),bonusGemSlots=bonusGemSlots,idealBonusEnhancement=idealBonusEnhancement,
   socketBonusActive=gems.socketBonusActive and true or false}
 end end
 return variants
end
