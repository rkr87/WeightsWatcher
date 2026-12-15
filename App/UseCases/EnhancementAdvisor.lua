local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local options = EnhancementCatalog.options or {}
local professionSpellIDs = EnhancementCatalog.professionSpellIDs or {}
function WeightsWatcher.HasProfession(profession)
 if not profession then return true end
 return ClientState.HasProfession(profession, professionSpellIDs[profession])
end
function WeightsWatcher.HasProfessionAtSkill(profession, minimumSkill)
 if not profession then return true end
 return ClientState.HasProfessionAtSkill(profession, professionSpellIDs[profession], minimumSkill)
end

local function tooltipOptions()
 local settings=SettingsRepository.GetOptions() or {}
 return settings.tooltip or {}
end

local statNames={'agility','armor','attack power','critical strike rating','defense rating','dodge rating','expertise rating','haste rating','hit rating','intellect','mp5','resilience rating','spell power','spirit','stamina','strength'}
local function optionName(option)
 local resolved
 if option.itemID then resolved=ClientState.GetItemName(option.itemID) end
 if not resolved and option.spellID then resolved=ClientState.GetSpellName(option.spellID) end
 return resolved or option.fallbackName or option.name or tostring(option.itemID or option.spellID or 'Unknown enhancement')
end
local function weightStats(stats,scale)
 local score=0
 for stat,value in pairs(stats) do
  if stat=='all stats' then
   for _,name in ipairs({'strength','agility','stamina','intellect','spirit'}) do score=score+(WeightsWatcher.getWeight(name,value,scale) or 0) end
  else score=score+(WeightsWatcher.getWeight(stat,value,scale) or 0) end
 end
 if tooltipOptions().normalizeWeights then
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
local standingNames={ [1]='Hated',[2]='Hostile',[3]='Unfriendly',[4]='Neutral',[5]='Friendly',[6]='Honored',[7]='Revered',[8]='Exalted' }
local standingIDs={Hated=1,Hostile=2,Unfriendly=3,Neutral=4,Friendly=5,Honored=6,Revered=7,Exalted=8}
local expansionNames={'Classic','Burning Crusade','Wrath of the Lich King'}
local function optionExpansion(option)
 return option.expansion or (option.legacy and 'Classic' or 'Wrath of the Lich King')
end
local function optionReasons(option,loc,itemLevel,itemQuality,characterLevel)
 local reasons,codes={},{}
 local function add(code,key,args)
  codes[#codes+1]=code
  reasons[#reasons+1]=Localise(key,args)
 end
 local heirloom=itemQuality==7 or itemQuality=='7'
 local classicHeirloom=heirloom and optionExpansion(option)=='Classic'
 if option.minItemLevel and not classicHeirloom and type(itemLevel)=='number' and itemLevel<option.minItemLevel then
  add('item-level','enhancement.reason.item-level',{level=option.minItemLevel})
 end
 if option.minCharacterLevel and type(characterLevel)=='number' and characterLevel<option.minCharacterLevel then
  add('character-level','enhancement.reason.character-level',{level=option.minCharacterLevel})
 end
 if option.profession and not WeightsWatcher.HasProfession(option.profession) then
  add('profession','enhancement.reason.profession',{profession=option.profession})
 end
 if option.minProfessionSkill and option.profession and WeightsWatcher.HasProfession(option.profession)
   and not WeightsWatcher.HasProfessionAtSkill(option.profession,option.minProfessionSkill) then
  add('profession-skill','enhancement.reason.profession-skill',{profession=option.profession,skill=option.minProfessionSkill})
 end
 local required=option.requiredRep
 if required then
  local actual=ClientState.GetReputationStanding and ClientState.GetReputationStanding(required.faction)
  local needed=type(required.standing)=='number' and required.standing or standingIDs[required.standing] or 8
  if type(actual)~='number' or actual<needed then
   add('reputation','enhancement.reason.reputation',{faction=required.faction,standing=standingNames[needed] or tostring(required.standing)})
  end
 end
 if optionExpansion(option)~='Classic' and (itemQuality==7 or itemQuality=='7') then
  add('heirloom','enhancement.reason.heirloom')
 end
 if option.twoHanded and loc~='INVTYPE_2HWEAPON' then add('two-handed','enhancement.reason.two-handed') end
 return reasons,codes
end
local function scoreOption(option,scale)
 return weightStats(option.stats or {},scale)
end
function WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 local choices={{name=Localise('results.no-enchant'),stats={},score=0}}
 local key=enchantSlotKey(slot,loc)
 for _,option in ipairs(options[key] or {}) do
  local reasons=optionReasons(option,loc,itemLevel,itemQuality,characterLevel)
  if #reasons==0 then
   choices[#choices+1]={name=optionName(option),stats=option.stats or {},proc=option.proc,score=scoreOption(option,scale),twoHanded=option.twoHanded,itemID=option.itemID,spellID=option.spellID,enchantID=option.enchantID,expansion=optionExpansion(option)}
  end
 end
 return choices
end
function WeightsWatcher.IdealEnchantTooltipChoices(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 local key=enchantSlotKey(slot,loc); local result={}
 for _,option in ipairs(options[key] or {}) do
  local classicHeirloom=(itemQuality==7 or itemQuality=='7') and optionExpansion(option)=='Classic'
  local levelOK=classicHeirloom or not option.minItemLevel or type(itemLevel)~='number' or itemLevel>=option.minItemLevel
  local characterLevelOK=not option.minCharacterLevel or type(characterLevel)~='number' or characterLevel>=option.minCharacterLevel
  local heirloomBlocked=optionExpansion(option)~='Classic' and (itemQuality==7 or itemQuality=='7')
  local weaponBlocked=option.twoHanded and loc~='INVTYPE_2HWEAPON'
  if levelOK and characterLevelOK and not heirloomBlocked and not weaponBlocked then
   local reasons,reasonCodes=optionReasons(option,loc,itemLevel,itemQuality,characterLevel)
   result[#result+1]={name=optionName(option),score=scoreOption(option,scale),reasons=reasons,reasonCodes=reasonCodes,stats=option.stats or {},proc=option.proc,expansion=optionExpansion(option),enchantID=option.enchantID}
  end
 end
 table.sort(result,function(a,b)
  if a.score~=b.score then return a.score>b.score end
  return a.name<b.name
 end)
 return result
end

function WeightsWatcher.IdealEnchantExpansionSummary(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 local key=enchantSlotKey(slot,loc); local bestPotential,bestAvailable,bestRestricted={},{},{}
 for _,option in ipairs(options[key] or {}) do
  local expansion=optionExpansion(option)
  local score=scoreOption(option,scale)
  local reasons=optionReasons(option,loc,itemLevel,itemQuality,characterLevel)
  local candidate={name=optionName(option),score=score,reasons=reasons,stats=option.stats or {},expansion=expansion,proc=option.proc}
  if not bestPotential[expansion] or score>bestPotential[expansion].score then bestPotential[expansion]=candidate end
  if #reasons==0 and (not bestAvailable[expansion] or score>bestAvailable[expansion].score) then bestAvailable[expansion]=candidate
  elseif #reasons>0 and (not bestRestricted[expansion] or score>bestRestricted[expansion].score) then bestRestricted[expansion]=candidate end
 end
 local result={}
 for _,expansion in ipairs(expansionNames) do
  local potential,available,restricted=bestPotential[expansion],bestAvailable[expansion],bestRestricted[expansion]
  if potential then
   potential.status=#potential.reasons==0 and 'available' or 'restricted'
   result[#result+1]=potential
   if available and available~=potential then
    available.status='available'; available.isFallback=true; result[#result+1]=available
   end
   if restricted and restricted~=potential and restricted~=available then
    restricted.status='restricted'; restricted.isRestrictedAlternative=true; result[#result+1]=restricted
   end
  end
 end
 return result
end

function WeightsWatcher.IdealBonusChoices(slot,itemLevel,characterLevel)
 local choices={}
 if slot~=6 then return choices end
 for _,option in ipairs(options.bonus or {}) do
  local reasons=optionReasons(option,nil,itemLevel,nil,characterLevel)
  local maxLevelOK=not option.maxItemLevel or (type(itemLevel)=='number' and itemLevel<=option.maxItemLevel)
  if #reasons==0 and maxLevelOK then
   choices[#choices+1]={name=optionName(option),bonusGemSlots=option.bonusGemSlots or 0,stats=option.stats or {},itemID=option.itemID}
  end
 end
 return choices
end
function WeightsWatcher.BestIdealEnchant(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 local choices=WeightsWatcher.IdealEnchantChoices(slot,loc,scale,subtype,itemLevel,itemQuality,characterLevel)
 local best,bestScore=choices[1],0
 for _,option in ipairs(choices) do if option.score>bestScore then best,bestScore=option,option.score end end
 return best,bestScore
end
function WeightsWatcher.IdealEnchantOptions() return options end
function WeightsWatcher.IsEnchantID(expectedName, enchantID)
 if not expectedName or not enchantID then return false end
 for _,list in pairs(options) do
  for _,option in ipairs(list) do
   if option.enchantID and tostring(option.enchantID)==tostring(enchantID) then
    local localizedName=optionName(option)
    if localizedName==expectedName or option.fallbackName==expectedName or option.name==expectedName then return true end
   end
  end
 end
 return false
end
function WeightsWatcher.GetProfessionFlags()
 local result={}; for name in pairs(professionSpellIDs) do result[name]=WeightsWatcher.HasProfession(name) end; return result
end
