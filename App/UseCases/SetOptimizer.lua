local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local statNames = { hit = 'hit rating', spellhit = 'spell hit rating', rangedhit = 'ranged hit rating', expertise = 'expertise rating', arp = 'armor penetration rating', defense = 'defense rating' }
local maxSearchNodes = SET_SEARCH_NODE_LIMIT
local yieldInterval = SET_SEARCH_YIELD_INTERVAL
local function copy(values)
 local result = {}; for key, value in pairs(values or {}) do result[key] = value end; return result
end

function WeightsWatcher.OptimizeSet(candidates, caps, scale, priority, normalize)
 local profile = { caps = caps, priority = priority or 0 }
 local function score(set, currentCaps, currentScale, currentPriority)
  return Domain.ScoreSet(set, currentCaps, currentScale, currentPriority, normalize)
 end
 local set
 -- Dominance pruning is restricted to interchangeable candidates in simple slots.
 local order={1,2,3,5,6,7,8,9,10,11,12,13,14,15,16,17,18}
 local single={ [1]=true,[2]=true,[3]=true,[5]=true,[6]=true,[7]=true,[8]=true,[9]=true,[10]=true,[15]=true,[18]=true }
 local fixedSlots={}
 for slot,list in pairs(candidates) do
  for _,item in ipairs(list) do if item.fixed then fixedSlots[slot]=true; break end end
 end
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
 if normalize then
  norm=0; for _,v in pairs(scale) do if type(v)=='number' then norm=norm+math.abs(v) end end
  if norm==0 then norm=1 end
 end
 -- Conservative cap bounds preserve one valid dominator for each paired slot.
 local dpInputMode=true; local dpDims,dpProduct=0,1
 for key,cap in pairs(caps) do if cap>0 then
  dpDims=dpDims+1; dpProduct=dpProduct*(cap+1)
  if key=='spellhit' or key=='rangedhit' or cap~=math.floor(cap) or cap>SET_DP_CAP_LIMIT or (scale[statNames[key]] or 0)<0 or dpProduct>SET_DP_PRODUCT_LIMIT then dpInputMode=false end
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
  local function itemID(item) return tonumber((item.link or ''):match('item:(%d+)')) end
  local function pairCompatible(a,b)
   if not b then return true end
   if a.id==b.id then return false end
   if a.unique and b.unique and itemID(a)==itemID(b) then return false end
   return true
  end
  local pairedSlot={[11]=12,[12]=11,[13]=14,[14]=13}
  for _,slot in ipairs(order) do
   if single[slot] or pairedSlot[slot] then
    local list=candidates[slot]; local kept={}
    for i,b in ipairs(list) do
     local soloDominated=false
     for j=1,i-1 do if dominates(list[j],b) then soloDominated=true; break end end
     local safelyDominated=soloDominated
     if safelyDominated and pairedSlot[slot] then
      -- A pair-slot candidate is replaceable only if a dominating alternative
      -- remains compatible with every partner it could legally occupy with.
      -- Multiple variants of one physical item are not separate dominators.
      for _,partner in ipairs(candidates[pairedSlot[slot]] or {}) do
       if pairCompatible(b,partner) then
        local compatibleReplacement=false
        for j=1,i-1 do
         local alternative=list[j]
         if pairCompatible(alternative,partner) and dominates(alternative,b) then
          compatibleReplacement=true; break
         end
        end
        if not compatibleReplacement then safelyDominated=false; break end
       end
      end
     end
     if safelyDominated then removed=removed+1 else kept[#kept+1]=b end
    end
    candidates[slot]=kept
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

 -- Dual bounds keep capped-stat pruning admissible after the target is reached.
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
 local function visitNode()
  nodes=nodes+1
  if nodes>maxSearchNodes then error('set-search-too-complex',0) end
  if nodes%yieldInterval==0 then coroutine.yield(nodes) end
 end
 local function sameCandidatePool(a,b)
  if #a~=#b then return false end
  for i,item in ipairs(a) do
   local other=b[i]
   if not other or (item.variantID or item.id)~=(other.variantID or other.id) then return false end
  end
  return true
 end
 -- Exact DP handles supported independent cap dimensions; other cases use bounded search.
 local function solveCappedDP()
  local keys,product={},1
  for key,cap in pairs(caps) do if cap>0 then
   if key=='spellhit' or key=='rangedhit' then return false end
   local w=scale[statNames[key]] or 0
   if w<0 or cap~=math.floor(cap) or cap>SET_DP_CAP_LIMIT then return false end
   keys[#keys+1]=key; product=product*(cap+1)
   if product>SET_DP_PRODUCT_LIMIT then return false end
  end end
  if #keys==0 then return false end
  table.sort(keys)
  local capStats,coeff={},{}
  for i,key in ipairs(keys) do
   capStats[i]=caps[key]; coeff[i]=math.max(0,scale[statNames[key]] or 0)/norm
  end
  local groups={}
  local function singleGroup(slot)
   local opts={}
   if not fixedSlots[slot] then opts[1]={items={},base=0,ratings={}} end
   if fixedSlots[slot] and #(candidates[slot] or {})==0 then return false end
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
   local firstPool=candidates[firstSlot] or {}
   local secondPool=candidates[firstSlot+1] or {}
   local symmetric=sameCandidatePool(firstPool,secondPool)
   if fixedSlots[firstSlot] and #firstPool==0 or fixedSlots[firstSlot+1] and #secondPool==0 then return false end
   local opts={}
   if not fixedSlots[firstSlot] and not fixedSlots[firstSlot+1] then opts[1]={items={},base=0,ratings={}} end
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
   if not fixedSlots[firstSlot+1] then
    for _,a in ipairs(firstPool) do if not addPair(a,nil) then return false end end
   end
   if fixedSlots[firstSlot+1] and not fixedSlots[firstSlot] or not symmetric and not fixedSlots[firstSlot] then
    for _,b in ipairs(secondPool) do if not addPair(nil,b) then return false end end
   end
   if symmetric then
    for i=1,#firstPool do for j=i+1,#firstPool do
     local a,b=firstPool[i],firstPool[j]
     if a.id~=b.id and not(a.unique and b.unique and linkItemID(a)==linkItemID(b)) then
      if not addPair(a,b) then return false end
     end
    end end
   else
    for _,a in ipairs(firstPool) do for _,b in ipairs(secondPool) do
     if a.id~=b.id and not(a.unique and b.unique and linkItemID(a)==linkItemID(b)) then
      if not addPair(a,b) then return false end
     end
    end end
   end
   groups[#groups+1]={opts=opts,label=label}; return true
  end
  if not pairGroup(11,'rings') or not pairGroup(13,'trinkets') then return false end
  local weapons={}
  if not fixedSlots[16] and not fixedSlots[17] then weapons[1]={items={},base=0,ratings={}} end
  local mains,offs=candidates[16] or {},candidates[17] or {}
  if fixedSlots[16] and #mains==0 or fixedSlots[17] and #offs==0 then return false end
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
  if not fixedSlots[17] then for _,a in ipairs(mains) do if not addWeapons(a,nil) then return false end end end
  if not fixedSlots[16] then for _,b in ipairs(offs) do if not addWeapons(nil,b) then return false end end end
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
  for _,group in ipairs(groups) do if #group.opts==0 then return false end end
  local states={}; local zero={}; for i=1,#keys do zero[i]=0 end
  local function stateKey(v) local a={}; for i=1,#v do a[i]=tostring(v[i]) end; return table.concat(a,':') end
  states[stateKey(zero)]={ratings=zero,base=0,set={}}
  for _,group in ipairs(groups) do
   local nextStates={}
   for _,state in pairs(states) do for _,opt in ipairs(group.opts) do
    visitNode()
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
  visitNode()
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
   for slot in pairs(fixedSlots) do if not partial[slot] then return end end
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
   if slot==12 and sameCandidatePool(candidates[11] or {},candidates[12] or {}) or slot==14 and sameCandidatePool(candidates[13] or {},candidates[14] or {}) then local first=partial[slot-1]; if not first or item.id<=first.id then legal=false end end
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
  if not fixedSlots[slot] then search(index+1,raw) end -- an unlocked slot may remain empty
 end
 if not dpSuccess then search(1,0) end
 set=best or {}


 return set, bestScore, nodes, removed
end
