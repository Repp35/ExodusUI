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
Path2DControlPoint = {new=function(...) return {...} end}
Vector2 = {new=function(x,y) return {_type="Vector2",X=x,Y=y} end}
ColorSequence = {new=function(...) return {...} end}
TweenInfo = {new=function(...) return {...} end}
Font = {new=function(family,weight) return {_type="Font",Family=family,Weight=weight} end,fromEnum=function() return {Family="Gotham"} end}
local methods = {}
local all = {}
local signals = {Destroying=true,DescendantAdded=true,Activated=true,InputBegan=true,
  InputChanged=true,InputEnded=true,AncestryChanged=true,ChildAdded=true,ChildRemoved=true,SelectionGained=true,SelectionLost=true,Focused=true,FocusLost=true,MouseButton1Click=true,MouseEnter=true,MouseLeave=true}
Instance = {}
function Instance.new(class)
  if class == "UIBlur" then error("Unsupported") end
  local object = {_type="Instance",_props={ClassName=class,Name=class,Visible=true,Position=UDim2.new(),
    Font=Enum.Font.Gotham,ZIndex=1,Interactable=true,Enabled=true,Scale=1,BackgroundTransparency=0,TextTransparency=0,GroupTransparency=0,ImageRectOffset={X=0,Y=0},AbsoluteContentSize={X=0,Y=0},AbsoluteSize={X=580,Y=460},AbsolutePosition={X=0,Y=0}},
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
        self.AncestryChanged:Fire(self, value)
        for _, descendant in ipairs(self:GetDescendants()) do descendant.AncestryChanged:Fire(self, value) end
        if value then
          table.insert(value._children,self)
          value.ChildAdded:Fire(self)
          local ancestor=value
          while ancestor do
            ancestor.DescendantAdded:Fire(self)
            for _, descendant in ipairs(self:GetDescendants()) do ancestor.DescendantAdded:Fire(descendant) end
            ancestor=ancestor.Parent
          end
        end
      else
        local old = self._props[key]
        self._props[key] = value
        local event = self._signals[key]
        if event and old ~= value then event:Fire() end
      end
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
function methods:SetControlPoints(points) self._points = table.clone(points) end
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
function methods:SetAttribute(k,v)
  local old = self._attributes[k]
  self._attributes[k] = v
  if old ~= v then self:GetAttributeChangedSignal(k):Fire() end
end
function methods:GetAttributeChangedSignal(name) return self:GetPropertyChangedSignal("attribute:" .. name) end
function methods:FindFirstAncestorOfClass(class)
  local node = self.Parent
  while node do
    if node.ClassName == class then return node end
    node = node.Parent
  end
end
function methods:WaitForChild(name) return self:FindFirstChild(name) end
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
local delayed, deferred = {}, {}
task = {
  delay = function(_, callback)
    local thread = coroutine.create(callback)
    delayed[#delayed + 1] = thread
    return thread
  end,
  defer = function(callback)
    local thread = coroutine.create(callback)
    deferred[#deferred + 1] = thread
    return thread
  end,
  cancel = function(thread) coroutine.close(thread) end,
}
local function runTasks(queue)
  local pending = table.clone(queue)
  table.clear(queue)
  for _, thread in ipairs(pending) do
    if coroutine.status(thread) == "suspended" then
      local ok, err = coroutine.resume(thread)
      assert(ok, err)
    end
  end
end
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
Vector2.zero = Vector2.new(0, 0)
local root = Instance.new("PlayerGui")
root.Name = "PlayerGui"
local player = Instance.new("Player")
root.Parent = player
local replicated = Instance.new("Folder")
replicated.ExodusUi = { init = "init" }
local input={InputBegan=signal(),InputEnded=signal(),InputChanged=signal(),WindowFocusReleased=signal(),GetFocusedTextBox=function() return nil end,GetMouseLocation=function() return Vector2.new(10,10) end,MouseBehavior=Enum.MouseBehavior.Default}
local deferTweens = false
local pendingTweens = {}
local preloadCalls = {}
local heartbeat = signal()
local images = {}
local allowPixels = false
local imageBufferSize
Content = { fromObject = function(image) return image end }
local services = {
  UserInputService = input,
  GuiService = Instance.new("GuiService"),
  Players = { LocalPlayer = player },
  ReplicatedStorage = replicated,
  RunService = { Heartbeat = heartbeat },
  ContentProvider = { PreloadAsync = function(_, urls, callback)
    for _, uri in ipairs(urls) do
      preloadCalls[uri] = (preloadCalls[uri] or 0) + 1
      callback(uri, uri == "rbxassetid://404" and Enum.AssetFetchStatus.Failure or Enum.AssetFetchStatus.Success)
    end
  end },
  EncodingService = {
    Base64Decode = function(_, data) return data end,
    DecompressBuffer = function(_, data)
      assert(buffer.len(data) > 0)
      return buffer.create(imageBufferSize)
    end,
  },
  AssetService = { CreateEditableImage = function(_, options)
    if not allowPixels then return nil end
    imageBufferSize = options.Size.X * options.Size.Y * 4
    local image = {}
    function image:Destroy() self.Destroyed = true end
    function image:WritePixelsBuffer(_, size, pixels)
      assert(buffer.len(pixels) == size.X * size.Y * 4 and options.Size == size)
      self.PixelCount = size.X * size.Y
    end
    images[#images + 1] = image
    return image
  end },
  TweenService={Create=function(_,object,_,properties)
    local tween={Completed=signal()}
    function tween:Cancel() pendingTweens[self] = nil end
    function tween:Destroy() end
    function tween:Finish()
      pendingTweens[self] = nil
      for key,value in pairs(properties) do object[key]=value end
      self.Completed:Fire(Enum.PlaybackState.Completed)
    end
    function tween:Play()
      if deferTweens then pendingTweens[self] = true else self:Finish() end
    end
    return tween
  end}}
-- BUNDLE_SOURCE
game = {
  GetService = function(_, name) return services[name] end,
  -- Executor: a biblioteca chega por HttpGet + loadstring, nunca por require.
  HttpGet = function(_, url)
    assert(url:find("dist/main.luau", 1, true), "examples load the bundle over http")
    return BUNDLE_SOURCE
  end,
}
services.GuiService.GetGuiInset = function() return Vector2.zero end
services.HttpService = {
  JSONEncode=function(_,data) services.snapshot=data return "json" end,
  JSONDecode=function() return services.snapshot end,
}

-- EXAMPLES
local loadLibrary = BUNDLE_FACTORY
local library = loadLibrary()
local function find(parent, name, text)
  if not parent then return nil end
  for _, object in ipairs(parent:GetDescendants()) do
    if object.Name == name and (not text or object.Text == text) then return object end
  end
end

local function click(object)
  assert(object, "Expected an activatable object")
  object.Activated:Fire()
end

local function finishTweens()
  local cycles = 0
  while next(pendingTweens) do
    cycles += 1
    assert(cycles < 50, "tweens settle")
    for tween in pairs(table.clone(pendingTweens)) do
      if pendingTweens[tween] then tween:Finish() end
    end
  end
end

local ui=library.new()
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
assert(find(root, "Launcher").Visible,"reopen")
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
local colored=find(colorTab.NavButton, "ImageLabel")
assert(colored.ImageColor3.R==1 and colored.ImageColor3.G==1 and colored.ImageColor3.B==1,"colored assets stay white multiplier")
local second=window:AddTab({Title="Other"})
ui:CreateTheme("Custom",{Accent=Color3.new(1,0,0)})
ui:SetTheme("Custom")
window:SetFont("SourceSans")
local inputBox=ui.Options.Input.Instance:FindFirstChild("Input")
assert(inputBox.FontFace and inputBox.FontFace._type=="Font","font reaches input fields")
local tinted=find(tintTab.NavButton, "ImageLabel")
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

local function runExample(source)
  local example = assert(loadstring(source))
  local runtime
  local function exampleLoadstring(chunk, name)
    local compiled = assert(loadstring(chunk, name))
    return function(...)
      local lib = compiled(...)
      local realNew = lib.new
      lib.new = function(self, ...)
        runtime = realNew(self, ...)
        return runtime
      end
      return lib
    end
  end
  setfenv(example, setmetatable({ loadstring = exampleLoadstring }, { __index = getfenv() }))
  example()
  return runtime
end

for _, name in ipairs({ "basic", "showcase" }) do
  local demo = runExample(examples[name])
  assert(demo and #demo._windows == 1 and not demo._windows[1].Instance.Visible, name)
  demo:Destroy(true)
end

local demo = runExample(examples["test-all"])
local win = demo._windows[1]
local opts = demo.Options
local function control(id, name)
  local handle = assert(opts[id], id)
  return find(handle.Instance, name)
end
local function edit(object, value)
  assert(object, "editor exists")
  object.Text = value
  object.FocusLost:Fire()
end
assert(not win.Instance.Visible and find(root, "Launcher").Visible, "closed initial panel and visible launcher")
assert(#win._tabs == 4 and opts.Volume.Value == 32 and win:GetPage("Info"), "TestAll runs all pages")
click(find(root, "Reopen"))
assert(win.Instance.Visible)
assert(find(win.Instance, "Close") and find(win.Instance, "Restart"), "topbar has lifecycle actions")
assert(not find(win.Instance, "FooterButton_reload") and not find(win.Instance, "FooterButton_close"))
assert(control("AutoSync", "Title").TextWrapped and control("AutoSync", "Description").Visible)
click(control("AutoSync", "Background"))
assert(opts.AutoSync.Value and control("AutoSync", "Thumb").Position.X.Scale == 1)
click(control("AutoSync", "Click"))
assert(not opts.AutoSync.Value)
click(control("AutoSync", "Expand"))
assert(opts.AutoSync:IsExpanded() and not opts.AutoSync.Value, "chevron has an independent hitbox")
click(control("Nested", "Click"))
assert(opts.Nested.Value)
click(control("Enabled", "Click"))
click(control("Amount", "Increase"))
assert(not opts.Enabled.Value and opts.Amount.Value == 6)
click(control("Amount", "Decrease"))
assert(opts.Amount.Value == 4)
edit(control("DisplayName", "Input"), "Alex")
edit(control("Delay", "Number"), "2.5")
assert(opts.DisplayName.Value == "Alex" and opts.Delay.Value == 2.5)
local drag = { UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 290, Y = 12 } }
control("Volume", "SliderHit").InputBegan:Fire(drag)
assert(opts.Volume.Value == 50)
input.InputEnded:Fire(drag)
opts.Volume:SetValue(0)
assert(control("Volume", "Fill").Size.X.Scale == 0)
opts.Volume:SetValue(100)
assert(control("Volume", "Fill").Size.X.Scale == 1)

opts.Search:SetValue("Avaliação")
assert(not opts.Amount.Instance.Visible)
opts.Amount:SetVisible(false)
opts.Search:SetValue("")
assert(not opts.Amount.Instance.Visible, "filter never overwrites requested visibility")
opts.Amount:SetVisible(true)
assert(opts.Amount.Instance.Visible)
opts.Search:SetValue("Dinâmico")
opts.Amount:SetTitle("Dinâmico")
assert(opts.Amount.Instance.Visible, "filter updates after a title mutation")
opts.Search:SetValue("")

click(control("Destination", "Dropdown"))
local popup = find(root, "Choices")
assert(popup and popup.Visible and popup.Parent.DisplayOrder > win.Gui.DisplayOrder)
click(find(popup, "Option", "Detalhes"))
assert(opts.Destination.Value == "Detalhes" and popup._dead)
click(control("Destination", "Dropdown"))
popup = find(root, "Choices")
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Escape })
assert(popup._dead, "Escape closes the dropdown")
click(control("Destination", "Dropdown"))
popup = find(root, "Choices")
input.InputBegan:Fire({ UserInputType = Enum.UserInputType.MouseButton1, Position = { X = -100, Y = -100 } })
assert(popup._dead, "outside click closes the dropdown")
click(control("Modes", "Dropdown"))
popup = find(root, "Choices")
click(find(popup, "Option", "Atalhos"))
assert(table.find(opts.Modes.Value, "Atalhos"), "multi-selection")
local updates = 0
local stop = opts.Modes:Subscribe(function() updates += 1 end)
opts.Modes:SetValue({ "Atalhos", "Som", "Som" })
assert(updates == 0, "canonical equal multi-selection emits nothing")
assert(opts.Team:SetValues({ "Fosco", "Brilhante" }) and opts.Team.Value == "Fosco")
opts.Team:SetValues({ "Azul", "Vermelho", "Neutro" })
opts.Modes:SetValues({ "Imagem", "Atalhos" })
assert(updates == 1 and #opts.Modes.Value == 1 and opts.Modes.Value[1] == "Atalhos")
assert(find(popup, "Option", "Imagem") and not find(popup, "Option", "Som"), "updates open menu in place")
stop()
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.Escape })

click(find(opts.Team.Instance, "Segment", "Azul"))
assert(opts.Team.Value == "Azul")
click(find(opts.TriggerMode3.Instance, "Segment", "Auto"))
assert(opts.TriggerMode3.Value == "Auto")
click(find(opts.RateMode.Instance, "Segment", "MS"))
edit(control("RateMode", "ValueInput"), "125")
assert(opts.RateInterval.Value == 125 and opts.RatePerSecond.Value == 12)
click(find(opts.RateMode.Instance, "Segment", "Auto"))
assert(not control("RateMode", "ValueInput").TextEditable)
click(control("Rating", "Star"))
assert(opts.Rating.Value == 1)

local firstTint = opts.Tint.Value
local colorEvents = 0
opts.Tint:Subscribe(function() colorEvents += 1 end)
local function currentDialog()
  local gui = root:FindFirstChild("ExodusUiOverlay")
  local dialogs = gui:GetChildren()
  for i = #dialogs, 1, -1 do
    local box = dialogs[i]:FindFirstChild("Dialog")
    if box then return box end
  end
end
local function alphaAt(box, amount)
  local track = find(box, "Alpha")
  local hit = find(track, "SliderHit")
  local pointer = { UserInputType = Enum.UserInputType.Touch, Position = { X = hit.AbsoluteSize.X * amount, Y = 0 } }
  hit.InputBegan:Fire(pointer)
  input.InputEnded:Fire(pointer)
  assert(find(box, "Opacity").Text == "Opacidade " .. math.round(amount * 100) .. "%")
  assert(math.abs(find(box, "Sample").BackgroundTransparency - (1 - amount)) < .001)
end
for _, buttonName in ipairs({ "Cancelar", "Aplicar" }) do
  click(control("Tint", "OpenColor"))
  local box = currentDialog()
  local opacityColor = find(box, "OpacityColor")
  local gradient = opacityColor:FindFirstChildOfClass("UIGradient")
  assert(gradient.Transparency[1] == 1 and gradient.Transparency[2] == 0, "true alpha gradient")
  assert(find(box, "Actions").Size.Y.Offset > find(box, "Button", "Cancelar").Size.Y.Offset)
  edit(find(box, "Hex"), "#F02040")
  assert(opacityColor.BackgroundColor3:ToHex() == "F02040")
  alphaAt(box, 0)
  alphaAt(box, 1)
  alphaAt(box, .5)
  assert(opts.Tint.Value == firstTint, "preview does not commit")
  click(find(box, "Button", buttonName))
  assert(box._dead, "color dialog closes")
  if buttonName == "Cancelar" then assert(opts.Tint.Value == firstTint and colorEvents == 0) end
end
assert(opts.Tint.Value:ToHex() == "F02040" and opts.Tint:GetTransparency() == .5 and colorEvents == 1)
opts.Tint:SetTransparency(.25)
assert(colorEvents == 2, "an opacity-only change emits once")

local locked = opts.LockedFeature
assert(locked:IsLocked() and opts.UnlockedChild:IsLocked() and not opts.SharedChild:IsLocked())
local badge = find(opts.UnlockedChild.Instance, "Locked")
assert(badge.Visible and not badge:FindFirstChildOfClass("UIStroke"), "locked child does not acquire an outline")
click(control("LockedFeature", "Expand"))
click(control("UnlockedChild", "Click"))
assert(not opts.UnlockedChild.Value and locked:IsExpanded())
opts.UnlockedChild:SetLocked(true)
locked:SetLocked(false)
assert(opts.UnlockedChild:IsLocked(), "own lock survives releasing the parent")
opts.UnlockedChild:SetLocked(false)
click(control("UnlockedChild", "Click"))
assert(opts.UnlockedChild.Value and opts.SharedChild.Instance.Parent.Visible)

click(find(win.Instance, "Button", "Editar no modal"))
local editor = currentDialog()
assert(find(editor, "DialogBody"):IsA("ScrollingFrame") and opts.ModalSize.Value == 48)
edit(find(opts.ModalTitle.Instance, "Input"), "Título atualizado")
assert(find(editor, "Title").Text == "Título atualizado")
click(control("ModalColor", "OpenColor"))
local picker = currentDialog()
assert(picker and picker ~= editor and not editor.Parent.Interactable)
click(find(picker, "Button", "Cancelar"))
assert(picker._dead and editor.Parent.Interactable, "nested color picker restores its parent")
click(find(editor, "Button", "Fechar"))
assert(editor._dead and opts.ModalSize == nil)

opts.Amount:SetValue(4)
assert(demo:SaveConfig("teste"))
opts.Amount:SetValue(8)
opts.Tint:SetTransparency(0)
assert(demo:LoadConfig("teste") > 0 and opts.Amount.Value == 4 and opts.Tint:GetTransparency() == .25)
win:GetPage("Info"):Select()
click(find(win.Instance, "Button", "Adicionar informação"))
assert(find(win:GetPage("Info").Instance, "Content", "Informação adicionada"))
click(find(win.Instance, "Button", "Adicionar informação"))
assert(find(win:GetPage("Info").Instance, "Content", "Atualização 1"))
click(find(win.Instance, "Button", "Remover informação"))
assert(not find(win:GetPage("Info").Instance, "Content", "Atualização 1"))

click(find(win.Instance, "Close"))
click(find(currentDialog(), "Button", "Cancelar"))
assert(win.Instance.Visible and demo.Options.Amount.Value == 4, "cancel close retains the view and state")
click(find(win.Instance, "Restart"))
click(find(currentDialog(), "Button", "Cancelar"))
assert(win.Instance.Visible and demo.Options.Amount.Value == 4, "cancel restart retains the view and state")
deferTweens = true
click(find(win.Instance, "Minimize"))
assert(win.Instance.Visible)
win:Show()
finishTweens()
assert(win.Instance.Visible, "reopening cancels stale hide")

local nextDemo
local restart = demo.Restart
function demo:Restart(build)
  local recipe = win._recipe
  return restart(self, function(replacement)
    assert(win._destroyed and not next(demo.Options), "old instance owns no controls before replacement")
    assert(#root:GetChildren() == 0, "old roots disappear before replacement mounts")
    nextDemo = replacement
    if build then build(replacement) else replacement:CreateWindow(recipe) end
  end)
end
click(find(win.Instance, "Restart"))
click(find(currentDialog(), "Button", "Reiniciar"))
assert(not nextDemo and win.Instance.Visible, "restart waits for the exit")
finishTweens()
assert(nextDemo and #nextDemo._windows == 1 and not nextDemo._windows[1].Instance.Visible)
assert(nextDemo.Options.Volume.Value == 32 and demo._destroyed and win._destroyed)
nextDemo:Destroy(true)
deferTweens = false

local geometry = library.new()
local geomWindow = geometry:CreateWindow({ Title = "Layout", DefaultPages = false })
local page = geomWindow:AddTab({ Title = "Cenários" })
local layout = page:AddSection("Última seção")
local branch = layout:AddToggle("branch", { Title = "Pai" })
local children = branch:AddChildren()
local first = children:AddToggle("first", { Title = "Primeiro" })
local expander = children.Instance.Parent
local childLayout = children.Instance:FindFirstChildOfClass("UIListLayout")
childLayout.AbsoluteContentSize = Vector2.new(270, 44)
branch:SetExpanded(true)
assert(expander.Visible and expander.Size.Y.Offset == 60)
local last = children:AddToggle("last", { Title = "Último" })
childLayout.AbsoluteContentSize = Vector2.new(270, 94)
assert(expander.Size.Y.Offset == 110, "new item grows expanded viewport including padding")
local pageBody = page.Instance:FindFirstChild("ScrollContent")
local pageLayout = pageBody:FindFirstChildOfClass("UIListLayout")
pageLayout.AbsoluteContentSize = Vector2.new(340, 1220)
assert(page.Instance.CanvasSize.Y.Offset == 1248, "scroll canvas includes the end inset")
last:SetVisible(false)
childLayout.AbsoluteContentSize = Vector2.new(270, 44)
assert(expander.Size.Y.Offset == 60)
last:Destroy()
assert(children._handles[last] == nil and children._handles[first], "destroyed child leaves branch ownership")
local group = page:AddGroup({ Title = "Avançado", Collapsible = true, Collapsed = true })
local childClick = find(branch.Instance, "Expand")
local groupClick = find(group.Instance, "Expand")
assert(groupClick.Size.X.Offset == childClick.Size.X.Offset and groupClick.Size.Y.Offset == childClick.Size.Y.Offset)
assert(group:IsCollapsed())
click(groupClick)
assert(not group:IsCollapsed())
deferTweens = true
branch:SetExpanded(false)
branch:SetExpanded(true)
childLayout.AbsoluteContentSize = Vector2.new(270, 124)
finishTweens()
assert(expander.Visible and expander.Size.Y.Offset == 140, "interruption retains the latest content geometry")
deferTweens = false

geomWindow:Show()
local rapid = layout:AddToggle("rapid", { Title = "Mudança rápida" })
deferTweens = true
rapid:SetVisible(false)
rapid:SetVisible(true)
finishTweens()
assert(rapid.Instance.Visible and rapid.Instance.Interactable, "visibility reversal cancels the earlier exit")
rapid:Remove()
assert(geometry.Options.rapid, "animated removal owns state until exit completes")
finishTweens()
assert(not geometry.Options.rapid, "animated removal releases the ID")
deferTweens = false

local item = layout:AddRate("long", { Title = "Avaliação com descrição", Description = "Escolha", Max = 12 })
item.Instance.AbsoluteSize = Vector2.new(410, 100)
local stars = item.Instance:FindFirstChild("Stars")
local buttons = stars:GetChildren()
assert(buttons[12].Position.Y.Offset == 0, "long rating fills available width before wrapping")
item.Instance.AbsoluteSize = Vector2.new(210, 148)
assert(buttons[12].Position.Y.Offset > 0, "rating wraps on narrow surfaces")
assert(item.Instance.Size.Y.Offset > stars.Position.Y.Offset + stars.Size.Y.Offset, "rating reserves bottom margin")

local pair = layout:AddPair()
local left = pair.Left:AddToggle("pairLeft", {})
local right = pair.Right:AddButton({ Title = "Direita", Callback = function() end })
assert(left and right and pair.Instance:FindFirstChildOfClass("UIStroke"))
assert(not left.Instance:FindFirstChildOfClass("UIStroke") and not right.Instance:FindFirstChildOfClass("UIStroke"))
pair.Instance.AbsoluteSize = Vector2.new(330, 100)
assert(left.Instance.Parent.Size.X.Scale == 1)
pair.Instance.AbsoluteSize = Vector2.new(540, 70)
assert(left.Instance.Parent.Size.X.Scale == .5)

local compact = geomWindow:AddMini("compact", { Bind = "branch", Visible = true })
assert(compact.Instance.Size.X.Offset == compact.Instance.Size.Y.Offset, "linked compact defaults to rounded square")
assert(compact.Instance.Parent.DisplayOrder < geomWindow.Gui.DisplayOrder)
local large = geomWindow:AddMini("large", { Action = true, Visible = true })
local width, alpha = large.Instance.Size.X.Offset, large.Instance.GroupTransparency
local held = { UserInputType = Enum.UserInputType.Touch, Position = { X = 30, Y = 30 } }
large.Button.InputBegan:Fire(held)
assert(large.Button:FindFirstChild("PressScale").Scale < 1)
assert(large.Instance.Size.X.Offset == width and large.Instance.GroupTransparency == alpha)
input.InputEnded:Fire(held)
assert(large.Button:FindFirstChild("PressScale").Scale == 1)
local boundEvents = 0
branch:OnChanged(function() boundEvents += 1 end)
click(compact.Button)
assert(compact:GetState() and branch.Value and boundEvents == 1)
branch:SetValue(false)
assert(not compact:GetState() and boundEvents == 2)
local visibility = layout:AddToggle("showMini", { Default = true })
local linked = geomWindow:AddMini("visibility", { VisibleWhen = visibility })
assert(linked.Instance.Visible, "initial visibility binding is applied")
visibility:SetValue(false)
assert(not linked.Instance.Visible)
branch:Destroy()
assert(not compact:IsEnabled(), "destroyed source disables bound representation")

geomWindow:Show()
geomWindow.Gui.AbsoluteSize = Vector2.new(900, 700)
geomWindow:SetSize(UDim2.fromOffset(520, 430))
local edge
for _, object in ipairs(geomWindow.Instance:GetChildren()) do
  if object.Name == "ResizeEdge" and object.Position.X.Scale == 1 and object.Position.Y.Scale == 1 then edge = object end
end
local pointer = { UserInputType = Enum.UserInputType.Touch, Position = { X = 100, Y = 100 } }
edge.InputBegan:Fire(pointer)
runTasks(delayed)
local wrongPointer = { UserInputType = Enum.UserInputType.Touch, Position = { X = 280, Y = 240 } }
input.InputChanged:Fire(wrongPointer)
assert(geomWindow.Instance.Size.X.Offset == 520, "unrelated touch cannot resize")
pointer.Position = { X = 160, Y = 130 }
input.InputChanged:Fire(pointer)
assert(geomWindow.Instance.Size.X.Offset == 580 and geomWindow.Instance.Size.Y.Offset == 460)
input.InputEnded:Fire(pointer)
local resized = geomWindow.Instance.Size.X.Offset
edge.InputBegan:Fire(pointer)
pointer.Position = { X = 143, Y = 112 }
input.InputChanged:Fire(pointer)
runTasks(delayed)
assert(geomWindow.Instance.Size.X.Offset == resized, "movement before hold remains drag")
input.WindowFocusReleased:Fire()
geomWindow.Gui.AbsoluteSize = Vector2.new(370, 750)
assert(geomWindow.Instance.Size.X.Offset <= 370 - 24)
assert(find(geomWindow.Instance, "Nav").ScrollingDirection == Enum.ScrollingDirection.X)
geometry:Destroy(true)

local media = library.new()
assert(media:RegisterAsset("exodus.information", "rbxassetid://999") == nil)
assert(media:RegisterAsset("exodus.info", "rbxassetid://999") == nil)
assert(media:GetAsset("exodus.info").Image == media:GetAsset("exodus.information").Image)
assert(media:GetAsset("exodus.logo").Image == "emblem", "logo padrao e o fantasma em vetor")
assert(media:GetAsset("exodus.activity").Image == "activity")
assert(media:RegisterAsset("test.unused", "rbxassetid://999"))
local mediaWindow = media:CreateWindow({ Title = "Recursos", DefaultPages = false })
runTasks(deferred)
assert(#images == 0 and not preloadCalls["rbxassetid://999"], "catalog entries load only when used")
local artwork = mediaWindow:AddTab({ Title = "Assets" }):AddSection("Catálogo")
local logo = artwork:AddImage({ Image = "exodus.logo" })
local vector = artwork:AddImage({ Image = "exodus.activity" })
assert(find(logo.Instance, "ImageLabel") == nil, "logo em vetor nao usa ImageLabel")
assert(find(vector.Instance, "ImageLabel") == nil, "icone em vetor nao usa ImageLabel")
assert(heartbeat:Count() == 0, "vetores nao mantem listener de frame")
-- Atlas animado via http (rbxassetid), nunca via pixels embutidos.
media:RegisterAsset("test.animated", "rbxassetid://777", {
  Animation = { Columns = 8, FrameCount = 64, FrameSize = Vector2.new(44, 44), FPS = 30 },
})
local animation = artwork:AddImage({ Image = "test.animated" })
local still = artwork:AddImage({ Image = "test.animated", Animate = false })
local animatedLabel = find(animation.Instance, "ImageLabel")
assert(animatedLabel and animatedLabel.Image == "rbxassetid://777")
assert(animatedLabel.ImageRectSize.X == 44 and animatedLabel.ImageRectSize.Y == 44)
mediaWindow:Show()
assert(heartbeat:Count() == 1, "visible animated assets share a clock")
heartbeat:Fire(.1)
assert(find(animation.Instance, "ImageLabel").ImageRectOffset.X == 132)
assert(find(still.Instance, "ImageLabel").ImageRectOffset.X == 0)
media:RegisterAsset("test.fallback", "rbxassetid://404", { Fallback = "rbxassetid://3" })
local remoteA = artwork:AddImage({ Image = "test.fallback" })
local remoteB = artwork:AddImage({ Image = "test.fallback" })
runTasks(deferred)
runTasks(deferred)
assert(preloadCalls["rbxassetid://404"] == 1 and preloadCalls["rbxassetid://3"] == 1)
assert(find(remoteA.Instance, "ImageLabel").Image == "rbxassetid://3")
assert(find(remoteB.Instance, "ImageLabel").Image == "rbxassetid://3")
media:SetAsset("test.fallback", "rbxassetid://4")
assert(find(remoteA.Instance, "ImageLabel").Image == "rbxassetid://4")
media:Destroy(true)
assert(heartbeat:Count() == 0)

local ability = library.Native.createAbilityButton(root, { Animations = false })
click(ability.Instance)
assert(ability:IsOn())
ability:Destroy()
local before = Enum.MouseBehavior.LockCurrentPosition
input.MouseBehavior = before
local cursor = library.Native.createMouseLock({ Enabled = true })
assert(cursor:IsEnabled() and input.MouseBehavior == Enum.MouseBehavior.LockCenter)
cursor:Destroy()
assert(input.MouseBehavior == before, "native mouse lock restores the previous behavior")

local closing = library.new()
local ending = closing:CreateWindow({ Title = "Encerramento" })
ending:Show()
closing:Notify({ Title = "Notificação", Duration = 0 })
ending:Dialog({ Title = "Modal" })
deferTweens = true
closing:Destroy()
assert(not closing._destroyed and ending.Instance.Visible)
closing:Destroy(true)
assert(closing._destroyed and ending._destroyed, "immediate destruction completes an exit already underway")
finishTweens()
deferTweens = false

assert(#root:GetChildren() == 0, "no retained GUI roots")
assert(input.InputBegan:Count() == 0 and input.InputChanged:Count() == 0 and input.InputEnded:Count() == 0)
assert(input.WindowFocusReleased:Count() == 0)
print("Control, layout, motion, lifecycle, assets and example contracts passed")
