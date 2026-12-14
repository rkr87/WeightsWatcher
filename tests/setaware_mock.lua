-- Run in Lua 5.1 or via the supplied Python runner; mocks only, not an in-game test.
local items = {
 ['1']={loc='INVTYPE_HEAD', stats={['hit rating']=120}, score=120, name='Old head'},
 ['2']={loc='INVTYPE_CHEST', stats={['hit rating']=150}, score=150, name='Chest'},
 ['3']={loc='INVTYPE_HEAD', stats={['hit rating']=100, strength=30}, score=130, name='New head'},
}
local inv={[1]='item:1:0:0:0:0:0:0:0:80', [5]='item:2:0:0:0:0:0:0:0:80'}
local bag={[1]='item:3:0:0:0:0:0:0:0:80'}
function strsplit(sep,s) local a={}; for part in (s..sep):gmatch('(.-)'..sep) do a[#a+1]=part end; return unpack(a) end
function strjoin(sep,...) return table.concat({...},sep) end
function GetItemInfo(link) local id=link:match('item:(%d+)'); local i=items[id]; return i.name,link,4,1,1,'Armor','Cloth',1,i.loc end
function GetInventoryItemLink(_,slot) return inv[slot] end
function GetContainerNumSlots(b) return b==0 and 1 or 0 end
function GetContainerItemLink(b,s) return b==0 and bag[s] end
function UnitClass() return 'Mage','MAGE' end
function UnitLevel() return 80 end
function GetNumSkillLines() return 0 end
function getglobal() return {GetText=function() return nil end} end
WeightsWatcherHiddenTooltip={ClearLines=function() end,SetHyperlink=function() end,NumLines=function() return 1 end}
BankFrame={IsShown=function() return false end}
local scale={['hit rating']=1, strength=1, triggers={}}
ww_vars={weightsList={MAGE={Test=scale}},options={tooltip={normalizeWeights=false}}}
ww_charVars={activeWeights={'MAGE',MAGE={'Test'}}}
ww_englishStats=setmetatable({},{__index=function(_,k) return k end})
ww_bareItemCache=setmetatable({},{__index=function(_,link) local i=items[link:match('item:(%d+)')]; return {normalStats=i.stats,socketBonusStat={}} end})
ww_itemCache=setmetatable({},{__index=function() return {gemStats={},socketBonusActive=false} end})
ww_weightCache={MAGE={Test=setmetatable({},{__index=function(_,link) return items[link:match('item:(%d+)')].score end})}}
WeightsWatcher={playerClass='MAGE',getWeight=function(k,v,s) return (s[k] or 0)*v end}
local output={}; print=function(x) output[#output+1]=x end
ww_weightIdealCache=setmetatable({}, {__index=function(_,class) return setmetatable({}, {__index=function(_,name) return setmetatable({}, {__index=function(_,bareLink) local id=bareLink:match('item:(%d+)'); return {score=items[id] and items[id].score or 0,gemStats={},socketBonusActive=false,bestGems={overall={}}} end}) end}) end})
assert(loadfile('ideal_enhancements.lua'))()
WeightsWatcher.BestIdealEnchant=function() return {name='No stat enchant',stats={}},0 end
WeightsWatcher.getGemStats=function() return {} end
assert(loadfile('setaware.lua'))()
WeightsWatcher.SetCommand('setcompare on')
WeightsWatcher.SetCommand('caps hit 263')
local deltas,warnings=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Test',{1})
assert(deltas[1]==17,deltas[1])
assert(warnings[1]:match('below hit target: 250.00 / 263.00'),warnings[1])
WeightsWatcher.SetCommand('cappriority 1')
deltas=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Test',{1})
assert(deltas[1]==4,deltas[1])
WeightsWatcher.SetCommand('cappriority 0')
WeightsWatcher.BestSet()
assert(WeightsWatcher.bestSetResults[1].delta==17)
assert(not WeightsWatcher.bestSetResults[1].bankOpen)
assert(WeightsWatcher.bestSetResults[1].items[1].link==bag[1])

local markers={}
local markTip={AddLine=function(_,text) markers[#markers+1]=text end}
WeightsWatcher.BestSetTooltip(markTip,bag[1])
assert(markers[1]=='Recommended set (Test): Head',markers[1])
WeightsWatcher.BestSetTooltip(markTip,inv[1])
assert(#markers==1, 'replaced item should not be marked')
WeightsWatcher.SetCommand('caps hit 0')
items['3'].score=100
WeightsWatcher.BestSet()
markers={}
WeightsWatcher.BestSetTooltip(markTip,bag[1])
assert(#markers==0, 'old recommendation must be cleared')
WeightsWatcher.BestSetTooltip(markTip,inv[1])
assert(markers[1]=='Recommended set (Test): Head',markers[1])
-- Templates retain separate targets and shortfall penalties, and drive tooltips/advisor.
ww_vars.weightsList.MAGE.Second=scale
ww_weightCache.MAGE.Second=ww_weightCache.MAGE.Test
local first=WeightsWatcher.SetProfile('MAGE','Test')
local second=WeightsWatcher.SetProfile('MAGE','Second')
first.caps.hit=263; first.priority=1
second.caps.hit=0; second.priority=0
items['3'].score=130
local testDeltas=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Test',{1})
assert(testDeltas[1]==4,testDeltas[1])
testDeltas=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Second',{1})
assert(testDeltas[1]==10,testDeltas[1])
assert(WeightsWatcher.SetSelectedScale('Second'))
WeightsWatcher.SetCommand('caps hit 200')
assert(second.caps.hit==200 and first.caps.hit==263)
WeightsWatcher.SetCommand('cappriority 2')
assert(second.priority==2 and first.priority==1)
table.insert(ww_charVars.activeWeights.MAGE,'Second')
WeightsWatcher.BestSet()
assert(#WeightsWatcher.bestSetResults==2)
assert(WeightsWatcher.bestSetResults[1].name=='Test' and WeightsWatcher.bestSetResults[2].name=='Second')
-- Legacy shared values are copied, not shared, into newly created profiles.
ww_setOptions.caps={hit=88}; ww_setOptions.priority=3
local legacy=WeightsWatcher.SetProfile('MAGE','Legacy')
assert(legacy.caps.hit==88 and legacy.priority==3)
legacy.caps.hit=0
assert(ww_setOptions.caps.hit==88 and first.caps.hit==263)

-- The bank and bags are both scanned and eligible for recommendation.
items['4']={loc='INVTYPE_HEAD', stats={strength=200}, score=200, name='Bank head'}
local banklink='item:4:0:0:0:0:0:0:0:80'
BankFrame.IsShown=function() return true end
GetContainerNumSlots=function(b) return (b==0 or b==-1) and 1 or 0 end
GetContainerItemLink=function(b,s) if b==-1 and s==1 then return banklink elseif b==0 then return bag[s] end end
WeightsWatcher.SetCommand('cappriority 0'); WeightsWatcher.SetCommand('caps hit 0')
first.caps.hit=0; first.priority=0
WeightsWatcher.BestSet()
markers={}; WeightsWatcher.BestSetTooltip(markTip,banklink)
assert(#markers==2 and markers[1]=='Recommended set (Test): Head' and markers[2]=='Recommended set (Second): Head',table.concat(markers,'; '))
assert(WeightsWatcher.bestSetResults[1].bagCount==1 and WeightsWatcher.bestSetResults[1].bankCount==1 and WeightsWatcher.bestSetResults[1].bankOpen)
BankFrame.IsShown=function() return false end
WeightsWatcher.BestSet()
local cachedBankResult=WeightsWatcher.bestSetResults[1]
assert(not cachedBankResult.bankOpen and cachedBankResult.bankCached and cachedBankResult.bankCount==1)
assert(cachedBankResult.items[1].link==banklink and cachedBankResult.items[1].where=='cached bank slot 1')
-- Reset only this test's session cache before the remaining optimizer fixtures.
BankFrame.IsShown=function() return true end
assert(loadfile('setaware.lua'))()
-- Mock cached parsed tooltips to check enchant contribution and its separate line.
local origCache=ww_bareItemCache
ww_bareItemCache=setmetatable({},{__index=function(_,link)
 local i=items[link:match('item:(%d+)')]; local stats={}; for k,v in pairs(i.stats) do stats[k]=v end
 local enchant=select(3,strsplit(':',link)); if enchant=='999' then stats.strength=(stats.strength or 0)+40 end
 return {normalStats=stats,socketBonusStat={}}
end})
local enchanted='item:3:999:0:0:0:0:0:0:80'
local enchantDeltas=WeightsWatcher.SetSwapDeltas(enchanted,'MAGE','Second',{1})
assert(enchantDeltas[1]==50,enchantDeltas[1])
local function plain(x) return (x:gsub('|c%x%x%x%x%x%x%x%x',''):gsub('|r',''):gsub('||','|')) end
assert(plain(WeightsWatcher.FormatComparison(100,{10},{17}))=='100.00 (+10.00|+17.00)')
assert(plain(WeightsWatcher.FormatComparison(100,{10,-5},{17,-3}))=='100.00 (+10.00/-5.00|+17.00/-3.00)')
assert(plain(WeightsWatcher.FormatComparison(100,{10,-5},nil))=='100.00 (+10.00/-5.00)')
assert(plain(WeightsWatcher.FormatComparison(100,{},nil))=='100.00')

-- Different scales can recommend different items, without overwriting markers.
items['4'].score=200
first.caps.hit=263; first.priority=10
second.caps.hit=0; second.priority=0
WeightsWatcher.BestSet()
markers={}; WeightsWatcher.BestSetTooltip(markTip,banklink)
assert(#markers==1 and markers[1]:match('Second'),table.concat(markers,'; '))
markers={}; WeightsWatcher.BestSetTooltip(markTip,inv[1])
assert(#markers==1 and markers[1]:match('Test'),table.concat(markers,'; '))
ww_charVars.activeWeights.MAGE={'Test'}
WeightsWatcher.BestSet()
markers={}; WeightsWatcher.BestSetTooltip(markTip,banklink)
assert(#markers==0, 'disabled scale markers must be cleared')
-- Checked templates of other classes also get labelled results, using the player's available gear.
ww_vars.weightsList.PRIEST={Other=scale}
ww_weightCache.PRIEST={Other=ww_weightCache.MAGE.Test}
table.insert(ww_charVars.activeWeights,'PRIEST')
ww_charVars.activeWeights.PRIEST={'Other'}
WeightsWatcher.BestSet()
assert(WeightsWatcher.bestSetResults[2].displayName=='PRIEST / Other')
markers={}; WeightsWatcher.BestSetTooltip(markTip,banklink)
assert(markers[1]=='Recommended set (PRIEST / Other): Head',table.concat(markers,'; '))
-- Ring swaps use distinct slots in stable order.
items['5']={loc='INVTYPE_FINGER',stats={strength=10},score=10,name='Ring one'}
items['6']={loc='INVTYPE_FINGER',stats={strength=20},score=20,name='Ring two'}
items['7']={loc='INVTYPE_FINGER',stats={strength=30},score=30,name='New ring'}
inv[11]='item:5:0:0:0:0:0:0:0:80'
inv[12]='item:6:0:0:0:0:0:0:0:80'
local ring='item:7:0:0:0:0:0:0:0:80'
local pair=WeightsWatcher.SetSwapDeltas(ring,'MAGE','Second',{11,12})
assert(pair[1]==20 and pair[2]==10)
assert(plain(WeightsWatcher.FormatComparison(30,{20,10},pair))=='30.00 (+20.00/+10.00|+20.00/+10.00)')

-- The pipe is escaped separately from the color code for the WoW font renderer.
local mixed=WeightsWatcher.FormatComparison(1.234,{0,-3.456},{-4.567,2.345})
assert(mixed:find('|||cffff0000',1,true),mixed)
assert(plain(mixed)=='1.23 (+0.00/-3.46|-4.57/+2.35)',plain(mixed))
-- Standard comparison ignores both enchants; total comparison accounts for both.
second.caps.hit=0; second.priority=0
local oldHead=inv[1]
inv[1]='item:1:999:0:0:0:0:0:0:80'
local unenchanted=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Second',{1},false)
local enchantedTotal=WeightsWatcher.SetSwapDeltas(bag[1],'MAGE','Second',{1},true)
assert(unenchanted[1]==10,unenchanted[1])
assert(enchantedTotal[1]==-30,enchantedTotal[1])
local both=WeightsWatcher.SetSwapDeltas(enchanted,'MAGE','Second',{1},true)
local neither=WeightsWatcher.SetSwapDeltas(enchanted,'MAGE','Second',{1},false)
assert(both[1]==10 and neither[1]==10)
inv[1]=oldHead

assert(not WeightsWatcher.HasPermanentEnchant(nil))
assert(not WeightsWatcher.HasPermanentEnchant(bag[1]))
assert(WeightsWatcher.HasPermanentEnchant(enchanted))
assert(WeightsWatcher.HasPermanentEnchant('item:1:999:0:0:0:0:0:0:80'))
-- Exercise all 28 bank slots and the last slot of every bank bag, including bag 11.
local visited={}; local finalLink='item:4:0:0:0:0:0:0:0:80'
GetContainerNumSlots=function(b) if b==-1 then return 28 elseif b>=5 and b<=11 then return 4 elseif b==0 then return 1 else return 0 end end
GetContainerItemLink=function(b,s)
 visited[b..':'..s]=true
 if b==11 and s==4 then return finalLink end
 if b==0 and s==1 then return bag[1] end
end
GetContainerItemID=function(b,s) if b==-1 and s==28 then return 1 end end
local getInfo=GetItemInfo
GetItemInfo=function(link) if type(link)=='number' then return nil end; return getInfo(link) end
first.caps.hit=0; first.priority=0
WeightsWatcher.BestSet()
local result=WeightsWatcher.bestSetResults[1]
assert(result.bankSlots==56 and result.bankBags==7 and result.bankCount==1 and result.uncached==1)
for s=1,28 do assert(visited['-1:'..s], 'missing bank slot '..s) end
for b=5,11 do for s=1,4 do assert(visited[b..':'..s], 'missing bank bag '..b..' slot '..s) end end
assert(result.items[1].link==finalLink and result.items[1].bag==11 and result.items[1].bagSlot==4)
-- Bank events remain authoritative even when a replacement bank UI hides BankFrame.
local watcher
CreateFrame=function() watcher={RegisterEvent=function() end,SetScript=function(self,_,f) self.event=f end}; return watcher end
assert(loadfile('setaware.lua'))()
BankFrame.IsShown=function() return false end
assert(not WeightsWatcher.IsBankAccessible())
watcher.event(watcher,'BANKFRAME_OPENED')
assert(WeightsWatcher.IsBankAccessible())
BankButtonIDToInvSlotID=function(slot) return 39+slot end
local oldInventory=GetInventoryItemLink
GetInventoryItemLink=function(unit,slot) if slot==67 then return finalLink else return oldInventory(unit,slot) end end
GetContainerNumSlots=function(b) if b==-1 then return 0 elseif b==11 then return 1 else return 0 end end
GetContainerItemLink=function(b,s) if b==11 and s==1 then return finalLink end end
GetContainerItemID=nil
WeightsWatcher.BestSet()
local bankResult=WeightsWatcher.bestSetResults[1]
assert(bankResult.bankOpen and bankResult.bankSlots==29 and bankResult.bankBags==1 and bankResult.bankCount==2)
assert(WeightsWatcher.GetStoredItemLink(-1,28)==finalLink)
watcher.event(watcher,'BANKFRAME_CLOSED')
assert(not WeightsWatcher.IsBankAccessible() and not WeightsWatcher.GetStoredItemLink(-1,28))
WeightsWatcher.BestSet()
local cachedAfterClose=WeightsWatcher.bestSetResults[1]
assert(not cachedAfterClose.bankOpen and cachedAfterClose.bankCached and cachedAfterClose.bankCount==2)
assert(cachedAfterClose.items[1].link==finalLink)
-- Reset the session snapshot before unrelated fixture inventories.
assert(loadfile('setaware.lua'))()
-- Global optimum requiring two individually harmful swaps, independent of starting gear.
BankFrame.IsShown=function() return false end
items['8']={loc='INVTYPE_HEAD',stats={['hit rating']=263},score=263,name='Hit head'}
items['9']={loc='INVTYPE_CHEST',stats={strength=100},score=100,name='Weak chest'}
items['10']={loc='INVTYPE_HEAD',stats={strength=300},score=300,name='Strong head'}
items['11']={loc='INVTYPE_CHEST',stats={['hit rating']=263},score=263,name='Hit chest'}
local function link(id) return 'item:'..id..':0:0:0:0:0:0:0:0:80' end
local inventory={[1]=link(8),[5]=link(9)}
local carried={[1]=link(10),[2]=link(11)}
GetInventoryItemLink=function(_,slot) return inventory[slot] end
GetContainerNumSlots=function(b) return b==0 and 2 or 0 end
GetContainerItemLink=function(b,s) if b==0 then return carried[s] end end
ww_charVars.activeWeights={'MAGE',MAGE={'Second'}}
local profile=WeightsWatcher.SetProfile('MAGE','Second'); profile.caps.hit=263; profile.priority=1
WeightsWatcher.BestSet()
local a=WeightsWatcher.bestSetResults[1]
assert(a.items[1].link==link(10) and a.items[4].link==link(11), 'failed joint upgrade')
inventory[1],inventory[5],carried[1],carried[2]=link(10),link(11),link(8),link(9)
WeightsWatcher.BestSet()
local b=WeightsWatcher.bestSetResults[1]
assert(b.items[1].link==a.items[1].link and b.items[4].link==a.items[4].link and b.delta==0, 'optimum depends on equipped set')
-- Random small pools: compare the pruned search against exhaustive enumeration.
math.randomseed(12345)
local choices={}; local links={}
GetInventoryItemLink=function() return nil end
GetContainerNumSlots=function(b) return b==0 and #links or 0 end
GetContainerItemLink=function(b,s) if b==0 then return links[s] end end
profile.caps.hit=120; profile.priority=1.5
for trial=1,80 do
 choices={{},{},{}}; links={}
 local locs={'INVTYPE_HEAD','INVTYPE_CHEST','INVTYPE_LEGS'}
 for group=1,3 do
  for n=1,3 do
   local id=tostring(1000+group*10+n); local hit=math.random(0,3)*40; local str=math.random(0,200)
   items[id]={loc=locs[group],stats={['hit rating']=hit,strength=str},score=hit+str,name=id}
   choices[group][n]=items[id]; links[#links+1]=link(id)
  end
 end
 local best=-math.huge
 for a=0,3 do for b=0,3 do for c=0,3 do
  local raw,h=0,0
  for g,i in ipairs({a,b,c}) do if i>0 then local x=choices[g][i]; raw=raw+x.score; h=h+x.stats['hit rating'] end end
  local value=raw-math.max(0,h-120)-1.5*math.max(0,120-h)
  best=math.max(best,value)
 end end end
 WeightsWatcher.BestSet()
 local r=WeightsWatcher.bestSetResults[1]
 -- The empty starting set itself has a shortfall penalty of 180.
 assert(math.abs((r.delta-180)-best)<0.0001,'pruned search disagrees with exhaustive trial '..trial)
end
-- Compare the multidimensional cap bound to exhaustive scoring as well.
scale['expertise rating']=1.3; profile.caps.expertise=80; profile.priority=0.7
for trial=1,80 do
 choices={{},{},{}}; links={}
 local locs={'INVTYPE_HEAD','INVTYPE_CHEST','INVTYPE_LEGS'}
 for group=1,3 do for n=1,3 do
  local id=tostring(2000+group*10+n); local hit=math.random(0,3)*40; local exp=math.random(0,3)*40; local str=math.random(0,200)
  items[id]={loc=locs[group],stats={['hit rating']=hit,['expertise rating']=exp,strength=str},score=hit+1.3*exp+str,name=id}
  choices[group][n]=items[id]; links[#links+1]=link(id)
 end end
 local best=-math.huge
 for a=0,3 do for b=0,3 do for c=0,3 do
  local raw,h,e=0,0,0
  for g,i in ipairs({a,b,c}) do if i>0 then local x=choices[g][i]; raw=raw+x.score; h=h+x.stats['hit rating']; e=e+x.stats['expertise rating'] end end
  local value=raw-math.max(0,h-120)-0.7*math.max(0,120-h)-1.3*math.max(0,e-80)-1.3*0.7*math.max(0,80-e)
  best=math.max(best,value)
 end end end
 WeightsWatcher.BestSet()
 local r=WeightsWatcher.bestSetResults[1]; local empty=-0.7*120-1.3*0.7*80
 assert(math.abs((r.delta+empty)-best)<0.0001,'multi-cap bound disagrees with brute force '..trial)
end
-- Stress fixture: ten slots, eight candidates each (9^10 naive assignments).
links={}
local manyLocs={'INVTYPE_HEAD','INVTYPE_NECK','INVTYPE_SHOULDER','INVTYPE_CHEST','INVTYPE_WAIST','INVTYPE_LEGS','INVTYPE_FEET','INVTYPE_WRIST','INVTYPE_HAND','INVTYPE_CLOAK'}
for g,loc in ipairs(manyLocs) do for n=1,8 do
 local id=tostring(3000+g*10+n); local h=n*8; local e=((n+g)%5)*8; local power=100+g*2-n*2
 items[id]={loc=loc,stats={['hit rating']=h,['expertise rating']=e,strength=power},score=h+e*1.3+power,name=id}; links[#links+1]=link(id)
end end
WeightsWatcher.BestSet()
local stress=WeightsWatcher.bestSetResults[1]
assert(stress, tostring(WeightsWatcher.searchStatus))
assert(stress.nodes<1000000,'stress search exceeded one million nodes: '..stress.nodes)
ww_test_stress_nodes=stress.nodes
-- 65-item fixture, with weak options as well as capped-rating tradeoffs.
links={}; profile.caps.hit=263; profile.caps.expertise=80; profile.priority=1
local locs65={'INVTYPE_HEAD','INVTYPE_NECK','INVTYPE_SHOULDER','INVTYPE_CHEST','INVTYPE_WAIST','INVTYPE_LEGS','INVTYPE_FEET','INVTYPE_WRIST','INVTYPE_HAND','INVTYPE_CLOAK','INVTYPE_FINGER','INVTYPE_TRINKET','INVTYPE_RELIC'}
-- Use a class-appropriate relic so the final group is actually scanned.
locs65[13]='INVTYPE_RANGED'
for g,loc in ipairs(locs65) do for n=1,5 do
 local id=tostring(4000+g*10+n); local hit=(n*17+g*3)%70; local exp=(n*9+g*7)%36; local power=(n==1 and 15 or 90+n*10+g)
 items[id]={loc=loc,stats={['hit rating']=hit,['expertise rating']=exp,strength=power},score=hit+exp*1.3+power,name=id}; links[#links+1]=link(id)
end end
WeightsWatcher.BestSet()
local fixture=WeightsWatcher.bestSetResults[1]
assert(fixture.bagCount==65 and fixture.nodes<1000000, '65-item fixture took '..fixture.nodes..' steps')
ww_test_65_nodes=fixture.nodes; ww_test_65_removed=fixture.dominated
-- A 65-item pool of equal-scoring items must not enumerate every tied set.
links={}
for g,loc in ipairs(locs65) do for n=1,5 do
 local id=tostring(6000+g*10+n)
 items[id]={loc=loc,stats={},score=0,name=id}; links[#links+1]=link(id)
end end
ww_charVars.activeWeights={'MAGE',MAGE={'Test','Second'}}
profile.caps.hit=80; profile.caps.expertise=22; profile.priority=0
first.caps.hit=80; first.caps.expertise=22; first.priority=0
WeightsWatcher.BestSet()
assert(#WeightsWatcher.bestSetResults==2)
for _,r in ipairs(WeightsWatcher.bestSetResults) do assert(r.nodes<500,'equal-score tie search too large: '..r.nodes) end
ww_test_tie_nodes=WeightsWatcher.bestSetResults[1].nodes
-- Diagnostic captures inputs for all templates without running the optimizer.
local before=WeightsWatcher.bestSetResults
assert(WeightsWatcher.SetCommand('diagnose'))
local report=ww_setOptions.diagnostic
assert(report and report.formatVersion==1 and #report.templates==2)
assert(WeightsWatcher.bestSetResults==before, 'diagnostic must not replace search results')
for _,t in ipairs(report.templates) do
 assert(t.bagCount==65 and #t.observed==65)
 assert(t.caps.hit==80 and t.caps.expertise==22)
 assert(t.candidates[1] and #t.candidates[1]==5)
 local first=t.items[t.candidates[1][1]]
 assert(first and first.score==0 and first.loc=='INVTYPE_HEAD' and first.bag==0)
 assert(t.observed[1].candidateID and t.observed[1].stats)
end
