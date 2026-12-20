-- Minimal deterministic Roblox model: lifecycle/state assertions, not a renderer.
local builtinTypeof = typeof
function typeof(value)
  if type(value) == "table" and value._type then return value._type end
  return builtinTypeof(value)
end
warn = function() end
local function signal()
  local listeners = {}
  return {
    Count = function() local count=0 for _ in pairs(listeners) do count+=1 end return count end,
    Connect = function(_, callback)
      local connection = { _type = "RBXScriptConnection", Connected = true }
      function connection:Disconnect() self.Connected = false listeners[self] = nil end
      listeners[connection] = callback
      return connection
    end,
    Fire = function(_, ...)
      local copy = table.clone(listeners)
      for connection, callback in pairs(copy) do
        if connection.Connected then callback(...) end
      end
    end,
  }
end
Enum = setmetatable({}, { __index = function(self, category)
  local values = setmetatable({}, { __index = function(group, name)
    local value = { _type = "EnumItem", Name = name, EnumType = group }
    rawset(group, name, value)
    return value
  end })
  rawset(self, category, values)
  return values
end })
Color3 = {}
function Color3.new(r,g,b)
  return { _type = "Color3", R=r, G=g, B=b, ToHSV = function() return 0.7,0.3,0.4 end }
end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3.fromHSV(h,s,v) return Color3.new(v,s,h) end
UDim = { new = function(s,o) return {Scale=s,Offset=o} end }
UDim2 = { new = function(xs,xo,ys,yo)
  return {_type="UDim2",X=UDim.new(xs or 0,xo or 0),Y=UDim.new(ys or 0,yo or 0)}
end }
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
Vector2 = {new=function(x,y) return {X=x,Y=y} end}
ColorSequence = {new=function(...) return {...} end}
TweenInfo = {new=function(...) return {...} end}
Font = {new=function(family,weight) return {_type="Font",Family=family,Weight=weight} end,fromEnum=function() return {Family="Gotham"} end}
local methods = {}
local all = {}
local signals = {Destroying=true,DescendantAdded=true,Activated=true,InputBegan=true,
  InputChanged=true,InputEnded=true,SelectionGained=true,SelectionLost=true,Focused=true,FocusLost=true,MouseButton1Click=true,MouseEnter=true,MouseLeave=true}
Instance = {}
function Instance.new(class)
  if class == "UIBlur" then error("Unsupported") end
  local object = {_type="Instance",_props={ClassName=class,Name=class,Visible=true,Position=UDim2.new(),
    Font=Enum.Font.Gotham,ZIndex=1,AbsoluteSize={X=580,Y=460},AbsolutePosition={X=0,Y=0}},
    _children={},_attributes={},_signals={}}
  setmetatable(object, {
    __index=function(self,key)
      if methods[key] then return methods[key] end
      if signals[key] then
        if not self._signals[key] then self._signals[key]=signal() end
        return self._signals[key]
      end
      return self._props[key]
    end,
    __newindex=function(self,key,value)
      if key=="Parent" then
        local old = self._props.Parent
        if old then local i=table.find(old._children,self) if i then table.remove(old._children,i) end end
        self._props.Parent=value
        if value then
          table.insert(value._children,self)
          local ancestor=value
          while ancestor do
            ancestor.DescendantAdded:Fire(self)
            ancestor=ancestor.Parent
          end
        end
      else self._props[key]=value end
    end,
  })
  table.insert(all,object)
  return object
end
function methods:IsA(class)
  return self.ClassName==class or class=="GuiObject" and
    table.find({"Frame","CanvasGroup","ScrollingFrame","TextButton","TextBox","TextLabel","ImageLabel","ImageButton"},self.ClassName)~=nil
    or class=="GuiButton" and (self.ClassName=="TextButton" or self.ClassName=="ImageButton")
end
function methods:GetChildren() return table.clone(self._children) end
function methods:GetDescendants()
  local out={}
  for _,child in ipairs(self._children) do
    table.insert(out,child)
    for _,desc in ipairs(child:GetDescendants()) do table.insert(out,desc) end
  end
  return out
end
function methods:FindFirstChild(name)
  for _,child in ipairs(self._children) do if child.Name==name then return child end end
end
function methods:FindFirstChildOfClass(class)
  for _,child in ipairs(self._children) do if child.ClassName==class then return child end end
end
function methods:SetAttribute(k,v) self._attributes[k]=v end
function methods:GetAttribute(k) return self._attributes[k] end
function methods:GetPropertyChangedSignal(name)
  if not self._signals[name] then self._signals[name]=signal() end
  return self._signals[name]
end
-- GuiObjects na posicao, do topo para baixo (por ZIndex): o input do
-- Roblox chega em todos os botoes sobrepostos, e o feedback so pode
-- clarear o do topo. A geometria do stub e plana (tudo 0,0/580,460),
-- entao a ordem vem do ZIndex; sem empate no cenario de teste.
function methods:GetGuiObjectsAtPosition(x, y)
  local out = {}
  for _, object in ipairs(self:GetDescendants()) do
    if object:IsA("GuiButton") then
      local visible = true
      local ancestor = object
      while ancestor do
        if ancestor.Visible == false then visible = false break end
        ancestor = ancestor.Parent
      end
      if visible then
        local pos = object.AbsolutePosition
        local size = object.AbsoluteSize
        if x >= pos.X and x <= pos.X + size.X and y >= pos.Y and y <= pos.Y + size.Y then
          table.insert(out, object)
        end
      end
    end
  end
  table.sort(out, function(a, b) return (a.ZIndex or 1) > (b.ZIndex or 1) end)
  return out
end
function methods:Destroy()
  if self._dead then return end
  self._dead=true
  self.Destroying:Fire()
  for _,child in ipairs(self:GetChildren()) do child:Destroy() end
  self.Parent=nil
  for _,sig in pairs(self._signals) do
    -- Connections belonging to instances disconnect with their owner.
    -- Global input connections must be explicitly removed by lifetimes.
  end
end
task = {delay=function(_,callback) return coroutine.create(callback) end,
  cancel=function(thread) coroutine.close(thread) end}
local udimMath = {}
udimMath.__add = function(a,b) return UDim2.new(a.X.Scale+b.X.Scale,a.X.Offset+b.X.Offset,a.Y.Scale+b.Y.Scale,a.Y.Offset+b.Y.Offset) end
udimMath.__sub = function(a,b) return UDim2.new(a.X.Scale-b.X.Scale,a.X.Offset-b.X.Offset,a.Y.Scale-b.Y.Scale,a.Y.Offset-b.Y.Offset) end
local makeDimension = UDim2.new
UDim2.new = function(...) return setmetatable(makeDimension(...),udimMath) end
NumberSequence = ColorSequence
ColorSequenceKeypoint = ColorSequence
function Color3.fromHex(s)
  return Color3.fromRGB(tonumber(s:sub(1,2),16),tonumber(s:sub(3,4),16),tonumber(s:sub(5,6),16))
end
local makeColor = Color3.new
function Color3.new(...)
  local c = makeColor(...)
  function c:ToHex() return string.format("%02X%02X%02X",math.round(self.R*255),math.round(self.G*255),math.round(self.B*255)) end
  return c
end
local root=Instance.new("Folder")
local input={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function() return nil end}
local deferTweens = false
local pendingTweens = {}
local services={CoreGui=root,UserInputService=input,GuiService={},Players={LocalPlayer=nil},
  TweenService={Create=function(_,object,_,properties)
    local tween={Completed=signal()}
    function tween:Cancel() pendingTweens[self] = nil end
    function tween:Destroy() end
    function tween:Finish()
      pendingTweens[self] = nil
      for key,value in pairs(properties) do object[key]=value end
      self.Completed:Fire()
    end
    function tween:Play()
      if deferTweens then pendingTweens[self] = true else self:Finish() end
    end
    return tween
  end}}
game={GetService=function(_,name) return services[name] end}
shared={}
local saved
local function getgenvMock() return shared end
getgenv = getgenvMock
shared.writefile = function(_,data) saved=data end
shared.readfile = function() return saved end
services.HttpService = {
  JSONEncode=function(_,data) services.snapshot=data return "json" end,
  JSONDecode=function() return services.snapshot end,
}

-- BUNDLE_FACTORY is replaced by the test runner.
local loadLibrary = BUNDLE_FACTORY
local function demo(ExodusUi)
  -- TEST_ALL_BODY
end
local ui=loadLibrary()
local window=ui:CreateWindow({Title="Exodus",Font="BuilderSans",Animations=false})
assert(window,"CreateWindow")
local tab=window:AddTab({Title="Main"})
local section=tab:AddSection("Settings")
local callbacks=0
local slider=section:AddSlider("slider",{Title="Slider",Min=0,Max=10,Step=3,Default=8})
assert(slider.Value==9,"initial snap")
slider:OnChanged(function() callbacks+=1 end)
slider:SetValue(6)
slider:SetValue(100)
assert(slider.Value==9,"clamp matches display")
slider:SetValue(100)
assert(callbacks==2,"unchanged value does not emit")
slider:SetValue(0/0)
assert(slider.Value==0,"NaN fallback")
local toggle=section:AddToggle("toggle",{Title="Toggle"})
toggle:SetValue(0)
assert(toggle.Value==false,"boolean normalization")
local number=section:AddNumber("number",{Title="Number",Min=0,Max=8,Step=3})
number:SetValue(100)
assert(number.Value==8,"number clamps after snapping")
local heldEvents={}
local binding=section:AddKeybind("hold",{
  Title="Hold", Default=Enum.KeyCode.F, Mode="Hold",
  Callback=function(value) table.insert(heldEvents,value) end,
})
input.InputBegan:Fire({KeyCode=Enum.KeyCode.F,UserInputType=Enum.UserInputType.Keyboard},false)
input.InputEnded:Fire({KeyCode=Enum.KeyCode.F,UserInputType=Enum.UserInputType.Keyboard})
assert(heldEvents[1]==true and heldEvents[2]==false,"hold callback press/release")
binding:SetEnabled(false)
input.InputBegan:Fire({KeyCode=Enum.KeyCode.F,UserInputType=Enum.UserInputType.Keyboard},false)
assert(#heldEvents==2,"disabled keybind")
binding:Destroy()
local keys={"Input","Dropdown","Segmented","Rate","Colorpicker","Keybind","Readout","ProgressBar","Checkbox","Stepper"}
for _,kind in ipairs(keys) do
  local handle=section["Add"..kind](section,kind,{Title=kind,Values={"A","B"}})
  assert(handle and ui.Options[kind]==handle,kind)
end
for _,kind in ipairs({"Label","Paragraph","Display","Alert","Divider"}) do
  assert(section["Add"..kind](section,{Title=kind}),kind)
end
local clicks=0
local button=section:AddButton({Title="Action",Callback=function() clicks+=1 end})
button:SetEnabled(false)
-- Find the actual clickable button inside its card.
for _,object in ipairs(section.Instance:GetDescendants()) do
  if object.Name=="Button" and object:IsA("TextButton") then object.Activated:Fire() end
end
assert(clicks==0,"disabled button")
local mini=window:AddMini("mini",{Title="Mini"})
assert(mini.Instance.Visible==false,"mini starts hidden")
mini:SetText("Renomeada")
assert(mini.Button.Text=="Renomeada","mini SetText renames it")
mini:SetEnabled(false)
assert(not mini:IsEnabled() and mini.Button.TextTransparency>0,"mini SetEnabled dims it")
mini:SetEnabled(true)
assert(mini:IsEnabled() and mini.Button.TextTransparency==0,"mini SetEnabled restores it")
mini:Show()
local dragPointer={UserInputType=Enum.UserInputType.Touch,Position={X=100,Y=100}}
mini.Button.InputBegan:Fire(dragPointer)
dragPointer.Position={X=120,Y=120}
input.InputChanged:Fire(dragPointer)
assert(mini:IsDragging(),"mini IsDragging during drag")
input.InputEnded:Fire(dragPointer)
assert(not mini:IsDragging(),"mini IsDragging ends on release")
mini:Hide()
window:Hide()
assert(window.Gui:FindFirstChild("Launcher").Visible,"reopen")
window:Show()
local footer=window:AddFooterButton({Id="custom",Title="Custom",Callback=function() clicks+=1 end})
footer:SetEnabled(false)
footer.Instance.Activated:Fire()
assert(clicks==0,"disabled footer")
footer:SetVisible(false)
window:_refreshFooter()
assert(not footer.Instance.Visible,"footer visibility preserved")
ui:RegisterAsset("color","rbxassetid://1")
local assets=ui:GetAsset("color")
assert(not assets.Recolorable)
-- Repeated creation/destruction must not retain global listeners or paint closures.
local baselineInput = input.InputBegan:Count() + input.InputChanged:Count() + input.InputEnded:Count()
local function paintCount()
  local count = 0
  for _ in pairs(window._paints) do count+=1 end
  return count
end
local baselinePaint = paintCount()
for index=1,100 do
  local temp=section:AddSlider("temp",{Title="Temporary"})
  temp:Destroy()
end
assert(not ui.Options.temp and paintCount()==baselinePaint,"no retained paint callbacks")
assert(input.InputBegan:Count()+input.InputChanged:Count()+input.InputEnded:Count()==baselineInput,"no retained input listeners")
local duplicate=section:AddToggle("toggle",{Title="Duplicate"})
assert(not duplicate and ui.Options.toggle==toggle,"duplicate does not unregister original")
local group=tab:AddGroup({Title="Advanced",Collapsible=true,Collapsed=true})
assert(group:IsCollapsed(),"collapsed group")
group:SetCollapsed(false)
assert(not group:IsCollapsed(),"group expands")
local filtered=group:AddToggle("filtered",{Title="Banana"})
group:SetFilter("apple")
assert(not filtered.Instance.Visible,"filter hides")
group:SetFilter("")
assert(filtered.Instance.Visible,"filter restores")
group:Destroy()
assert(not ui.Options.filtered,"group cleanup")
ui:RegisterAsset("tinted","rbxassetid://2",{Recolorable=true})
local colorTab=window:AddTab({Title="Color",Icon="color"})
local tintTab=window:AddTab({Title="Tint",Icon="tinted"})
local colored=colorTab.NavButton:FindFirstChild("IconHolder"):FindFirstChild("Icon")
assert(colored.ImageColor3.R==1 and colored.ImageColor3.G==1 and colored.ImageColor3.B==1,"colored assets stay white multiplier")
local second=window:AddTab({Title="Other"})
ui:CreateTheme("Custom",{Accent=Color3.new(1,0,0)})
ui:SetTheme("Custom")
window:SetFont("SourceSans")
local inputBox=ui.Options.Input.Instance:FindFirstChild("Input")
assert(inputBox.FontFace and inputBox.FontFace._type=="Font","font reaches input fields")
local tinted=tintTab.NavButton:FindFirstChild("IconHolder"):FindFirstChild("Icon")
assert(tinted.ImageColor3==ui:GetTheme().AccentLight,"recolorable image refreshes")
assert(colored.ImageColor3.R==1 and colored.ImageColor3.G==1,"colored asset remains unmodified after theme")
section:Destroy()
assert(next(ui.Options)==nil,"container destroys Options")
local other=second:AddSection("Other")
local alive=other:AddToggle("alive",{Title="Alive"})
window:Dialog({Title="Test"})
ui:Notify({Title="Notification"})
window:Destroy()
assert(ui.Options.alive==nil,"window destroys Options")
assert(root:FindFirstChild("ExodusUiOverlay"),"overlay survives individual window")
-- Reiniciar na mesma instancia: destruir a janela e criar outra com os
-- mesmos Ids tem que funcionar (nada de Id preso em Options).
local again = ui:CreateWindow({Title="Again"})
local againSection = again:AddTab({Title="Main"}):AddSection("S")
local againToggle = againSection:AddToggle("toggle",{Title="Toggle"})
assert(againToggle and ui.Options.toggle == againToggle,"recreate after destroy reuses Ids")
againToggle:SetValue(true)
assert(againToggle.Value == true,"recreated toggle works")
again:Destroy()
assert(ui.Options.toggle == nil,"recreated window cleanup")
ui:Destroy()
assert(#root:GetChildren()==0,"library destroys all guis")
assert(input.InputBegan:Count()==0 and input.InputChanged:Count()==0 and input.InputEnded:Count()==0,"all global input listeners released")
local old=loadLibrary()
local oldWindow=old:CreateWindow({Title="Old"})
local replacement=loadLibrary()
assert(old._destroyed and oldWindow._destroyed,"reload destroys previous instance")
replacement:Destroy()
-- Orphan detection must accept actual Instances.
local orphan=Instance.new("ScreenGui")
orphan.Name="ExodusUi"
orphan.Parent=root
local fresh=loadLibrary()
assert(orphan._dead,"orphan cleanup")
fresh:Destroy()
-- Executor com acesso a arquivo: o PNG embutido do cadeado resolve pelo
-- getcustomasset (mesmo caminho do logo). Sem isso o stub nao tem arquivo.
shared.getcustomasset = function(path) return "rbxasset://" .. path end
-- O Reiniciar do test-all chama loadLibrary() de novo: registra as
-- instancias para achar a nova depois do reload.
local instances = {}
local factory = loadLibrary
loadLibrary = function()
  local lib = factory()
  instances[#instances + 1] = lib
  return lib
end
local demoUi = loadLibrary()
demo(demoUi)
local win = demoUi._windows[1]
local opts = demoUi.Options
assert(not win.Instance.Visible and win.Gui:FindFirstChild("Launcher").Visible)
win.Gui:FindFirstChild("Launcher"):FindFirstChild("Reopen").Activated:Fire()
assert(win.Instance.Visible)
local function find(parent,name,text)
  for _,obj in ipairs(parent:GetDescendants()) do
    if obj.Name == name and (not text or obj.Text == text) then return obj end
  end
  error("Missing "..name.." "..tostring(text))
end
local function click(obj) obj.Activated:Fire() end
local function control(id,name) return find(opts[id].Instance,name) end
-- Topbar: botoes de acao no extremo direito, com contorno inteiro.
local actionsBar = find(win.Instance, "HeaderActions")
assert(actionsBar.Size.Y.Offset == 34, "actions bar leaves room for the button outline")
local actionsLayout = actionsBar:FindFirstChildOfClass("UIListLayout")
assert(actionsLayout.HorizontalAlignment == Enum.HorizontalAlignment.Right, "header actions align right")
assert(actionsLayout.VerticalAlignment == Enum.VerticalAlignment.Center, "header actions centred")
for _, action in ipairs(actionsBar:GetChildren()) do
  if action:IsA("TextButton") then
    assert(action:FindFirstChildOfClass("UIStroke"), "header action has an outline")
  end
end
-- _headers nao seta mais Position a mao (o layout manda).
local infoBtn = find(win.Instance, "Info")
assert(infoBtn.Position.X.Scale == 0, "header shortcut position comes from the layout")
-- Sidebar: a superficie nao tem contorno, os botoes de pagina tem.
local rail = find(win.Instance, "NavSurface")
assert(not rail:FindFirstChildOfClass("UIStroke"), "nav surface has no outline")
for _, tab in ipairs(win._tabs) do
  assert(tab.NavButton:FindFirstChildOfClass("UIStroke"), "page button has an outline")
end
assert(win.Instance:FindFirstChild("TitleBar"):FindFirstChild("Title").Font == Enum.Font.GothamBold)
assert(control("AutoFarm","Title").FontFace.Weight == Enum.FontWeight.SemiBold)
assert(control("AutoFarm","Description").Font == Enum.Font.Gotham)
local heading = find(win.Instance,"Heading")
local description = control("AutoFarm","Description")
assert(heading.TextColor3.B > heading.TextColor3.R and heading.TextTransparency > 0)
assert(description.TextColor3.B > description.TextColor3.R and description.TextTransparency > heading.TextTransparency)
assert(opts.WalkSpeed.Value == 32 and #win._tabs == 4)
assert(opts.InlineColor.Instance.Parent.Name == "InlineControls")
click(control("InlineColor", "OpenColor"))
click(find(find(root, "Dialog"), "Button", "Cancelar"))
assert(not opts.AutoFarm.Value)
local card = opts.AutoFarm.Instance
local clickArea = control("AutoFarm", "Click")
local track = control("AutoFarm", "Track")
local border = track:FindFirstChildOfClass("UIStroke")
local cardBorder = card.Parent:FindFirstChildOfClass("UIStroke")
local cardColor, cardOpacity = card.BackgroundColor3, card.BackgroundTransparency
local restingCardBorder = cardBorder.Transparency
assert(clickArea.Parent == track and border and not clickArea:FindFirstChildOfClass("UIStroke"))
local press = {UserInputType=Enum.UserInputType.MouseButton1}
local resting = border.Transparency
clickArea.InputBegan:Fire(press)
assert(border.Transparency < resting, "press highlights the switch")
assert(cardBorder.Transparency == restingCardBorder, "press on the switch leaves the card border alone")
assert(card.BackgroundColor3 == cardColor and card.BackgroundTransparency == cardOpacity)
clickArea.InputEnded:Fire(press)
assert(border.Transparency == resting)
-- Clique no FUNDO do card: alterna o toggle e clareia o contorno do card.
local background = control("AutoFarm", "Background")
assert(background and background.Parent == card, "toggle has a full-card background click area")
background.InputBegan:Fire(press)
assert(cardBorder.Transparency < restingCardBorder, "press on the card background brightens the card border")
assert(border.Transparency == resting, "press on the background leaves the switch border alone")
background.InputEnded:Fire(press)
assert(cardBorder.Transparency == restingCardBorder)
click(background)
assert(opts.AutoFarm.Value and control("AutoFarm", "Thumb").Position.X.Scale == 1)
click(background)
assert(not opts.AutoFarm.Value)
click(clickArea)
assert(opts.AutoFarm.Value and control("AutoFarm", "Thumb").Position.X.Scale == 1)
click(clickArea)
assert(not opts.AutoFarm.Value)
click(control("AutoFarm","Expand"))
assert(opts.AutoFarm:IsExpanded() and not opts.AutoFarm.Value)
click(control("Nested","Click"))
assert(opts.Nested.Value)
click(control("Enabled","Click"))
click(control("Amount","Increase"))
assert(not opts.Enabled.Value and opts.Amount.Value == 6)
click(control("Amount","Decrease"))
assert(opts.Amount.Value == 4)
local function edit(obj,str)
  obj.Text=str
  obj.FocusLost:Fire()
end
edit(control("PlayerName","Input"),"Alex")
edit(control("Delay","Number"),"2.5")
assert(opts.PlayerName.Value=="Alex" and opts.Delay.Value==2.5)
local drag={UserInputType=Enum.UserInputType.Touch,Position={X=290,Y=0}}
control("WalkSpeed","SliderHit").InputBegan:Fire(drag)
assert(opts.WalkSpeed.Value==50)
input.InputEnded:Fire(drag)
local rail = control("WalkSpeed", "Rail")
local trackStroke = rail:FindFirstChildOfClass("UIStroke")
assert(rail.Size.X.Scale == 1 and trackStroke and trackStroke.Transparency < 1)
opts.WalkSpeed:SetValue(0)
assert(rail:FindFirstChild("Fill").Size.X.Scale == 0 and rail.Size.X.Scale == 1)
opts.WalkSpeed:SetValue(50)
edit(control("Search","Input"),"Volume")
assert(not opts.Amount.Instance.Visible)
edit(control("Search","Input"),"")
assert(opts.Amount.Instance.Visible)
click(control("Shortcut","Keybind"))
input.InputBegan:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.G},false)
assert(opts.Shortcut.Value==Enum.KeyCode.G)
input.InputBegan:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.G},false)
assert(opts.Status.Value=="ON")
click(control("Target","Dropdown"))
assert(control("Target","Options").Visible)
click(find(opts.Target.Instance,"Option","Boss"))
assert(opts.Target.Value=="Boss" and not control("Target","Options").Visible)
click(control("Target","Dropdown"))
assert(control("Target","Options").Visible)
input.InputBegan:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.Escape},false)
assert(not control("Target","Options").Visible,"dropdown closes on Escape")
click(control("Target","Dropdown"))
assert(control("Target","Options").Visible)
input.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=700,Y=500}},false)
assert(not control("Target","Options").Visible,"dropdown closes on outside click")
click(control("Modes","Dropdown"))
click(find(opts.Modes.Instance,"Option","Evento"))
assert(table.find(opts.Modes.Value,"Evento"))
click(control("Modes","Dropdown"))
click(find(opts.Team.Instance,"Segment","Azul"))
assert(opts.Team.Value=="Azul")
click(control("Rating","Star"))
assert(opts.Rating.Value==1)
local initial=opts.Tint.Value
for _,exit in ipairs({"Cancelar","Backdrop","Escape","Aplicar"}) do
  click(control("Tint","OpenColor"))
  local box=find(root,"Dialog")
  for _,name in ipairs({"SV","Hue"}) do
    local touch={UserInputType=Enum.UserInputType.Touch,Position={X=290,Y=230}}
    local area = find(box,name)
    local target = area:FindFirstChild("SliderHit") or area
    target.InputBegan:Fire(touch)
    input.InputEnded:Fire(touch)
  end
  edit(find(box,"Hex"),"invalid")
  click(find(box,"Button","Aplicar"))
  assert(box.Parent and opts.Tint.Value==initial)
  edit(find(box,"Hex"),"#F02040")
  local touch={UserInputType=Enum.UserInputType.Touch,Position={X=290,Y=0}}
  find(find(box,"Alpha"),"SliderHit").InputBegan:Fire(touch)
  input.InputEnded:Fire(touch)
  if exit=="Backdrop" then click(find(root,"Backdrop"))
  elseif exit=="Escape" then input.InputBegan:Fire({KeyCode=Enum.KeyCode.Escape},false)
  else click(find(box,"Button",exit)) end
  assert(not box.Parent)
  if exit~="Aplicar" then assert(opts.Tint.Value==initial and opts.Tint:GetTransparency()==0) end
end
assert(opts.Tint.Value:ToHex()=="F02040" and opts.Tint:GetTransparency()==.5)
click(control("ShowMini","Click"))
local mini=find(root,"Mini_Quick")
assert(mini.Visible and find(mini,"ActionButton").Text=="OFF")
click(find(mini,"ActionButton"))
assert(opts.Enabled.Value and find(mini,"ActionButton").Text=="ON")
click(find(win.Instance,"Button","Alternar pílula"))
assert(find(root,"Mini_Pill").Visible)
local locked = opts.LockedFeature
assert(locked:IsLocked() and find(locked.Instance, "Locked").Visible)
local lockLayer = find(locked.Instance, "Locked")
assert(lockLayer.BackgroundTransparency < 1 and find(lockLayer, "LockIcon"), "locked overlay covers the card with a lock")
-- Cinza escuro no bloqueio.
assert(lockLayer.BackgroundColor3.R < 0.2 and lockLayer.BackgroundTransparency == 0.3, "locked overlay is dark grey")
-- O cadeado e um asset de imagem, nao um vetor desenhado.
local lockIcon = find(lockLayer, "LockIcon")
assert(lockIcon:FindFirstChildOfClass("ImageLabel"), "lock is a real image asset")
-- Filhos de verdade trancam junto com o pai; o sempre-visivel nao.
assert(opts.UnlockedChild:IsLocked() and find(opts.UnlockedChild.Instance, "Locked").Visible, "folded child locks with its parent")
assert(not opts.SharedChild:IsLocked(), "always-visible child is not locked with the parent")
-- Filhos: sem margem gigante no fim; sempre-visivel igual ao dobrado.
local function bodyPadding(body)
  for _, child in ipairs(body:GetChildren()) do
    if child.ClassName == "UIPadding" then return child end
  end
  return nil
end
local foldedBody = opts.UnlockedChild.Instance.Parent
local inlineBody = opts.SharedChild.Instance.Parent
local foldedPad = bodyPadding(foldedBody)
local inlinePad = bodyPadding(inlineBody)
assert(foldedPad and foldedPad.PaddingTop.Offset == 0 and foldedPad.PaddingBottom.Offset == 0, "folded children have no end margin")
assert(inlinePad and inlinePad.PaddingTop.Offset == 0 and inlinePad.PaddingBottom.Offset == 0, "always-visible children have no end margin")
assert(foldedPad.PaddingLeft.Offset == inlinePad.PaddingLeft.Offset and foldedPad.PaddingRight.Offset == inlinePad.PaddingRight.Offset, "children share the same indent")
assert(opts.UnlockedChild.Instance.Size.Y.Offset == opts.SharedChild.Instance.Size.Y.Offset, "folded and always-visible children are the same height")
-- Expandir e recolher usam a mesma duracao: a altura anima junto.
-- (O corpo dobrado do AutoFarm: Nested + Interval, 44 + 44 + gap 6.)
local autoBody = opts.Nested.Instance.Parent
local expandConstraint = autoBody:FindFirstChildOfClass("UISizeConstraint")
assert(expandConstraint and autoBody.ClipsDescendants, "folded children animate their height")
opts.AutoFarm:SetExpanded(false)
assert(expandConstraint.MaxSize.Y == 0, "collapsed children have zero height")
opts.AutoFarm:SetExpanded(true)
assert(expandConstraint.MaxSize.Y == 94, "expanded children size to their content")
assert(autoBody.Visible, "expanded children are visible")
assert(control("Amount", "Number").TextXAlignment == Enum.TextXAlignment.Center, "stepper value centred")
assert(control("Status", "Value").AutomaticSize == Enum.AutomaticSize.X, "readout value is content-sized")
local stars = find(opts.Rating.Instance, "Stars")
assert(stars.AnchorPoint.X == 0.5 and stars.Position.X.Scale == 0.5, "rate stars centred")
assert(find(win.Instance, "Image") and find(win.Instance, "Spacer"), "test-all has AddImage and AddSpacer")
assert(win.Instance:FindFirstChild("Footer"):IsA("ScrollingFrame"), "footer scrolls")
assert(find(win.Instance, "FooterLine").Position.X.Offset == 12, "footer divider spans the nav too")
local defaultWin = demoUi:CreateWindow({Title = "DefaultVisible"})
assert(defaultWin.Instance.Visible, "Visible defaults to true")
defaultWin:Destroy()
-- Clique de verdade no switch: o input chega no switch E no fundo do
-- card; so o switch (topo) pode clarear. Janela limpa: so o switch tem
-- ZIndex 2, entao o stub (geometria plana) resolve o topo por ele.
local topWin = demoUi:CreateWindow({Title = "Topmost"})
local topToggle = topWin:AddTab({Title = "Main"}):AddSection("S"):AddToggle("top", {Title = "Top"})
local topCard = topToggle.Instance
local topClick, topBackground, topTrack = nil, nil, nil
for _, object in ipairs(topCard:GetDescendants()) do
  if object.Name == "Click" then topClick = object end
  if object.Name == "Background" then topBackground = object end
  if object.Name == "Track" then topTrack = object end
end
local topTrackBorder = topTrack:FindFirstChildOfClass("UIStroke")
local topCardBorder = topCard:FindFirstChildOfClass("UIStroke")
local topResting = topTrackBorder.Transparency
local topCardResting = topCardBorder.Transparency
local realClick = {UserInputType = Enum.UserInputType.MouseButton1, Position = {X = 100, Y = 100}}
topClick.InputBegan:Fire(realClick)
topBackground.InputBegan:Fire(realClick)
assert(topTrackBorder.Transparency < topResting, "real switch press brightens the track")
assert(topCardBorder.Transparency == topCardResting, "real switch press leaves the card border alone")
topClick.InputEnded:Fire(realClick)
topBackground.InputEnded:Fire(realClick)
assert(topTrackBorder.Transparency == topResting, "switch border rests after release")
topWin:Destroy()
click(control("LockedFeature", "Click"))
assert(not locked.Value)
click(control("LockedFeature", "Expand"))
assert(locked:IsExpanded())
-- Filho de verdade trancado junto: clicar nao muda nada.
click(control("UnlockedChild", "Click"))
assert(not opts.UnlockedChild.Value, "locked child does not toggle")
locked:SetLocked(false)
assert(not opts.UnlockedChild:IsLocked(), "unlocking the parent unlocks the child")
click(control("UnlockedChild", "Click"))
assert(opts.UnlockedChild.Value)
assert(opts.SharedChild.Instance.Parent.Name == "InlineChildren" and opts.SharedChild.Instance.Parent.Visible)
click(find(opts.TriggerMode3.Instance, "Segment", "Auto"))
assert(opts.TriggerMode3.Value == "Auto")
click(find(opts.RateMode.Instance, "Segment", "MS"))
edit(control("RateMode", "ValueInput"),"125")
assert(opts.RateInterval.Value == 125 and opts.RatePerSecond.Value == 12)
click(find(opts.RateMode.Instance, "Segment", "Auto"))
assert(not control("RateMode", "ValueInput").TextEditable)
click(find(win.Instance, "Button", "Mostrar painel manual"))
local manual = find(root, "Mini_Manual")
local action = find(manual, "ActionButton")
local pointer = {UserInputType=Enum.UserInputType.Touch, Position={X=120,Y=120}}
action.InputBegan:Fire(pointer)
assert(opts.Status.Value == "Pressionado")
input.InputEnded:Fire(pointer)
assert(opts.Status.Value == "Solto")
local header = find(manual, "DragHeader")
header.InputBegan:Fire(pointer)
pointer.Position = {X=140,Y=150}
input.InputChanged:Fire(pointer)
input.InputEnded:Fire(pointer)
assert(manual.Position.X.Scale == 0)
opts["Manual.Square"]:SetValue(true)
opts["Manual.Scale"]:SetValue(150)
opts["Manual.Transparency"]:SetValue(75)
assert(manual:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 5)
assert(manual.Size.X.Offset == 252 and action.BackgroundTransparency == 0.75)
opts["Manual.Locked"]:SetValue(true)
local position = manual.Position
header.InputBegan:Fire(pointer)
pointer.Position = {X=180,Y=180}
input.InputChanged:Fire(pointer)
input.InputEnded:Fire(pointer)
assert(manual.Position == position)
opts["Manual.Locked"]:SetValue(false)
local mouse = {UserInputType=Enum.UserInputType.MouseButton1, Position={X=0,Y=0}}
header.InputBegan:Fire(mouse)
input.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement, Position={X=12,Y=20}})
input.InputEnded:Fire(mouse)
assert(manual.Position ~= position, "mouse can drag after unlocking")
click(find(win.Instance, "Button", "Mostrar seletor flutuante"))
local modes = find(find(root, "Mini_Modes"), "ActionButton")
click(modes)
assert(modes.Text:find("Toggle",1,true))
click(modes)
assert(modes.Text:find("Auto",1,true))
click(find(win.Instance,"Button","Mostrar Dialog"))
click(find(find(root,"Dialog"),"Button","OK"))
click(find(win.Instance, "Button", "Editar no modal"))
local editor = find(root, "Dialog")
assert(find(editor, "DialogBody"):IsA("ScrollingFrame") and opts.ModalSize.Value == 48)
click(find(editor, "Button", "Ler valores"))
assert(find(editor, "Content").Text == "Valor atual: 48")
edit(control("ModalTitle", "Input"), "Título atualizado")
assert(find(editor, "Title").Text == "Título atualizado")
click(control("ModalColor", "OpenColor"))
local overlay = root:FindFirstChild("ExodusUiOverlay")
local picker
for _, holder in ipairs(overlay:GetChildren()) do
  local box = holder:FindFirstChild("Dialog")
  if box and box ~= editor then picker = box end
end
assert(picker and not editor.Parent.Interactable, "nested picker suspends parent")
edit(find(picker, "Hex"), "#8090F0")
click(find(picker, "Button", "Aplicar"))
assert(not picker.Parent and editor.Parent.Interactable)
assert(find(editor, "Title").TextColor3:ToHex() == "8090F0")
click(find(editor, "Button", "Limpar"))
assert(opts.ModalSize.Value == 0)
click(find(editor, "Button", "Concluir"))
assert(not editor.Parent and opts.ModalSize == nil)
click(find(win.Instance,"Button","Notificar"))
click(find(root,"Dismiss"))
click(find(win.Instance,"Collapse"))
click(find(win.Instance,"Config"))
assert(win._selectedTab.Title=="Config")
click(find(win.Instance,"Button","Salvar config"))
assert(saved)
opts.AutoFarm:SetExpanded(false)
opts.Tint:SetTransparency(0)
opts.Amount:SetValue(16)
click(find(win.Instance,"Button","Carregar config"))
assert(opts.Amount.Value==4 and opts.AutoFarm:IsExpanded() and opts.Tint:GetTransparency()==.5)
click(find(win.Instance,"Button","Trocar tema"))
assert(demoUi:GetTheme().Name=="Roxo")
local tint = Color3.fromRGB(180, 205, 250)
win:SetTextColor(tint)
opts.Enabled:SetTextColor(Color3.fromRGB(160, 200, 240), "Title")
click(find(win.Instance,"Button","Voltar ao tema Exodus"))
assert(control("Enabled","Title").TextColor3:ToHex() == "A0C8F0")
assert(control("AutoFarm","Title").TextColor3 == tint)
click(find(win.Instance,"Info"))
assert(win._selectedTab.Title=="Info")
click(win._tabs[2].NavButton)
click(find(win.Instance,"Button","Restaurar valores"))
local function finishTweens()
  while next(pendingTweens) do
    for tween in pairs(table.clone(pendingTweens)) do
      if pendingTweens[tween] then tween:Finish() end
    end
  end
end
deferTweens = true
click(find(win.Instance,"Minimize"))
assert(win.Instance.Visible, "hide completes with fade")
win:Show()
finishTweens()
assert(win.Instance.Visible, "reopening cancels stale hide")
click(find(win.Instance,"Minimize"))
finishTweens()
assert(not win.Instance.Visible)
click(find(win.Gui,"Reopen"))
finishTweens()
deferTweens = false
assert(win.Instance.Visible)
click(find(win.Instance,"FooterButton_reload"))
local newUi = instances[#instances]
assert(newUi and newUi ~= demoUi, "reload loads a fresh library instance")
local reloaded = newUi._windows[1]
assert(win._destroyed and reloaded ~= win and reloaded.Instance.Visible)
assert(#newUi._windows == 1 and newUi.Options.WalkSpeed.Value == 32)
click(find(reloaded.Instance,"FooterButton_close"))
assert(reloaded._destroyed and next(newUi.Options)==nil)
newUi:Destroy()
demoUi:Destroy()
assert(input.InputBegan:Count()==0 and input.InputChanged:Count()==0 and input.InputEnded:Count()==0)
print("Runtime lifecycle/state and test-all checks passed")
