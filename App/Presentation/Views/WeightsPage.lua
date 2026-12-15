local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

local UI = WeightsWatcher.UITheme
local currentClass, currentName, fields, targetFields, status
local drawPage, saveScale
local weightDraft, targetDraft, fixedDraft = {}, {}, {}
local activeSection, sectionTabs, sectionButtons = nil, {}, {}
local fixedSlots = { {1,"slot.head"},{2,"slot.neck"},{3,"slot.shoulder"},{5,"slot.chest"},{6,"slot.waist"},{7,"slot.legs"},{8,"slot.feet"},{9,"slot.wrist"},{10,"slot.hands"},{11,"slot.finger1"},{12,"slot.finger2"},{13,"slot.trinket1"},{14,"slot.trinket2"},{15,"slot.back"},{16,"slot.main-hand"},{17,"slot.off-hand"},{18,"slot.ranged"} }
local targetSpecs = { {"hit","targets.hit"},{"spellhit","targets.spellhit"},{"rangedhit","targets.rangedhit"},{"expertise","targets.expertise"},{"arp","targets.arp"},{"defense","targets.defense"},{"priority","targets.priority"} }

local function makeLabel(parent, text, size, color)
 local font=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
 UI.ThemeFont(font,size or 14,true); font:SetTextColor(unpack(color or UI.theme.text)); font:SetJustifyH("LEFT"); font:SetText(text)
 return font
end
local function statGroups(scale)
 local groups,seen={},{}
 local function walk(node,group)
  for _,entry in ipairs(node or {}) do
   local child=node[entry]
   if type(child)=="table" then walk(child,group)
   elseif type(child)~="string" and not seen[entry] then seen[entry]=true; group.stats[#group.stats+1]=entry end
  end
 end
 for _,category in ipairs(WeightsWatcher.Services.presentationData.GetTrackedStats()) do
  local tree=WeightsWatcher.Services.presentationData.GetTrackedStats()[category]
  if type(tree)=="table" then local group={name=category,stats={}}; walk(tree,group); if #group.stats>0 then groups[#groups+1]=group end end
 end
 local extra={}; for stat,value in pairs(scale or {}) do if type(value)=="number" and not seen[stat] then extra[#extra+1]=stat end end
 if #extra>0 then table.sort(extra); groups[#groups+1]={name=Localise("weights.category.other"),stats=extra} end
 return groups
end
local function selectedScale() return WeightsWatcher.Services.settings:GetCurrentScale() end
local function fillFromProfile(class,name,scale)
 weightDraft={}; for key,value in pairs(scale or {}) do if type(value)=="number" then weightDraft[key]=tostring(value) end end
 local profile=WeightsWatcher.Services.settings:GetTargets(class,name) or {caps={},priority=0}
 targetDraft={}
 for _,spec in ipairs(targetSpecs) do local key=spec[1]; targetDraft[key]=tostring(key=="priority" and (profile.priority or 0) or ((profile.caps or {})[key] or 0)) end
 fixedDraft={}; for slot,link in pairs(WeightsWatcher.Services.settings:GetFixedItems(class,name) or {}) do fixedDraft[tonumber(slot)]=link end
end
local function collectDraft()
 for key,input in pairs(fields or {}) do weightDraft[key]=input:GetText() end
 for key,input in pairs(targetFields or {}) do targetDraft[key]=input:GetText() end
end
local function showStatus(key,parameters)
 if status then status:SetText(key and Localise(key,parameters) or "") end
end
local function itemTitle(link)
 if not link then return Localise("weights.fixed.none") end
 local client=WeightsWatcher.Services.client
 local name=client.GetItemName and client.GetItemName(link)
 local quality
 if client.GetItemInfo then local _,_,q=client.GetItemInfo(link); quality=q; if not name then name=client.GetItemInfo(link) end end
 if name and quality and client.GetItemQualityColor then
  local r,g,b=client.GetItemQualityColor(quality)
  if r and g and b then return string.format("|cff%02x%02x%02x%s|r",math.floor(r*255),math.floor(g*255),math.floor(b*255),name) end
 end
 return name or link
end

function WeightsWatcher.CreateWeightsPage(parent)
 local page=CreateFrame("Frame","WWWeightsPage",parent); page:SetAllPoints(parent)
 local top=CreateFrame("Frame",nil,page); top:SetPoint("TOPLEFT",page,"TOPLEFT",16,-10); top:SetPoint("TOPRIGHT",page,"TOPRIGHT",-16,-10); top:SetHeight(44); UI.StylePanel(top,UI.theme.bg2,UI.theme.border)
 local profileButton=UI.CreateButton(top,"WWProfileDropdownButton","",118,30,false); profileButton:SetPoint("LEFT",top,"LEFT",8,0)
 local createButton=UI.CreateButton(top,"WWCreateProfileButton",Localise("weights.new-profile"),84,29,false); createButton:SetPoint("RIGHT",top,"RIGHT",-8,0)
 local duplicateButton=UI.CreateButton(top,"WWDuplicateProfileButton",Localise("weights.duplicate-profile"),72,29,false); duplicateButton:SetPoint("RIGHT",createButton,"LEFT",-6,0)
 local saveButton=UI.CreateButton(top,"WWSaveWeightsButton",Localise("weights.save"),76,29,true); saveButton:SetPoint("RIGHT",duplicateButton,"LEFT",-6,0)
 local function profileFlag(key,labelKey,width,relative,x)
  local button=CreateFrame("Button",nil,top); button:SetSize(width,25); button:SetPoint("LEFT",relative,"RIGHT",x,0)
  local box=CreateFrame("Frame",nil,button); box:SetSize(14,14); box:SetPoint("LEFT",button,"LEFT",1,0)
  local label=makeLabel(button,Localise(labelKey),11,UI.theme.text); label:SetPoint("LEFT",box,"RIGHT",4,0); label:SetPoint("RIGHT",button,"RIGHT",-2,0)
  local function refresh()
   local flags=currentClass and currentName and WeightsWatcher.Services.settings:GetProfileDisplaySettings(currentClass,currentName)
   local enabled=flags and flags[key]~=false or false
   UI.StyleCheckBox(box,enabled,false)
  end
  button:SetScript("OnClick",function()
   if not currentClass or not currentName then return end
   local flags=WeightsWatcher.Services.settings:GetProfileDisplaySettings(currentClass,currentName)
   WeightsWatcher.Services.settings:SaveProfileDisplaySetting(currentClass,currentName,key,not flags[key]); refresh()
  end)
  button:SetScript("OnEnter",function()
   local flags=currentClass and currentName and WeightsWatcher.Services.settings:GetProfileDisplaySettings(currentClass,currentName)
   UI.StyleCheckBox(box,flags and flags[key]~=false or false,true)
  end)
  button:SetScript("OnLeave",refresh)
  return refresh,button
 end
 local refreshSetFlag,setFlagButton=profileFlag("includeInSet","weights.include-in-set",128,profileButton,4)
 local refreshTooltipFlag=profileFlag("showInTooltips","weights.show-in-tooltips",108,setFlagButton,2)
 local profileMenu=CreateFrame("Frame","WWProfileDropdownMenu",page); profileMenu:SetWidth(200); profileMenu:SetFrameStrata("DIALOG"); if page.GetFrameLevel and profileMenu.SetFrameLevel then local level=page:GetFrameLevel(); if type(level)=="number" then profileMenu:SetFrameLevel(level+20) end end; UI.StylePanel(profileMenu,UI.theme.bg2,UI.theme.accent); profileMenu:SetPoint("TOPLEFT",profileButton,"BOTTOMLEFT",0,0); profileMenu:Hide()
 local menuRows={}
 local newProfilePanel=CreateFrame("Frame",nil,page); newProfilePanel:SetPoint("TOPLEFT",page,"TOPLEFT",16,-60); newProfilePanel:SetPoint("TOPRIGHT",page,"TOPRIGHT",-16,-60); newProfilePanel:SetHeight(40); UI.StylePanel(newProfilePanel,UI.theme.bg2,UI.theme.accent); newProfilePanel:Hide()
 local profileNameLabel=makeLabel(newProfilePanel,Localise("weights.profile-name-label"),11,UI.theme.muted); profileNameLabel:SetPoint("LEFT",newProfilePanel,"LEFT",8,0)
 local profileNameInput=CreateFrame("EditBox","WWNewProfileName",newProfilePanel); profileNameInput:SetSize(220,25); profileNameInput:SetPoint("LEFT",profileNameLabel,"RIGHT",8,0); profileNameInput:SetAutoFocus(false); profileNameInput:SetTextInsets(6,6,0,0); UI.ThemeFont(profileNameInput,13,false); UI.StylePanel(profileNameInput,UI.theme.bg3,UI.theme.border)
 local confirmProfile=UI.CreateButton(newProfilePanel,"WWConfirmCreateProfile",Localise("weights.create-profile"),100,26,true); confirmProfile:SetPoint("RIGHT",newProfilePanel,"RIGHT",-8,0)
 local cancelProfile=UI.CreateButton(newProfilePanel,nil,Localise("weights.cancel-profile"),80,26,false); cancelProfile:SetPoint("RIGHT",confirmProfile,"LEFT",-6,0)
 local tabBar=CreateFrame("Frame",nil,page); tabBar:SetPoint("TOPLEFT",page,"TOPLEFT",16,-58); tabBar:SetPoint("TOPRIGHT",page,"TOPRIGHT",-16,-58); tabBar:SetHeight(30)
 local viewport=CreateFrame("ScrollFrame","WWWeightScrollFrame",page); viewport:SetPoint("TOPLEFT",page,"TOPLEFT",16,-94); viewport:SetPoint("BOTTOMRIGHT",page,"BOTTOMRIGHT",-38,12)
 local content=CreateFrame("Frame",nil,viewport); content:SetSize(600,1); viewport:SetScrollChild(content)
 local _,refreshWeightScroll=UI.CreateVerticalScrollBar(page,viewport,content)
 local function updateContentWidth()
  local width=viewport.GetWidth and viewport:GetWidth() or 0
  if not width or width<1 then width=math.max(320,(page:GetWidth() or 700)-70) end
  content:SetWidth(math.max(320,width))
 end
 updateContentWidth()
 status=makeLabel(page,"",10,UI.theme.muted); status:SetPoint("BOTTOMLEFT",page,"BOTTOMLEFT",16,1)
 fields,targetFields={},{}
 local function repositionContent(showCreate)
  tabBar:ClearAllPoints(); tabBar:SetPoint("TOPLEFT",page,"TOPLEFT",16,showCreate and -104 or -58); tabBar:SetPoint("TOPRIGHT",page,"TOPRIGHT",-16,showCreate and -104 or -58)
  viewport:ClearAllPoints(); viewport:SetPoint("TOPLEFT",page,"TOPLEFT",16,showCreate and -140 or -94); viewport:SetPoint("BOTTOMRIGHT",page,"BOTTOMRIGHT",-38,12)
  updateContentWidth(); refreshWeightScroll()
 end
 local function showCreate(show)
  if show then newProfilePanel:Show(); profileNameInput:SetText("") else newProfilePanel:Hide() end
  repositionContent(show)
 end
 createButton:SetScript("OnClick",function() if profileMenu:IsShown() then profileMenu:Hide() end; showCreate(not newProfilePanel:IsShown()) end)
 duplicateButton:SetScript("OnClick",function()
  if not currentName then return end
  if profileMenu:IsShown() then profileMenu:Hide() end
  showCreate(true); profileNameInput:SetText(currentName.." copy"); profileNameInput:SetFocus(); profileNameInput:HighlightText()
 end)
 cancelProfile:SetScript("OnClick",function() showCreate(false) end)
 local function clearContent()
  for _,child in ipairs({content:GetChildren()}) do child:Hide(); child:SetParent(nil) end
  fields,targetFields={},{}
 end
 local function clearTabs()
  for _,button in ipairs(sectionButtons) do button:Hide(); button:SetParent(nil) end
  sectionButtons={}
 end
 local fixedPicker
 local function collectAvailable(slot,anchor)
  if fixedPicker then fixedPicker:Hide() end
  local choices=WeightsWatcher.GetFixedItemChoices and WeightsWatcher.GetFixedItemChoices(slot) or {}
  local panel=CreateFrame("Frame",nil,page); fixedPicker=panel; panel:SetFrameStrata("DIALOG"); if page.GetFrameLevel and panel.SetFrameLevel then local level=page:GetFrameLevel(); if type(level)=="number" then panel:SetFrameLevel(level+20) end end; panel:SetWidth(math.min(340,math.max(240,(page:GetWidth() or 700)-36))); panel:SetHeight(math.min(360,math.max(92,#choices*27+58))); UI.StylePanel(panel,UI.theme.bg2,UI.theme.accent); panel:SetPoint("TOPLEFT",anchor,"BOTTOMLEFT",0,0)
  local title=makeLabel(panel,Localise("weights.fixed.choose"),12,UI.theme.accent); title:SetPoint("TOPLEFT",panel,"TOPLEFT",9,-8)
  local clear=UI.CreateButton(panel,nil,Localise("weights.fixed.clear"),90,23,false); clear:SetPoint("TOPRIGHT",panel,"TOPRIGHT",-7,-5)
  local scroll=CreateFrame("ScrollFrame",nil,panel); scroll:SetPoint("TOPLEFT",panel,"TOPLEFT",5,-32); scroll:SetPoint("BOTTOMRIGHT",panel,"BOTTOMRIGHT",-15,5)
  local child=CreateFrame("Frame",nil,scroll); child:SetWidth(panel:GetWidth()-24); child:SetHeight(math.max(1,#choices*27)); scroll:SetScrollChild(child)
  local _,refresh=UI.CreateVerticalScrollBar(panel,scroll,child)
  local function setLink(link)
   fixedDraft[slot]=link
   collectDraft(); drawPage()
   if fixedPicker then fixedPicker:Hide() end
  end
  clear:SetScript("OnClick",function() setLink(nil) end)
  for index,choice in ipairs(choices) do
   local where=choice.where or ""
   local button=UI.CreateButton(child,nil,itemTitle(choice.link)..(where~="" and " · "..where or ""),panel:GetWidth()-34,24,false)
   button:SetPoint("TOPLEFT",child,"TOPLEFT",4,-(index-1)*27); button:SetPoint("TOPRIGHT",child,"TOPRIGHT",-4,-(index-1)*27)
   button:SetScript("OnClick",function() setLink(choice.link) end)
  end
  panel:Show(); refresh()
 end
 local function addInputRow(y,labelText,value,key,isTarget,width,relative)
  local row=CreateFrame("Frame",nil,content); row:SetPoint("TOPLEFT",content,"TOPLEFT",8,y); row:SetPoint("TOPRIGHT",content,"TOPRIGHT",-8,y); row:SetHeight(30)
  local label=makeLabel(row,labelText,12,UI.theme.text); label:SetPoint("LEFT",row,"LEFT",4,0); label:SetPoint("RIGHT",row,"RIGHT",-50,0); label:SetJustifyH("LEFT")
  local input=CreateFrame("EditBox",nil,row); input:SetSize(40,23); input:SetPoint("RIGHT",row,"RIGHT",-4,0); input:SetAutoFocus(false); input:SetJustifyH("RIGHT"); input:SetText(value or "0"); UI.ThemeFont(input,12,false); UI.StylePanel(input,UI.theme.bg3,UI.theme.border); input:SetTextInsets(5,5,0,0)
  if isTarget then targetFields[key]=input else fields[key]=input end
 end
 local function buildTabs(groups)
  clearTabs(); sectionTabs={}
  for _,group in ipairs(groups) do sectionTabs[#sectionTabs+1]={id=group.name,label=Localise(group.name),group=group} end
  sectionTabs[#sectionTabs+1]={id="targets",label=Localise("targets.heading")}
  sectionTabs[#sectionTabs+1]={id="fixed",label=Localise("weights.fixed.title")}
  local available=tabBar:GetWidth() or (page:GetWidth() or 800)-32; if available<1 then available=800 end
  local gap=4; local width=math.max(62,math.min(160,(available-gap*(#sectionTabs-1))/#sectionTabs))
  for index,section in ipairs(sectionTabs) do
   local button=UI.CreateButton(tabBar,nil,section.label,width,26,section.id==activeSection)
   button:SetPoint("LEFT",tabBar,"LEFT",(index-1)*(width+gap),0)
   button:SetScript("OnClick",function() collectDraft(); activeSection=section.id; drawPage() end)
   sectionButtons[#sectionButtons+1]=button
  end
 end
 local function renderFixed()
  local y=-8
  for _,entry in ipairs(fixedSlots) do
   local slot,slotKey=entry[1],entry[2]
   local row=CreateFrame("Frame",nil,content); row:SetPoint("TOPLEFT",content,"TOPLEFT",8,y); row:SetPoint("TOPRIGHT",content,"TOPRIGHT",-8,y); row:SetWidth(math.max(280,(content:GetWidth() or 600)-16)); row:SetHeight(34)
   local label=makeLabel(row,Localise(slotKey),12,UI.theme.text); label:SetPoint("LEFT",row,"LEFT",5,0)
   local buttonWidth=math.max(130,math.min(330,math.floor((row:GetWidth() or content:GetWidth() or 500)*0.58)))
   local button=UI.CreateButton(row,nil,itemTitle(fixedDraft[slot]),buttonWidth,27,false); button:SetPoint("RIGHT",row,"RIGHT",-3,0)
   label:SetPoint("RIGHT",button,"LEFT",-5,0)
   button:SetScript("OnClick",function() collectDraft(); collectAvailable(slot,button) end)
   y=y-36
  end
  content:SetHeight(math.max(1,-y+6))
 end
 local function renderTargetSection()
  local width=math.max(300,content:GetWidth() or 700); local columns=width>=700 and 2 or 1; local colWidth=(width-24)/columns; local rows=math.ceil(#targetSpecs/columns)
  for index,spec in ipairs(targetSpecs) do local col=(index-1)%columns; local line=math.floor((index-1)/columns); local row=CreateFrame("Frame",nil,content); row:SetPoint("TOPLEFT",content,"TOPLEFT",8+col*colWidth,-8-line*34); row:SetWidth(colWidth-8); row:SetHeight(30)
   local label=makeLabel(row,Localise(spec[2]),14,UI.theme.text); label:SetPoint("LEFT",row,"LEFT",4,0); label:SetPoint("RIGHT",row,"RIGHT",-50,0)
   local input=CreateFrame("EditBox",nil,row); input:SetSize(40,23); input:SetPoint("RIGHT",row,"RIGHT",-4,0); input:SetAutoFocus(false); input:SetJustifyH("RIGHT"); input:SetText(targetDraft[spec[1]] or "0"); UI.ThemeFont(input,12,false); UI.StylePanel(input,UI.theme.bg3,UI.theme.border); input:SetTextInsets(5,5,0,0); targetFields[spec[1]]=input
  end
  content:SetHeight(math.max(1,rows*34+12))
 end
 drawPage=function()
  clearContent()
  local class,name,scale=selectedScale(); currentClass,currentName=class,name
  profileButton:SetText(name or Localise("weights.no-profile")); refreshSetFlag(); refreshTooltipFlag()
  if not scale then content:SetHeight(1); refreshWeightScroll(); showStatus("weights.empty"); return end
  local groups=statGroups(scale)
  if not activeSection then activeSection=groups[1] and groups[1].name or "targets" end
  local exists=false; for _,section in ipairs(sectionTabs) do if section.id==activeSection then exists=true end end
  if not exists then activeSection=groups[1] and groups[1].name or "targets" end
  buildTabs(groups)
  if activeSection=="targets" then renderTargetSection()
  elseif activeSection=="fixed" then renderFixed()
  else
   local selectedGroup; for _,group in ipairs(groups) do if group.name==activeSection then selectedGroup=group end end
   local stats=selectedGroup and selectedGroup.stats or {}; local contentWidth=math.max(320,content:GetWidth() or 700); local columns=contentWidth>=690 and 2 or 1; local columnWidth=(contentWidth-28)/columns
   for index,stat in ipairs(stats) do
    local column=(index-1)%columns; local line=math.floor((index-1)/columns); local y=-8-line*33
    local row=CreateFrame("Frame",nil,content); row:SetPoint("TOPLEFT",content,"TOPLEFT",8+column*columnWidth,y); row:SetWidth(columnWidth-8); row:SetHeight(30)
    local label=makeLabel(row,Localise(stat),14,UI.theme.text); label:SetPoint("LEFT",row,"LEFT",4,0); label:SetPoint("RIGHT",row,"RIGHT",-50,0); label:SetJustifyH("LEFT")
    local input=CreateFrame("EditBox",nil,row); input:SetSize(40,23); input:SetPoint("RIGHT",row,"RIGHT",-4,0); input:SetAutoFocus(false); input:SetJustifyH("RIGHT"); input:SetText(weightDraft[stat] or "0"); UI.ThemeFont(input,12,false); UI.StylePanel(input,UI.theme.bg3,UI.theme.border); input:SetTextInsets(5,5,0,0); fields[stat]=input
   end
   content:SetHeight(math.max(1,math.ceil(#stats/columns)*33+12))
  end
  viewport:SetVerticalScroll(0); refreshWeightScroll(); showStatus(nil)
 end
 local function refreshProfileMenu()
  for _,child in ipairs(menuRows) do child:Hide(); child:SetParent(nil) end; menuRows={}
  local class=WeightsWatcher.playerClass; local names=WeightsWatcher.Services.settings:GetScaleNames(class); local _,selectedName=selectedScale()
  profileMenu:SetHeight(math.max(30,#names*28+8)); profileButton:SetText(selectedName or Localise("weights.no-profile"))
  for index,profileName in ipairs(names) do
   local entry=UI.CreateButton(profileMenu,nil,profileName,230,26,profileName==selectedName); entry:SetPoint("TOPLEFT",profileMenu,"TOPLEFT",5,-4-(index-1)*28); entry:SetPoint("TOPRIGHT",profileMenu,"TOPRIGHT",-5,-4-(index-1)*28)
   entry:SetScript("OnClick",function()
    if profileName~=currentName and currentName then collectDraft(); if not saveScale() then return end end
    WeightsWatcher.SetSelectedScale(profileName); profileMenu:Hide(); activeSection=nil; fillFromProfile(class,profileName,WeightsWatcher.Services.settings:GetWeightScales()[class][profileName]); drawPage(); refreshProfileMenu()
   end); menuRows[#menuRows+1]=entry
  end
 end
 saveScale=function()
  if not currentClass or not currentName then return false end
  collectDraft()
  local ok,err=WeightsWatcher.Services.settings:SaveProfileInputs(currentClass,currentName,weightDraft,targetDraft)
  if not ok then showStatus(err and err.localisationKey or "weights.invalid"); return false,err and err.code end
  local fixedOK,fixedErr=WeightsWatcher.Services.settings:SaveFixedItems(currentClass,currentName,fixedDraft)
  if not fixedOK then showStatus(fixedErr and fixedErr.localisationKey or "weights.fixed-items-invalid"); return false end
  showStatus("targets.saved",{profile=currentName}); return true
 end
 local function createProfile()
  local name=profileNameInput:GetText() or ""
  if currentName and not saveScale() then return end
  local ok,profileName=WeightsWatcher.Services.settings:CreateProfile(WeightsWatcher.playerClass,name,currentName)
  if not ok then showStatus(profileName and profileName.localisationKey or "weights.profile-name-invalid"); return end
  WeightsWatcher.SetSelectedScale(profileName); activeSection=nil; showCreate(false); drawPage(); refreshProfileMenu(); showStatus("weights.profile-created",{profile=currentName})
 end
 profileButton:SetScript("OnClick",function() refreshProfileMenu(); if profileMenu:IsShown() then profileMenu:Hide() else profileMenu:Show() end end)
 confirmProfile:SetScript("OnClick",createProfile); profileNameInput:SetScript("OnEnterPressed",function(self) createProfile(); self:ClearFocus() end); saveButton:SetScript("OnClick",saveScale)
 page:SetScript("OnShow",function()
  if not WeightsWatcher.Services or not WeightsWatcher.Services.settings then return end
  local class,name,scale=selectedScale(); fillFromProfile(class,name,scale); activeSection=nil; drawPage(); refreshProfileMenu()
 end)
 page:SetScript("OnSizeChanged",function() updateContentWidth(); if currentName then collectDraft(); drawPage() end end)
 return page
end
