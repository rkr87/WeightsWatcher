-- Exercise the actual 3.3.5 English tooltip parser rather than a mock parser.
function AceLibrary() return {new=function() return {} end} end
function GetLocale() return 'enUS' end
ww_localization=setmetatable({},{__index=function(_,k) return k end})
assert(loadfile('Regexps.lua'))()
ww_normalStatsMetatable={__index=function() return 0 end,__add=function(a,b) local t=WeightsWatcher.newStatTable(); for k,v in pairs(a) do t[k]=v end; for k,v in pairs(b) do t[k]=t[k]+v end; return t end}
local files={'patterns-generic','patterns-sockets','patterns-socket-bonuses','patterns-equip-stats','patterns-elixirs','patterns-food','patterns-enchants','patterns-fishing','patterns-use-effects','patterns-cooldown-use-effects','patterns-stacking-equip-effects','patterns'}
for _,name in ipairs(files) do assert(loadfile('Locales/enUS/'..name..'.lua'))() end
ww_initializeParser()
local mt={__index=function(t,k) local v={}; rawset(t,k,v); return v end}
ww_ignored_lines=setmetatable({},mt); ww_unweighted_lines=setmetatable({},mt); ww_handle_effects_unparsed_lines=setmetatable({},mt)
local function parse(text)
 return WeightsWatcher.handleEffects(text,unpack(ww_equipStats))
end
local sp=parse('equip: increases spell power by 12.')
assert(sp and sp.stats and sp.stats['spell power']==12, 'Underworld Band equip bonus missing')
local shadow=parse('equip: increases shadow spell power by 14.')
assert(shadow and shadow.stats and shadow.stats['shadow spell damage']==14, 'school-specific equip spell power missing')
assert(not shadow.stats['spell power'] or shadow.stats['spell power']==0, 'school-specific damage must not also count as general spell power')
local hit=parse('equip: improves hit rating by 11.')
assert(hit and hit.stats and hit.stats['hit rating']==11, 'hit bonus missing')
assert(parse('equip: increases spell power by 12 while in combat.')==true,'conditional effect must not count as permanent')
assert(not (parse('equip: chance to increase spell power by 100.') or {}).stats, 'proc must not count as permanent')
