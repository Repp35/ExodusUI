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
Font = {new=function() return {_type="Font"} end}
local methods = {}
local all = {}
local signals = {Destroying=true,DescendantAdded=true,Activated=true,InputBegan=true,
  InputChanged=true,InputEnded=true,FocusLost=true,MouseButton1Click=true,MouseEnter=true,MouseLeave=true}
Instance = {}
function Instance.new(class)
  if class == "UIBlur" then error("Unsupported") end
  local object = {_type="Instance",_props={ClassName=class,Name=class,Visible=true,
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
    table.find({"Frame","ScrollingFrame","TextButton","TextBox","TextLabel","ImageLabel","ImageButton"},self.ClassName)~=nil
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
local root=Instance.new("Folder")
local input={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),GetFocusedTextBox=function() return nil end}
local services={CoreGui=root,UserInputService=input,GuiService={},Players={LocalPlayer=nil},
  TweenService={Create=function(_,object,_,properties)
    local tween={Completed=signal()}
    function tween:Cancel() end
    function tween:Destroy() end
    function tween:Play()
      for key,value in pairs(properties) do object[key]=value end
      self.Completed:Fire()
    end
    return tween
  end}}
game={GetService=function(_,name) return services[name] end}
shared={}
-- BUNDLE_FACTORY is replaced by the test runner.
local loadLibrary = BUNDLE_FACTORY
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
window:Hide()
assert(window.Gui:FindFirstChild("Reopen").Visible,"reopen")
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
print("Runtime lifecycle/state checks passed")
