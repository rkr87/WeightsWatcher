local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local function normalizesWeights()
	local settings = SettingsRepository.GetOptions() or {}
	return settings.tooltip and settings.tooltip.normalizeWeights == true
end

-- Compare tooltips with and without the permanent enchant, keeping gems absent in both.
local function enchantStats(link)
 local _,id,enchant,_,_,_,_,suffix,unique,level=strsplit(':',link)
 if not level or not enchant or enchant=='0' or enchant=='' then return {}, false end
 level=strsplit('|',level)
 local enchanted=strjoin(':','item',id,enchant,'0:0:0:0',suffix,unique,level)
 local plain=WeightsWatcher.BareItemLink(link)
 local full=ItemReadModel.GetBareItemInfo(enchanted).normalStats
 local base=ItemReadModel.GetBareItemInfo(plain).normalStats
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
function WeightsWatcher.IsIdealEnchantApplied(link,expected,proc,expectedName)
 if not link then return false end
 local _,_,enchantID=strsplit(':',link)
 if WeightsWatcher.IsEnchantID and WeightsWatcher.IsEnchantID(expectedName,enchantID) then return true end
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
 if normalizesWeights() then
  local n=0; for _,v in pairs(scale) do if type(v)=='number' then n=n+math.abs(v) end end
  if n>0 then extra=extra/n else extra=0 end
 end
 return extra
end
function WeightsWatcher.ScoreItem(link, class, scale, includeEnchant)
 local b=WeightsWatcher.BareItemLink(link); if not b then return nil end
 local info=ItemReadModel.GetBareItemInfo(b); local gems=ItemReadModel.GetItemInfo(link)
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
   local score=0; for k,v in pairs(gem[2]) do score=score+WeightsWatcher.getWeight(ww_englishStats[k],v,scale) end
   if not bestScore or score>bestScore then best,bestScore=gem,score end
  end
  if best then add(best[2]) end
 end
 local extra=includeEnchant ~= false and WeightsWatcher.EnchantWeight(link,scale) or 0
 return {link=link, score=ItemReadModel.GetWeightScore(class, scale.name, link)+extra, stats=totals}
end
