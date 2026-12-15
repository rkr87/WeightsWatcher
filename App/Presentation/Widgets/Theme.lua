local addonName, private = ...
local ns = type(private) == "table" and private or _G.WeightsWatcherPrivate
setfenv(1, ns)

-- Presentation components mirror PrioCast's theme; bundled fonts retain their SIL Open Font License.
WeightsWatcher.UITheme={}
local UI=WeightsWatcher.UITheme
UI.theme={
 bg={0.10,0.10,0.10,0.96}, bg2={0.13,0.13,0.13,1}, bg3={0.07,0.07,0.07,1},
 border={0.22,0.22,0.22,1}, accent={0.18,0.62,0.42}, accentHover={0.30,0.78,0.56},
 text={0.92,0.92,0.92}, white={0.94,0.94,0.94}, muted={0.55,0.55,0.55},
 success={0.16,0.78,0.36}, danger={0.92,0.48,0.42}, error={1,0.3,0.25}, warningOrange={1,0.54,0.12,1},
}
local theme=UI.theme
local boldFont='Interface\\AddOns\\WeightsWatcher\\App\\Presentation\\Fonts\\PTSansNarrow-Bold.ttf'

function UI.ThemeFont(object,size,bold)
 if not object or not object.SetFont then return end
 local ok=pcall(object.SetFont,object,boldFont,size or 14,'')
 if not ok and object.SetFontObject then pcall(object.SetFontObject,object,GameFontNormal) end
end
function UI.StylePanel(frame,fill,edge)
 if not frame or not frame.SetBackdrop then return end
 pcall(function()
  frame:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8x8',edgeFile='Interface\\Buttons\\WHITE8x8',edgeSize=1,insets={left=1,right=1,top=1,bottom=1}})
  local bg=fill or theme.bg; local border=edge or theme.border
  frame:SetBackdropColor(bg[1],bg[2],bg[3],bg[4] or 1)
  frame:SetBackdropBorderColor(border[1],border[2],border[3],border[4] or 1)
 end)
end
function UI.CreateButton(parent,name,text,width,height,active)
 local button=CreateFrame('Button',name,parent,'UIPanelButtonTemplate')
 if width then button:SetWidth(width) end; if height then button:SetHeight(height) end
 pcall(function()
  if button.SetNormalTexture then button:SetNormalTexture('') end
  if button.SetPushedTexture then button:SetPushedTexture('') end
  if button.SetHighlightTexture then button:SetHighlightTexture('') end
  if button.SetDisabledTexture then button:SetDisabledTexture('') end
  if button.Left then button.Left:Hide() end; if button.Middle then button.Middle:Hide() end; if button.Right then button.Right:Hide() end
 end)
 button._wwActive=active and true or false
 local font=button.GetFontString and button:GetFontString()
 if font then UI.ThemeFont(font,14,true); font:SetTextColor(theme.white[1],theme.white[2],theme.white[3]) end
 if text and button.SetText then button:SetText(text) end
 local function paint(hover)
  local fill=button._wwActive and (hover and theme.success or theme.accent) or (hover and theme.accent or theme.bg2)
  local edge=button._wwActive and theme.accent or (hover and theme.accentHover or theme.border)
  UI.StylePanel(button,fill,edge)
 end
 paint(false)
 if button.HookScript then button:HookScript('OnEnter',function() paint(true) end); button:HookScript('OnLeave',function() paint(false) end) end
 return button
end
function UI.SetButtonActive(button,active)
 if not button then return end
 button._wwActive=active and true or false
 UI.StylePanel(button,button._wwActive and theme.accent or theme.bg2,button._wwActive and theme.accent or theme.border)
end
function UI.StyleCheckBox(box,checked,hover)
 if not box then return end
 local fill=checked and theme.accent or theme.bg2
 local edge=checked and theme.accent or theme.border
 if hover then fill=checked and theme.success or theme.accent; edge=theme.accentHover end
 UI.StylePanel(box,fill,edge)
end
function UI.CreateCloseButton(parent,name)
 local button=CreateFrame('Button',name,parent)
 button:SetSize(22,22)
 local icon=button:CreateFontString(nil,'OVERLAY','GameFontNormalLarge')
 icon:SetPoint('CENTER',0,1); icon:SetText('X'); UI.ThemeFont(icon,16,true); icon:SetTextColor(theme.accent[1],theme.accent[2],theme.accent[3])
 if button.HookScript then
  button:HookScript('OnEnter',function() icon:SetTextColor(theme.danger[1],theme.danger[2],theme.danger[3]) end)
  button:HookScript('OnLeave',function() icon:SetTextColor(theme.accent[1],theme.accent[2],theme.accent[3]) end)
 end
 return button
end
local function hideScrollArrow(arrow)
 if not arrow then return end
 if arrow.EnableMouse then arrow:EnableMouse(false) end
 if arrow.SetAlpha then arrow:SetAlpha(0) end
 if arrow.Hide then arrow:Hide() end
 if arrow.GetRegions then for _,region in ipairs({arrow:GetRegions()}) do if region.SetAlpha then region:SetAlpha(0) end; if region.Hide then region:Hide() end end end
 if arrow.HookScript and not arrow._wwHideScrollButtonHook then
  arrow._wwHideScrollButtonHook=true
  arrow:HookScript('OnShow',function(self) if self.EnableMouse then self:EnableMouse(false) end; if self.SetAlpha then self:SetAlpha(0) end; self:Hide() end)
 end
end
local function themeNativeScrollBar(scroll)
 if not scroll or not scroll.GetName then return nil end
 local name=scroll:GetName(); local bar=name and _G[name..'ScrollBar']
 if not bar then return nil end
 if bar.SetWidth then bar:SetWidth(10) end
 if bar.ClearAllPoints then bar:ClearAllPoints() end
 if bar.SetPoint then bar:SetPoint('TOPLEFT',scroll,'TOPRIGHT',8,0); bar:SetPoint('BOTTOMLEFT',scroll,'BOTTOMRIGHT',8,0) end
 UI.StylePanel(bar,theme.bg2,theme.border)
 local thumb=(bar.GetName and _G[(bar:GetName() or '')..'ThumbTexture']) or (bar.GetThumbTexture and bar:GetThumbTexture())
 if not thumb and bar.GetRegions then for _,region in ipairs({bar:GetRegions()}) do local rname=region and region.GetName and region:GetName() or ''; if rname:lower():find('thumb',1,true) then thumb=region; break end end end
 if thumb then if thumb.SetTexture then thumb:SetTexture('Interface\\Buttons\\WHITE8x8') end; if thumb.SetVertexColor then thumb:SetVertexColor(theme.accent[1],theme.accent[2],theme.accent[3],1) end end
 local function hideArrows()
  local bases={name or '',bar.GetName and bar:GetName() or (name and name..'ScrollBar') or ''}
  for _,base in ipairs(bases) do for _,suffix in ipairs({'ScrollUpButton','ScrollDownButton','UpButton','DownButton'}) do hideScrollArrow(_G[base..suffix]) end end
  if scroll.GetChildren then
   for _,child in ipairs({scroll:GetChildren()}) do
    local childName=child.GetName and child:GetName() or ''
    if childName:find('ScrollUpButton',1,true) or childName:find('ScrollDownButton',1,true) then hideScrollArrow(child) end
   end
  end
  local seen={}
  local function scan(parent,depth)
   if not parent or depth>6 or seen[parent] or not parent.GetChildren then return end
   seen[parent]=true
   for _,child in ipairs({parent:GetChildren()}) do
    local childName=child.GetName and child:GetName() or ''; local objectType=child.GetObjectType and child:GetObjectType() or ''
    if objectType=='Button' or childName:find('ScrollUpButton',1,true) or childName:find('ScrollDownButton',1,true) then hideScrollArrow(child) end
    scan(child,depth+1)
   end
  end
  scan(bar,0)
  if bar.GetRegions then for _,region in ipairs({bar:GetRegions()}) do if region~=thumb and region.GetObjectType and region:GetObjectType()=='Texture' then if region.SetAlpha then region:SetAlpha(0) end; if region.Hide then region:Hide() end end end end
 end
 local function refresh()
  if ScrollFrame_UpdateScrollChildRect then ScrollFrame_UpdateScrollChildRect(scroll) end
  local range=scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or 0
  if range and range>1 then bar:Show() else bar:Hide() end
  hideArrows()
 end
 local function move(delta)
  local range=scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or 0
  local offset=scroll.GetVerticalScroll and scroll:GetVerticalScroll() or 0
  if scroll.SetVerticalScroll then scroll:SetVerticalScroll(math.max(0,math.min(range,offset-(delta or 0)*44))) end
 end
 if scroll.EnableMouseWheel then scroll:EnableMouseWheel(true); scroll:SetScript('OnMouseWheel',function(_,delta) move(delta) end) end
 if scroll.HookScript then scroll:HookScript('OnShow',refresh); scroll:HookScript('OnSizeChanged',refresh); scroll:HookScript('OnVerticalScroll',refresh) end
 if bar.HookScript then bar:HookScript('OnShow',hideArrows) end
 hideArrows(); refresh()
 return bar,refresh
end
function UI.CreateVerticalScrollBar(parent, scroll, content)
	local native, nativeRefresh = themeNativeScrollBar(scroll)
	if native then
		if content and content.EnableMouseWheel then
			content:EnableMouseWheel(true)
			content:SetScript('OnMouseWheel', function(_, delta)
				local range = scroll.GetVerticalScrollRange and scroll:GetVerticalScrollRange() or 0
				local offset = scroll.GetVerticalScroll and scroll:GetVerticalScroll() or 0
				if scroll.SetVerticalScroll then scroll:SetVerticalScroll(math.max(0, math.min(range, offset - delta * 44))) end
			end)
		end
		return native, nativeRefresh
	end
	local track=CreateFrame('Frame',nil,parent)
	track:SetWidth(10)
	track:SetPoint('TOPLEFT',scroll,'TOPRIGHT',8,0)
	track:SetPoint('BOTTOMLEFT',scroll,'BOTTOMRIGHT',8,0)
	UI.StylePanel(track,theme.bg2,theme.border)
	local slider=CreateFrame('Slider',nil,parent)
	slider:SetWidth(10)
 slider:SetPoint('TOPLEFT',track,'TOPLEFT',0,0)
 slider:SetPoint('BOTTOMRIGHT',track,'BOTTOMRIGHT',0,0)
 slider:SetOrientation('VERTICAL')
 slider:SetValueStep(28)
 slider:SetMinMaxValues(0,0)
 if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
 local thumb=slider:CreateTexture(nil,'OVERLAY')
 thumb:SetTexture('Interface\\Buttons\\WHITE8x8')
 thumb:SetVertexColor(theme.accent[1],theme.accent[2],theme.accent[3],1)
 thumb:SetSize(10,46)
 slider:SetThumbTexture(thumb)
 local function refresh()
  local viewport=scroll:GetHeight() or 0
  local contentHeight=content:GetHeight() or 0
  local maximum=math.max(0,contentHeight-viewport)
  slider:SetMinMaxValues(0,maximum)
  slider:SetValue(math.max(0,math.min(maximum,scroll:GetVerticalScroll() or 0)))
  local thumbHeight=contentHeight>0 and math.max(22,math.floor(viewport*viewport/contentHeight)) or 46
  thumb:SetHeight(math.min(math.max(22,viewport),thumbHeight))
  if maximum>0 then track:Show(); slider:Show() else track:Hide(); slider:Hide() end
 end
 local function move(delta)
  local maximum=math.max(0,(content:GetHeight() or 0)-(scroll:GetHeight() or 0))
  slider:SetValue(math.max(0,math.min(maximum,(scroll:GetVerticalScroll() or 0)-delta*44)))
 end
 slider:SetScript('OnValueChanged',function(_,value) scroll:SetVerticalScroll(value) end)
 scroll:EnableMouseWheel(true)
 scroll:SetScript('OnMouseWheel',function(_,delta) move(delta) end)
 if content.EnableMouseWheel then content:EnableMouseWheel(true); content:SetScript('OnMouseWheel',function(_,delta) move(delta) end) end
 scroll:SetScript('OnVerticalScroll',function(_,offset) slider:SetValue(offset or 0); refresh() end)
 scroll:SetScript('OnSizeChanged',refresh)
 content:SetScript('OnSizeChanged',refresh)
 scroll:HookScript('OnShow',refresh)
 return slider,refresh
end
function UI.CreateScrollFrame(parent,name)
 local scroll=CreateFrame('ScrollFrame',name,parent,'FauxScrollFrameTemplate')
 return scroll
end
