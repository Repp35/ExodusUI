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
  return { _type = "Color3", R=r, G=g, B=b, ToHSV = function(self)
    local maximum, minimum = math.max(self.R,self.G,self.B), math.min(self.R,self.G,self.B)
    local delta = maximum - minimum
    local hue = 0
    if delta > 0 then
      if maximum == self.R then hue = (self.G - self.B) / delta
      elseif maximum == self.G then hue = (self.B - self.R) / delta + 2
      else hue = (self.R - self.G) / delta + 4 end
    end
    return (hue / 6) % 1, maximum == 0 and 0 or delta / maximum, maximum
  end }
end
function Color3.fromRGB(r,g,b) return Color3.new(r/255,g/255,b/255) end
function Color3.fromHSV(h,s,v)
  local function channel(n)
    local k = (n + h * 6) % 6
    return v * (1 - s * math.max(0, math.min(k, 4 - k, 1)))
  end
  return Color3.new(channel(5),channel(3),channel(1))
end
UDim = { new = function(s,o) return {Scale=s,Offset=o} end }
UDim2 = { new = function(xs,xo,ys,yo)
  return {_type="UDim2",X=UDim.new(xs or 0,xo or 0),Y=UDim.new(ys or 0,yo or 0)}
end }
function UDim2.fromOffset(x,y) return UDim2.new(0,x,0,y) end
function UDim2.fromScale(x,y) return UDim2.new(x,0,y,0) end
-- Aritmética de Vector2 (o arrastar da title bar faz input.Position -
-- dragStart; sem ela o mock erra ao testar o drag).
local vector2mt = {}
vector2mt.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
vector2mt.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
Vector2 = {new=function(x,y) return setmetatable({X=x,Y=y}, vector2mt) end}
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
    TextTransparency=0,ImageTransparency=0,TextStrokeTransparency=1,Transparency=0,ScrollBarImageTransparency=0,
    Font=Enum.Font.Gotham,ZIndex=1,ScrollingEnabled=true,AbsoluteSize={X=580,Y=460},AbsolutePosition={X=0,Y=0}},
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
      else
        local old = self._props[key]
        self._props[key]=value
        if old ~= value and (key=="BackgroundColor3" or (self.ClassName=="NumberValue" and key=="Value")) and self._signals[key] then
          self._signals[key]:Fire()
        end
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
  self._attributes[k]=v
  if old ~= v and self._signals["attribute:"..k] then self._signals["attribute:"..k]:Fire() end
end
function methods:GetAttributeChangedSignal(k)
  return self:GetPropertyChangedSignal("attribute:"..k)
end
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
-- No mock, o task.delay roda o callback na hora (sincrono) para atrasos
-- curtos (<= 1s, ex.: entrada/saida da janela, 0.7s): nao ha relogio
-- para avancar o tempo. Atrasos longos (ex.: auto-close do toast, 5s)
-- sao enfileirados e nao disparam sozinhos, para o toast continuar
-- visivel no teste. No Roblox real, task.delay espera os segundos de
-- verdade. O atraso existe no codigo (Lifetime:delay com a duracao
-- certa); o mock so nao consegue esperar de verdade.
local delayedQueue = {}
task = {delay=function(seconds,callback)
    if type(seconds) == "number" and seconds <= 1 then
      local thread = coroutine.create(callback)
      coroutine.resume(thread)
      return thread
    end
    local thread = coroutine.create(callback)
    delayedQueue[#delayedQueue + 1] = thread
    return thread
  end,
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
local function beginPointer(area,event)
  input.InputBegan:Fire(event,false)
  area.InputBegan:Fire(event)
end

local deferTweens = false
local pendingTweens = {}
local services={CoreGui=root,UserInputService=input,GuiService={},Players={LocalPlayer=nil},
  TweenService={Create=function(_,object,info,properties)
    local tween={Completed=signal(), _object=object, _info=info, _properties=properties}
    function tween:Cancel() pendingTweens[self] = nil end
    function tween:Destroy() end
    function tween:Finish()
      pendingTweens[self] = nil
      for key,value in pairs(properties) do object[key]=value end
      self.Completed:Fire()
    end
    function tween:Play()
      -- No Roblox, um tween novo no mesmo objeto+propriedade cancela o
      -- antigo (o ultimo criado vence). Sem isso, o mock aplica os
      -- tweens adiados em ordem de hash e um tween de entrada velho
      -- pode sobrescrever o fade de saida (o launcher terminava em
      -- 0.5 em vez de 1). O Completed do tween cancelado nao dispara.
      for other in pairs(table.clone(pendingTweens)) do
        if other ~= self and other._object == object then
          local overlap = false
          for key in pairs(properties) do
            if other._properties[key] ~= nil then overlap = true break end
          end
          if overlap then other:Cancel() end
        end
      end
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
assert(mini.ConfigToggle and mini.ConfigChildren and mini:GetState() == false, "default mini has visibility and settings")
mini:SetText("Renomeada")
assert(mini.Button.Text=="Renomeada\nOFF","mini SetText renames it")
mini:SetEnabled(false)
assert(not mini:IsEnabled() and mini.Button.TextTransparency>0,"mini SetEnabled dims it")
mini:SetEnabled(true)
assert(mini:IsEnabled() and mini.Button.TextTransparency==0,"mini SetEnabled restores it")
mini:Show()
assert(mini.ConfigToggle.Value and mini:IsVisible())
mini.Button.Activated:Fire()
assert(mini:GetState() == true)
mini.Button.Activated:Fire()
assert(mini:GetState() == false)
local dragPointer={UserInputType=Enum.UserInputType.Touch,Position={X=100,Y=100}}
beginPointer(mini.Button,dragPointer)
dragPointer.Position={X=120,Y=120}
input.InputChanged:Fire(dragPointer)
assert(mini:IsDragging(),"mini IsDragging during drag")
input.InputEnded:Fire(dragPointer)
assert(not mini:IsDragging(),"mini IsDragging ends on release")
mini:Hide()
assert(not mini.ConfigToggle.Value)
do
  local action = window:AddMini("miniAction", {Action=true})
  assert(action.ConfigToggle and action.ConfigChildren, "action minis also have configuration children")
  local raw = window:AddMini("rawMini", {Config=false})
  assert(not raw.ConfigToggle)
  local simple = window:AddMini("simpleMini", {ConfigSettings=false})
  assert(simple.ConfigToggle and not simple.ConfigChildren)
  local linked = window:AddMini("linkedMini", {VisibleWhen="lateMiniVisibility"})
  local source = section:AddToggle("lateMiniVisibility", {Default=true})
  assert(linked:IsVisible() and linked.ConfigToggle.Value)
  linked.ConfigToggle:SetValue(false)
  assert(not linked:IsVisible() and not source.Value)
  source:SetValue(true)
  assert(linked:IsVisible() and linked.ConfigToggle.Value)
  linked:Hide()
  assert(not source.Value and not linked.ConfigToggle.Value)
  action:Destroy() raw:Destroy() simple:Destroy() linked:Destroy()
end
mini:Destroy()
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
game.HttpGet = function(_, url) assert(url:match("%.png$")) return "\137PNG\r\n\26\nmock" end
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
assert(not win.Instance.Visible and win:IsMinimized() and win.Gui:FindFirstChild("Launcher").Visible, "test-all starts at the launcher")
assert(win.Minis.MiniComum.Instance.Visible and win.Minis.MiniQuadrada.Instance.Visible,
  "visible minis appear without opening the menu")
win.Gui:FindFirstChild("Launcher"):FindFirstChild("Reopen").Activated:Fire()
assert(win.Instance.Visible and not win:IsMinimized(), "launcher opens the mounted panel")
for _,node in ipairs(win.Gui:GetDescendants()) do
  assert(not node:IsA("CanvasGroup"), "test-all renders without offscreen layers")
end
local function find(parent,name,text)
  for _,obj in ipairs(parent:GetDescendants()) do
    if obj.Name == name and (not text or obj.Text == text) then return obj end
  end
  error("Missing "..name.." "..tostring(text))
end
-- Como find, mas devolve nil em vez de erro (para afirmar ausencia).
local function findOpt(parent,name,text)
  for _,obj in ipairs(parent:GetDescendants()) do
    if obj.Name == name and (not text or obj.Text == text) then return obj end
  end
  return nil
end
local function click(obj) obj.Activated:Fire() end
-- Botao do dialog pelo icone (os 4 botoes do "Preferencias de teste"
-- sao so icone, sem texto).
local function findIconButton(parent, asset)
  for _, obj in ipairs(parent:GetDescendants()) do
    if obj.Name == "Button" and obj:IsA("TextButton") then
      for _, desc in ipairs(obj:GetDescendants()) do
        if desc:GetAttribute("ExodusAsset") == asset then return obj end
      end
    end
  end
  error("Missing icon button " .. asset)
end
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
-- 6.12: a aba Info e o atalho da topbar usam o mesmo asset de Info.
local function buttonIconAsset(button)
  for _, desc in ipairs(button:GetDescendants()) do
    local asset = desc:GetAttribute("ExodusAsset")
    if asset then return asset end
  end
  return nil
end
local infoTab = nil
for _, tab in ipairs(win._tabs) do if tab.Title == "Info" then infoTab = tab break end end
assert(infoTab, "info tab exists")
assert(buttonIconAsset(infoTab.NavButton) == "exodus.information", "info tab uses the info asset")
assert(buttonIconAsset(infoBtn) == "exodus.information", "info shortcut uses the info asset")
-- Fechar e nativo da topbar; Reiniciar NAO e nativo — o test-all cria
-- o proprio botao no rodape via AddFooterButton (com icone + nome),
-- como o dev faria. Na topbar so o icone nao deixava claro que e
-- para reiniciar.
assert(find(win.Instance, "Close"), "topbar has a close button")
assert(not findOpt(win.Instance, "Restart"), "topbar has no restart button")
local restartBtn = find(win.Instance, "FooterButton_reload")
assert(restartBtn, "footer has a restart button")
assert(restartBtn.Text == "Reiniciar", "footer restart button shows its name")
assert(buttonIconAsset(restartBtn) == "exodus.restart", "restart button uses the restart PNG")
assert(win.Gui:FindFirstChild("Launcher").ZIndex < win.Instance.ZIndex, "panel above launcher")
for _, mini in pairs(win.Minis) do
  assert(mini.Instance.ZIndex < win.Instance.ZIndex, "panel above every mini")
end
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
assert(opts.WalkSpeed.Value == 32 and #win._tabs == 5) -- Teste, Universal, Config, Info, Minis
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
local press = {UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(10,10)}
local resting = border.Transparency
beginPointer(clickArea,press)
assert(border.Transparency < resting, "press highlights the switch")
assert(cardBorder.Transparency == restingCardBorder, "press on the switch leaves the card border alone")
assert(card.BackgroundColor3 == cardColor and card.BackgroundTransparency == cardOpacity)
input.InputEnded:Fire(press)
  clickArea.InputEnded:Fire(press)
assert(border.Transparency == resting)
-- O mesmo contorno adaptativo é usado em repouso, hover e clique.
-- A interação altera somente a opacidade, sem saturar a superfície.
local originalTrackColor = track.BackgroundColor3
for _, tint in ipairs({Color3.fromRGB(140,45,50), Color3.fromRGB(45,125,65), Color3.fromRGB(65,45,140)}) do
  track.BackgroundColor3 = tint
  local h,s,v = tint:ToHSV()
  local edgeH,edgeS,edgeV = border.Color:ToHSV()
  assert(math.abs(edgeH-h) < 1e-6 and edgeS <= s and edgeV > v and edgeV - v <= 0.301,
    "dark colors receive a limited lighter outline without saturation boost")
  local base = border.Color:ToHex()
  beginPointer(clickArea,press)
  assert(border.Color:ToHex() == base and border.Transparency < resting and track.BackgroundColor3 == tint)
  input.InputEnded:Fire(press)
  clickArea.InputEnded:Fire(press)
  assert(border.Color:ToHex() == base and border.Transparency == resting, "press restores resting opacity")
end
for _, tint in ipairs({Color3.fromRGB(245,215,120), Color3.fromRGB(135,240,170), Color3.fromRGB(240,170,230)}) do
  track.BackgroundColor3 = tint
  local h,s,v = tint:ToHSV()
  local edgeH,edgeS,edgeV = border.Color:ToHSV()
  assert(math.abs(edgeH-h) < 1e-6 and edgeS <= s + 1e-6 and edgeV < v and v - edgeV <= 0.301,
    "bright components receive a limited darker outline")
end
track.BackgroundColor3 = Color3.fromRGB(255,255,255)
local _, neutralS, neutralV = border.Color:ToHSV()
assert(neutralS == 0 and neutralV == 0.7, "white surfaces retain a modest neutral outline")
track.BackgroundColor3 = originalTrackColor
-- Clique no FUNDO do card: alterna o toggle e clareia o contorno do card.
local background = control("AutoFarm", "Background")
assert(background and background.Parent == card, "toggle has a full-card background click area")
beginPointer(background,press)
assert(cardBorder.Transparency < restingCardBorder, "press on the card background brightens the card border")
assert(border.Transparency == resting, "press on the background leaves the switch border alone")
input.InputEnded:Fire(press)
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
do
  local arrow = find(control("AutoFarm", "Expand"), "Chevron")
  assert(#arrow:GetChildren() == 1 and arrow:FindFirstChildOfClass("ImageLabel").Image == "rbxasset://ExodusUi/ui_catalog_1_chevron-down.png", "child uses the shared arrow PNG")
end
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
beginPointer(control("WalkSpeed","SliderHit"),drag)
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
assert(opts.Target.Value=="Boss" and control("Target","Options").Visible, "single selection keeps the dropdown open")
click(find(opts.Target.Instance,"Option","Longe"))
assert(opts.Target.Value=="Longe" and control("Target","Options").Visible, "another option can be selected without reopening")
click(control("Target","Dropdown"))
assert(not control("Target","Options").Visible, "dropdown still closes on trigger click")
click(control("Target","Dropdown"))
assert(control("Target","Options").Visible)
input.InputBegan:Fire({UserInputType=Enum.UserInputType.Keyboard,KeyCode=Enum.KeyCode.Escape},false)
assert(not control("Target","Options").Visible,"dropdown closes on Escape")
click(control("Target","Dropdown"))
assert(control("Target","Options").Visible)
input.InputBegan:Fire({UserInputType=Enum.UserInputType.MouseButton1,Position={X=700,Y=500}},false)
input.InputEnded:Fire({UserInputType=Enum.UserInputType.MouseButton1})
assert(not control("Target","Options").Visible,"dropdown closes on outside click")
click(control("Modes","Dropdown"))
click(find(opts.Modes.Instance,"Option","Evento"))
assert(table.find(opts.Modes.Value,"Evento") and control("Modes","Options").Visible, "multi selection keeps the dropdown open")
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
    beginPointer(target,touch)
    input.InputEnded:Fire(touch)
  end
  edit(find(box,"Hex"),"invalid")
  click(find(box,"Button","Aplicar"))
  assert(box.Parent and opts.Tint.Value==initial)
  edit(find(box,"Hex"),"#F02040")
  local touch={UserInputType=Enum.UserInputType.Touch,Position={X=290,Y=0}}
  beginPointer(find(find(box,"Alpha"),"SliderHit"),touch)
  input.InputEnded:Fire(touch)
  if exit=="Backdrop" then click(find(root,"Backdrop"))
  elseif exit=="Escape" then input.InputBegan:Fire({KeyCode=Enum.KeyCode.Escape},false)
  else click(find(box,"Button",exit)) end
  assert(not box.Parent)
  if exit~="Aplicar" then assert(opts.Tint.Value==initial and opts.Tint:GetTransparency()==0) end
end
assert(opts.Tint.Value:ToHex()=="F02040" and opts.Tint:GetTransparency()==.5)
opts["Mini.Quick.Visible"]:SetValue(true)
local mini=find(root,"Mini_Quick")
assert(mini.Visible and find(mini,"ActionButton").Text=="OFF")
click(find(mini,"ActionButton"))
assert(opts.Enabled.Value and find(mini,"ActionButton").Text=="ON")
opts["Mini.Pill.Visible"]:SetValue(true)
assert(find(root,"Mini_Pill").Visible)
-- Aba Minis: todas as variantes nascem visíveis na tela.
local demoMinis = { "MiniComum", "MiniQuadrada", "MiniCirculo", "MiniPilula", "MiniIcone",
  "MiniTransparente", "MiniColorida", "MiniEstados", "MiniPainel" }
for _, miniId in ipairs(demoMinis) do
  local demoMini = find(root, "Mini_" .. miniId)
  assert(demoMini and demoMini.Visible, "test-all shows the " .. miniId .. " mini")
  local option = opts["Mini." .. miniId .. ".Visible"]
  assert(option and option.Value, "every example mini has a visibility toggle")
  local settings = opts["Mini." .. miniId .. ".Invisible"]
  local lock = opts["Mini." .. miniId .. ".Locked"]
  assert(settings and lock)
  settings:SetValue(true)
  lock:SetValue(true)
  assert(win.Minis[miniId]:IsInvisible() and win.Minis[miniId]:IsLocked())
  assert(not demoMini:FindFirstChildOfClass("UIStroke").Enabled)
  option:SetValue(false)
  assert(not demoMini.Visible)
  settings:SetValue(false)
  lock:SetValue(false)
  option:SetValue(true)
  assert(demoMini.Visible)
end
local locked = opts.LockedFeature
assert(locked:IsLocked() and find(locked.Instance, "Locked").Visible)
local lockLayer = find(locked.Instance, "Locked")
assert(lockLayer.BackgroundTransparency < 1 and find(lockLayer, "LockIcon"), "locked overlay covers the card with a lock")
-- Cinza escuro no bloqueio (6.5): o selo era 0.3 e o titulo por baixo
-- ficava ilegivel (contraste ~1.6:1 com o dim); com 0.5 o titulo passa
-- a ~3.6:1 e o selo continua claramente visivel como camada escura.
assert(lockLayer.BackgroundColor3.R < 0.2 and lockLayer.BackgroundTransparency == 0.5, "locked overlay is dark grey")
local lockIcon = find(lockLayer, "LockIcon")
assert(lockIcon:FindFirstChildOfClass("ImageLabel"), "lock uses PNG")
-- Filhos de verdade trancam junto com o pai; o sempre-visivel nao.
assert(opts.UnlockedChild:IsLocked() and find(opts.UnlockedChild.Instance, "Locked").Visible, "folded child locks with its parent")
assert(not opts.SharedChild:IsLocked(), "always-visible child is not locked with the parent")
-- Experimento (Spec.CHILD_OUTLINE): o filho tem contorno proprio,
-- igual a um componente solto — entao o selo de cadeado dele tambem
-- desenha contorno (como o de um componente solto). O pai bloqueado
-- mantem o contorno dele.
assert(find(opts.UnlockedChild.Instance, "Locked"):FindFirstChildOfClass("UIStroke"), "locked child has its own outline (experiment)")
assert(find(opts.LockedFeature.Instance, "Locked"):FindFirstChildOfClass("UIStroke"), "locked parent keeps its outline")
do
  local autoBody = opts.Nested.Instance.Parent
  for _, body in ipairs({opts.UnlockedChild.Instance.Parent, opts.SharedChild.Instance.Parent,
      autoBody, find(opts.AutoFarm.Instance.Parent, "InlineControls")}) do
    local pad = body:FindFirstChildOfClass("UIPadding")
    local gap = body:FindFirstChildOfClass("UIListLayout").Padding.Offset
    assert(pad.PaddingTop.Offset == gap and pad.PaddingBottom.Offset == gap)
    assert(pad.PaddingLeft.Offset == pad.PaddingRight.Offset)
    assert(body.Parent.Parent:FindFirstChildOfClass("UIListLayout").Padding.Offset == 0, "no extra gap on collapse")
  end
  assert(opts.UnlockedChild.Instance.Size.Y.Offset == opts.SharedChild.Instance.Size.Y.Offset)
  local clip = autoBody.Parent
  opts.AutoFarm:SetExpanded(false)
  assert(not clip.Visible and clip.Size.Y.Offset == 0 and clip.ClipsDescendants)
  opts.AutoFarm:SetExpanded(true)
  assert(clip.Visible and clip.AutomaticSize == Enum.AutomaticSize.Y)
end
assert(control("Amount", "Number").TextXAlignment == Enum.TextXAlignment.Center, "stepper value centred")
assert(control("Status", "Value").AutomaticSize == Enum.AutomaticSize.X, "readout value is content-sized")
local stars = find(opts.Rating.Instance, "Stars")
assert(stars.AnchorPoint.X == 1 and stars.Position.X.Scale == 1, "rate stars right, like the toggle")
assert(find(win.Instance, "Image") and find(win.Instance, "Spacer"), "test-all has AddImage and AddSpacer")
assert(win.Instance:FindFirstChild("Footer"):IsA("ScrollingFrame"), "footer scrolls")
assert(find(win.Instance, "FooterLine").Position.X.Offset == 12, "footer divider spans the nav too")
do
  local defaultMini, hiddenMini, actionMini, option, actions
  actions = 0
  local defaultWin = demoUi:CreateWindow({Title = "DefaultHidden", DeferMount = true, Build = function(window)
    local section = window:AddTab("Main"):AddSection("S")
    option = section:AddToggle("defaultHiddenOption", {Default=true})
    defaultMini = window:AddMini("defaultShownMini", {Visible=true, Default=true, Bind="defaultHiddenOption", Config=false})
    hiddenMini = window:AddMini("defaultHiddenMini", {Config=false})
    actionMini = window:AddMini("defaultActionMini", {Visible=true, Action=true, Config=false, Callback=function() actions += 1 end})
  end})
  assert(defaultWin:IsMinimized() and not defaultWin.Instance.Visible and not defaultMini.Instance.Visible)
  defaultWin:Mount()
  local launcher = defaultWin.Gui:FindFirstChild("Launcher")
  local reopen = launcher:FindFirstChild("Reopen")
  assert(defaultWin:IsMinimized() and not defaultWin.Instance.Visible and not defaultWin.Instance.Interactable)
  assert(launcher.Visible and reopen.Interactable and defaultMini.Instance.Visible and defaultMini.Button.Interactable)
  assert(option.Value and defaultMini:GetState() and not hiddenMini.Instance.Visible)
  defaultMini.Button.Activated:Fire()
  actionMini.Button.Activated:Fire()
  assert(not option.Value and not defaultMini:GetState() and actions == 1 and defaultWin:IsMinimized())
  reopen.Activated:Fire()
  assert(defaultWin.Instance.Visible and defaultMini.Instance.Visible and actionMini.Instance.Visible and not option.Value)
  reopen.Activated:Fire()
  assert(defaultWin:IsMinimized() and not defaultWin.Instance.Visible and defaultMini.Instance.Visible and actionMini.Instance.Visible)
  assert(not hiddenMini.Instance.Visible and not option.Value)
  defaultWin:Destroy()
end
-- Clique de verdade no switch: o input chega no switch E no fundo do
-- card; so o switch (topo) pode clarear. Janela limpa: so o switch tem
-- ZIndex 2, entao o stub (geometria plana) resolve o topo por ele.
local topWin = demoUi:CreateWindow({Title = "Topmost", Visible=true})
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
beginPointer(topClick,realClick)
topBackground.InputBegan:Fire(realClick)
assert(topTrackBorder.Transparency < topResting, "real switch press brightens the track")
assert(topCardBorder.Transparency == topCardResting, "real switch press leaves the card border alone")
input.InputEnded:Fire(realClick)
  topClick.InputEnded:Fire(realClick)
input.InputEnded:Fire(realClick)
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
opts["Mini.Manual.Visible"]:SetValue(true)
local manual = find(root, "Mini_Manual")
local action = find(manual, "ActionButton")
local pointer = {UserInputType=Enum.UserInputType.Touch, Position={X=120,Y=120}}
beginPointer(action,pointer)
assert(opts.Status.Value == "Pressionado")
input.InputEnded:Fire(pointer)
assert(opts.Status.Value == "Solto")
local header = find(manual, "DragHeader")
beginPointer(header,pointer)
pointer.Position = {X=140,Y=150}
input.InputChanged:Fire(pointer)
input.InputEnded:Fire(pointer)
assert(manual.Position.X.Scale == 0)
opts["Mini.Manual.Square"]:SetValue(true)
opts["Mini.Manual.Scale"]:SetValue(150)
opts["Mini.Manual.Transparency"]:SetValue(75)
-- Raio da mini quadrada (6.1): era 5, agora 12 (mais arredondado).
assert(manual:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 12)
assert(manual.Size.X.Offset == 252 and action.BackgroundTransparency == 0.75)
opts["Mini.Manual.Locked"]:SetValue(true)
local position = manual.Position
beginPointer(header,pointer)
pointer.Position = {X=180,Y=180}
input.InputChanged:Fire(pointer)
input.InputEnded:Fire(pointer)
assert(manual.Position == position)
opts["Mini.Manual.Locked"]:SetValue(false)
local mouse = {UserInputType=Enum.UserInputType.MouseButton1, Position={X=0,Y=0}}
beginPointer(header,mouse)
input.InputChanged:Fire({UserInputType=Enum.UserInputType.MouseMovement, Position={X=12,Y=20}})
input.InputEnded:Fire(mouse)
assert(manual.Position ~= position, "mouse can drag after unlocking")
opts["Mini.Modes.Visible"]:SetValue(true)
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
click(findIconButton(editor, "exodus.document"))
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
click(findIconButton(editor, "exodus.minimize"))
assert(opts.ModalSize.Value == 0)
click(findIconButton(editor, "exodus.check"))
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
    local batch = table.clone(pendingTweens)
    -- Fase 1: aplica o valor final de TODOS os tweens pendentes.
    -- No Roblox os tweens rodam juntos e todos chegam ao fim; se um
    -- Completed (ex.: o destroyNow do fade de saida) destruir o gui e
    -- cancelar os outros, eles ja estao no valor final. Antes, o
    -- primeiro a terminar cancelava o resto e o fade da mini (0.5)
    -- nunca chegava a 1.
    for tween in pairs(batch) do
      if pendingTweens[tween] then
        pendingTweens[tween] = nil
        for key, value in pairs(tween._properties) do tween._object[key] = value end
      end
    end
    -- Fase 2: dispara os Completed (podem criar novos tweens, que o
    -- while pega na proxima volta).
    for tween in pairs(batch) do
      tween.Completed:Fire()
    end
  end
end
-- O fade e o deslize da página compartilham o progresso inclusive em reversões.
do
  local originalTab = win._selectedTab
  local first, second = win._tabs[1], win._tabs[2]
  win:SelectTab(first)
  deferTweens = true
  win:SelectTab(second)
  local slide
  for tween in pairs(pendingTweens) do
    if tween._object.Name == "Opacity" and tween._properties.Value == 1 then slide = tween end
  end
  assert(slide and slide._info[1] == 0.2 and slide._info[2] == Enum.EasingStyle.Sine and slide._info[3] == Enum.EasingDirection.Out)
  assert(second.Instance.Position.Y.Offset == 8)
  slide._object.Value = 0.625
  assert(second.Instance.Position.Y.Offset == 4, "page opacity and slide use the same progress")
  win:SelectTab(first)
  win:SelectTab(second)
  assert(second.Instance.Position.Y.Offset == 4, "rapid navigation resumes without a position jump")
  finishTweens()
  assert(second.Instance.Visible and second.Instance.Position.Y.Offset == 0 and not first.Instance.Visible)
  local launcher = win.Gui:FindFirstChild("Launcher")
  local scale = launcher:FindFirstChild("PressScale")
  local reopen = find(launcher,"Reopen")
  local logo = find(reopen,"Icon")
  assert(logo and logo.Parent.Size.X.Offset == 34 and logo.Parent.Size.Y.Offset == 34, "launcher logo is larger")
  local pointer = {UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(10,10)}
  beginPointer(reopen,pointer)
  local function scaleTween()
    for tween in pairs(pendingTweens) do
      if tween._object == scale then return tween end
    end
  end
  local down = scaleTween()
  assert(down and down._properties.Scale < 1 and down._info[1] == 0.09 and down._info[2] == Enum.EasingStyle.Sine)
  input.InputEnded:Fire(pointer)
  reopen.InputEnded:Fire(pointer)
  local up = scaleTween()
  assert(up and up ~= down and not pendingTweens[down] and up._properties.Scale == 1 and up._info[1] == 0.14)
  finishTweens()
  assert(scale.Scale == 1)
  deferTweens = false
  win:SelectTab(originalTab)
end
deferTweens = true
local minimizeButton = find(win.Instance,"Minimize")
click(minimizeButton)
assert(not win._minimized and minimizeButton:GetAttribute("ExodusActionPending"), "action waits for the outline")
local actionTween
for tween in pairs(pendingTweens) do
  if tween._object == minimizeButton:FindFirstChildOfClass("UIStroke") then actionTween = tween end
end
assert(actionTween and actionTween._info[1] == 0.12 and actionTween._properties.Transparency == 0.24)
assert(win.Instance.Visible, "hide completes with fade")
win:Show()
finishTweens()
assert(win.Instance.Visible, "reopening cancels stale hide")
click(find(win.Instance,"Minimize"))
finishTweens()
assert(not win.Instance.Visible and win._minimized and not minimizeButton:GetAttribute("ExodusActionPending"))
click(find(win.Gui,"Reopen"))
finishTweens()
deferTweens = false
assert(win.Instance.Visible)
do
  local activated = 0
  local footer = win:AddFooterButton({Id="pulseTest", Title="Pulse", Callback=function() activated += 1 end})
  deferTweens = true
  click(footer.Instance)
  click(footer.Instance)
  assert(activated == 0 and footer.Instance:GetAttribute("ExodusActionPending"), "footer also waits")
  finishTweens()
  assert(activated == 1, "repeated activation only runs one action")
  deferTweens = false
  footer:Destroy()
end
-- Minis e launcher cruzam a borda durante o arraste e retornam ao soltar.
do
  local dragWindow = demoUi:CreateWindow({Title="Retorno", Size=UDim2.fromOffset(400,300), Visible=true})
  local reported
  local mini = dragWindow:AddMini("Return", {Position=UDim2.fromOffset(10,10), OnDragEnd=function(position)
    reported = position
  end})
  mini:Show()
  local launcher = dragWindow.Gui:FindFirstChild("Launcher")
  local reopen = launcher:FindFirstChild("Reopen")
  local function dragPastLeft(target, surface)
    local gesture = {UserInputType=Enum.UserInputType.Touch, Position=Vector2.new(10,10)}
    beginPointer(surface,gesture)
    gesture.Position = Vector2.new(-100,10)
    input.InputChanged:Fire(gesture)
    assert(target.Position.X.Offset == -32, "drag can cross the edge with 16 px reachable")
    input.InputEnded:Fire(gesture)
    assert(target.Position.X.Offset == -32, "release starts a tween without snapping")
    local returnTween
    for tween in pairs(pendingTweens) do
      if tween._object == target and tween._properties.Position then returnTween = tween end
    end
    assert(returnTween and returnTween._info[1] == 0.32 and returnTween._info[2] == Enum.EasingStyle.Back
      and returnTween._info[3] == Enum.EasingDirection.Out)
    -- Grabbing again during the return starts on the visible part.
    gesture.Position = Vector2.new(10,10)
    beginPointer(surface,gesture)
    assert(not pendingTweens[returnTween], "re-grab cancels spring")
    input.InputEnded:Fire(gesture)
    finishTweens()
    assert(target.Position.X.Offset == 0, "the same return tween brings the UI back")
  end
  deferTweens = true
  dragPastLeft(mini.Instance, mini.Button)
  assert(reported.X.Offset == 0, "OnDragEnd can save the settled position")
  dragPastLeft(launcher, reopen)
  local panel = dragWindow.Instance
  local titleBar = panel:FindFirstChild("TitleBar")
  titleBar:FindFirstChild("HeaderActions").Visible = false
  local gesture = {UserInputType=Enum.UserInputType.Touch, Position=Vector2.new(100,100)}
  beginPointer(titleBar,gesture)
  gesture.Position = Vector2.new(-200,100)
  input.InputChanged:Fire(gesture)
  local outside = panel.Position.X.Offset
  input.InputEnded:Fire(gesture)
  local spring
  for tween in pairs(pendingTweens) do
    if tween._object == panel and tween._properties.Position then spring = tween end
  end
  assert(spring and spring._info[1] == 0.32 and spring._info[2] == Enum.EasingStyle.Back
    and spring._info[3] == Enum.EasingDirection.Out, "menu uses the same spring")
  finishTweens()
  assert(panel.Position.X.Offset > outside, "menu returns to bounds")
  deferTweens = false
  dragWindow:Destroy()
end
-- Entrada: a janela monta transparente e menor, e termina opaca e normal.
deferTweens = true
local entering = demoUi:CreateWindow({ Title = "Entrada", Visible=true })
local enteringPanel = entering.Instance
local enteringScale = enteringPanel:FindFirstChild("UIScale")
assert(enteringPanel.Visible, "entrance shows the panel")
assert(enteringPanel.BackgroundTransparency == 1, "entrance starts transparent")
local startScale = enteringScale.Scale
finishTweens()
assert(enteringPanel.BackgroundTransparency < 1, "entrance ends opaque")
assert(enteringScale.Scale == startScale, "entrance keeps internal layout at its fitted scale")
-- Saida: Destroy() some com fade antes de desmontar.
deferTweens = true
local enteringLauncher = entering.Gui:FindFirstChild("Launcher")
entering:Destroy()
assert(enteringPanel.Visible, "exit keeps the panel until the fade ends")
assert(not entering._destroyed, "exit destroys only after the fade")
finishTweens()
assert(entering._destroyed, "exit destroys after the fade")
assert(not enteringLauncher.Parent, "exit releases the launcher with the window")
deferTweens = false
-- Fechar e nativo da topbar; Reiniciar vem do botao que o test-all
-- criou via AddFooterButton, com Dialog. Cancelar preserva a janela
-- e o estado; confirmar reinicia/fecha.
local parentGui = win.Gui.Parent
click(find(win.Instance, "FooterButton_reload"))
local confirmBox = find(parentGui, "Dialog")
assert(confirmBox and confirmBox.Visible, "restart opens a confirm box")
click(find(confirmBox, "Button", "Cancelar"))
assert(not win._destroyed and win.Instance.Visible, "cancel keeps the window and its state")
click(find(win.Instance, "FooterButton_reload"))
confirmBox = find(parentGui, "Dialog")
click(find(confirmBox, "Button", "Reiniciar"))
local newUi = instances[#instances]
assert(newUi and newUi ~= demoUi, "reload loads a fresh library instance")
local reloaded = newUi._windows[1]
assert(win._destroyed and reloaded ~= win and reloaded:IsMinimized() and not reloaded.Instance.Visible)
assert(reloaded.Minis.MiniComum.Instance.Visible)
reloaded.Gui:FindFirstChild("Launcher"):FindFirstChild("Reopen").Activated:Fire()
assert(reloaded.Instance.Visible)
assert(#newUi._windows == 1 and newUi.Options.WalkSpeed.Value == 32)
click(find(reloaded.Instance, "Close"))
confirmBox = find(reloaded.Gui.Parent, "Dialog")
click(find(confirmBox, "Button", "Fechar"))
assert(reloaded._destroyed and next(newUi.Options)==nil)
newUi:Destroy()
demoUi:Destroy()
assert(input.InputBegan:Count()==0 and input.InputChanged:Count()==0 and input.InputEnded:Count()==0)
-- Rodada 4: launcher, minis, Rate, pares, medidas e quebra de texto.
local r4 = loadLibrary()
local r4win = r4:CreateWindow({ Title = "R4", Animations = true, LauncherShape = "square", LauncherContent = "letter" })
local r4launcher = r4win.Gui:FindFirstChild("Launcher")
assert(r4launcher and r4launcher.Visible, "launcher starts visible")
local r4reopen = r4launcher:FindFirstChild("Reopen")
assert(r4reopen:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 12, "launcher square radius (6.1: miniSquare)")
assert(r4reopen:FindFirstChild("Letter").Text == "R", "launcher shows first letter of the title")
-- Launcher permanece visivel com o hub aberto, menor e transparente.
r4win:Show()
assert(r4launcher.Visible and r4reopen:FindFirstChild("Letter").TextTransparency == 0.5, "launcher transparent when hub open")
assert(r4reopen:FindFirstChildOfClass("UIStroke").Thickness == 1.4 and r4win.Instance:FindFirstChildOfClass("UIStroke").Thickness == 1.4, "outer borders are thicker")
r4win:Hide()
assert(r4launcher.Visible and r4reopen:FindFirstChild("Letter").TextTransparency == 0, "launcher back to normal when hub closed")
r4reopen.Activated:Fire()
assert(r4win.Instance.Visible, "launcher toggles hub open")
r4reopen.Activated:Fire()
assert(not r4win.Instance.Visible, "launcher toggles hub closed")
local r4tab = r4win:AddTab({ Title = "Main" })
local r4section = r4tab:AddSection("Minis")
-- Forma circulo: tamanho x tamanho, raio redondo.
local circleMini = r4win:AddMini("Circle", { Title = "C", Shape = "circle", Size = 56 })
assert(circleMini.Instance.Size.X.Offset == 56 and circleMini.Instance.Size.Y.Offset == 56, "circle mini is square")
do
  local outer = circleMini.Instance:FindFirstChildOfClass("UIStroke")
  local inner = r4win.Instance:FindFirstChild("TitleBar"):FindFirstChildOfClass("UIStroke")
  local menuEdge = r4win.Instance:FindFirstChildOfClass("UIStroke")
  circleMini:SetColor(r4win.Instance.BackgroundColor3)
  r4win.Instance:FindFirstChild("TitleBar").BackgroundColor3 = r4win.Instance.BackgroundColor3
  assert(outer.Color:ToHex() == inner.Color:ToHex() and menuEdge.Color:ToHex() == inner.Color:ToHex())
  assert(outer.Thickness == 1.4 and inner.Thickness == 1 and outer.Transparency == inner.Transparency)
end
-- Fade da mini: com tween adiado, Show/Hide nao aplicam na hora.
deferTweens = true
circleMini:Show()
assert(circleMini.Instance.Visible and circleMini.Button.BackgroundTransparency == 1, "mini fade in starts transparent")
finishTweens()
assert(circleMini.Button.BackgroundTransparency == 0, "mini fade in completes")
circleMini:Hide()
assert(circleMini.Instance.Visible and circleMini.Button.BackgroundTransparency == 0, "mini fade out starts opaque")
finishTweens()
assert(not circleMini.Instance.Visible, "mini fade out completes hidden")
deferTweens = false
-- Config = true: a mini ja vem com a config padrao na primeira aba.
local _cfgMini = r4win:AddMini("Cfg", { Title = "Cfg", Shape = "pill", Config = true })
assert(r4.Options["Mini.Cfg.Square"] and r4.Options["Mini.Cfg.Locked"] and r4.Options["Mini.Cfg.Invisible"], "mini default config options exist")
assert(r4.Options["Mini.Cfg.CornerRadius"] and r4.Options["Mini.Cfg.Width"] and r4.Options["Mini.Cfg.Height"], "mini shape config options exist")
-- Invisivel: some visualmente, segue clicavel.
local invMini = r4win:AddMini("Inv", { Title = "Inv", Shape = "pill" })
invMini:Show()
invMini:SetInvisible(true)
assert(invMini:IsInvisible() and invMini.Button.Interactable, "invisible mini stays clickable")
assert(invMini.Button.BackgroundTransparency == 1 and invMini.Button.TextTransparency == 1, "invisible mini hides visuals")
invMini:SetInvisible(false)
assert(invMini.Button.BackgroundTransparency == 0, "mini visible again")
-- Raio do canto explicito.
local crMini = r4win:AddMini("CR", { Title = "CR", Shape = "pill", Size = 48 })
crMini:SetCornerRadius(8)
assert(crMini.Instance:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 8, "mini corner radius")
-- Trava: nao move enquanto lockado.
crMini:SetLocked(true)
assert(crMini:IsLocked(), "mini locked")
-- Chevron do Group: usa PNG e gira ao abrir/fechar.
do
local chevGroup = r4tab:AddGroup({ Title = "G", Collapsible = true, Collapsed = true })
local chevron = find(chevGroup.Instance, "Chevron")
assert(chevron:FindFirstChildOfClass("ImageLabel").Image == "rbxasset://ExodusUi/ui_catalog_1_chevron-down.png")
-- Mesmo controlador do filho: o botao do chevron tem a hitbox padrao
-- (40x40) e o cabecalho do Group tem 40px de altura.
local collapse = find(chevGroup.Instance, "Collapse")
assert(collapse.Size.X.Offset == 40 and collapse.Size.Y.Offset == 40, "group chevron hitbox is 40x40 like the child's")
local header = chevGroup.Instance:FindFirstChild("Header")
assert(header and header.Size.Y.Offset == 40, "collapsible group header is 40px tall")
assert(chevGroup:IsCollapsed() and chevron.Rotation == 0, "group starts collapsed")
chevGroup:SetCollapsed(false)
assert(not chevGroup:IsCollapsed() and chevron.Rotation == 180, "group chevron rotates on expand")
end
-- Rate: muitas estrelas quebram pra baixo; poucas ficam numa linha.
local bigRate = r4section:AddRate("BigRate", { Title = "Longa", Default = 7, Max = 12 })
local rateCard = bigRate.Instance
rateCard.AbsoluteSize = { X = 300, Y = 460 }
rateCard:GetPropertyChangedSignal("AbsoluteSize"):Fire()
local starsRow = rateCard:FindFirstChild("Stars")
assert(starsRow.AnchorPoint.X == 0 and starsRow.Position.Y.Offset == 30, "many stars wrap below the title")
rateCard.AbsoluteSize = { X = 580, Y = 460 }
rateCard:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(starsRow.AnchorPoint.X == 1, "stars stay on one line when wide")
-- Dialog com botoes so de icone: 4x36 + 3x8 = 168 <= 416, cabem sem rolar.
local dlg = r4win:Dialog({
  Title = "D", Width = 440,
  Buttons = {
    { Icon = "exodus.document", Style = "primary" },
    { Icon = "exodus.close" },
    { Icon = "exodus.minimize" },
    { Icon = "exodus.check" },
  },
})
local actions = dlg.Instance:FindFirstChild("Actions")
local totalWidth = 0
for _, child in ipairs(actions:FindFirstChild("ActionContent"):GetChildren()) do
  if child:IsA("TextButton") then totalWidth += child.Size.X.Offset + 8 end
end
assert(totalWidth - 8 <= 440 - 24, "icon dialog buttons fit")
local actionContent=actions:FindFirstChild("ActionContent")
assert(actionContent.Position.X.Offset>=4 and actionContent.Size.X.Offset+2*actionContent.Position.X.Offset==actions.CanvasSize.X.Offset)
assert(not actions.ScrollingEnabled)
for _=1,4 do dlg:AddButton({Title="More"}) end
assert(actions.ScrollingEnabled and actionContent.Position.X.Offset>=4 and
  actionContent.Size.X.Offset+2*actionContent.Position.X.Offset==actions.CanvasSize.X.Offset, "overflow preserves both outline margins")
dlg:Close(true)
-- Filho: EXPERIMENTO (Spec.CHILD_OUTLINE) — o filho tem contorno
-- proprio, igual a um componente solto; o contorno do pai continua.
local pToggle = r4section:AddToggle("Parent", { Title = "P" })
local pChildren = pToggle:AddChildren()
pChildren:AddToggle("Child", { Title = "C" })
local branch = pToggle.Instance.Parent
assert(branch.Name == "Branch" and branch:FindFirstChildOfClass("UIStroke"), "combined wrapper has the outline")
local childCard = pChildren.Instance:FindFirstChild("Card")
assert(childCard and childCard:FindFirstChildOfClass("UIStroke"), "child card has its own outline (experiment)")
pToggle:SetLocked(true)
assert(branch:FindFirstChildOfClass("UIStroke").Transparency == 0.75, "locked combined outline dims")
-- Stepper: respiro de 8px entre -, campo e +.
local stepper = r4section:AddStepper("Stp", { Title = "S", Default = 4, Min = 0, Max = 20, Step = 2 })
assert(stepper.Instance:FindFirstChild("Decrease").Position.X.Offset == -110
  and stepper.Instance:FindFirstChild("Number").Position.X.Offset == -48
  and stepper.Instance:FindFirstChild("Increase").Position.X.Offset == -12, "stepper spacing")
-- Dropdown: gap entre as opcoes e padding interno da lista.
local dd = r4section:AddDropdown("DD", { Title = "D", Values = { "A", "B", "C" }, Default = "A" })
dd.Instance:FindFirstChild("Dropdown").Activated:Fire()
local optList = dd.Instance:FindFirstChild("Choices"):FindFirstChild("Options")
assert(optList:FindFirstChildOfClass("UIListLayout").Padding.Offset == 6, "dropdown options have a gap")
assert(optList:FindFirstChildOfClass("UIPadding").PaddingTop.Offset == 8, "dropdown list has inner padding")
-- Topbar e sidebar usam o mesmo raio interno, menor que o painel.
local topRadius = find(r4win.Instance,"TitleBar"):FindFirstChildOfClass("UICorner").CornerRadius.Offset
assert(topRadius == 8 and r4win.Instance:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 14)
assert(find(r4win.Instance,"NavSurface"):FindFirstChildOfClass("UICorner").CornerRadius.Offset == topRadius)
for _, t in ipairs(r4win._tabs) do
  assert(t.NavButton:FindFirstChildOfClass("UICorner").CornerRadius.Offset == topRadius, "page button radius matches topbar")
end
-- Medidas contra os tokens: altura de cartao 44, slider 60, gap 6.
local mToggle = r4section:AddToggle("Measure", { Title = "M" })
assert(mToggle.Instance.Size.Y.Offset == 44, "card height is CARD_H")
local mSlider = r4section:AddSlider("MeasureSlider", { Title = "S", Default = 0, Min = 0, Max = 10 })
assert(mSlider.Instance.Size.Y.Offset == 60, "slider height is SLIDER_H")
local sectionLayout = r4section.Instance:FindFirstChild("Container"):FindFirstChild("Items"):FindFirstChildOfClass("UIListLayout")
assert(sectionLayout.Padding.Offset == 6, "section gap is CARD_GAP")
-- Quebra de linha: titulo de grupo/secao quebra; readout tem teto.
local longGroup = r4tab:AddGroup({ Title = string.rep("Titulo longo ", 10), Collapsible = false })
local groupTitle = longGroup.Instance:FindFirstChild("Title")
assert(groupTitle.TextWrapped and groupTitle.AutomaticSize == Enum.AutomaticSize.Y, "group title wraps")
local longSection = r4tab:AddSection(string.rep("Secao longa ", 10))
assert(longSection.Instance:FindFirstChild("Heading").TextWrapped, "section heading wraps")
local readout = r4section:AddReadout("LongReadout", { Title = "R", Default = string.rep("x", 100) })
assert(readout.Instance:FindFirstChild("Value"):FindFirstChildOfClass("UISizeConstraint"), "readout value has a width cap")
-- Matriz de pares: cada componente com outro, nos dois slots.
local function addToSlot(slot, kind, id)
  if kind == "Button" then
    return slot:AddButton({ Title = kind, Callback = function() end })
  elseif kind == "Segmented" then
    return slot:AddSegmented(id, { Title = kind, Values = { "A", "B" }, Default = "A" })
  elseif kind == "Dropdown" then
    return slot:AddDropdown(id, { Title = kind, Values = { "A", "B" }, Default = "A" })
  elseif kind == "Rate" then
    return slot:AddRate(id, { Title = kind, Default = 3, Max = 5 })
  elseif kind == "Slider" then
    return slot:AddSlider(id, { Title = kind, Default = 50, Min = 0, Max = 100 })
  elseif kind == "Stepper" then
    return slot:AddStepper(id, { Title = kind, Default = 2, Min = 0, Max = 10 })
  elseif kind == "Checkbox" then
    return slot:AddCheckbox(id, { Title = kind, Default = true })
  else
    return slot:AddToggle(id, { Title = kind, Default = false })
  end
end
local pairSection = r4tab:AddSection("Pairs")
local combos = {
  { "Rate", "Toggle" }, { "Toggle", "Rate" }, { "Toggle", "Button" },
  { "Button", "Segmented" }, { "Rate", "Rate" }, { "Checkbox", "Stepper" },
  { "Slider", "Toggle" }, { "Dropdown", "Button" },
}
for index, combo in ipairs(combos) do
  local pair = pairSection:AddPair()
  local left = addToSlot(pair.Left, combo[1], "P" .. index .. "L")
  local right = addToSlot(pair.Right, combo[2], "P" .. index .. "R")
  assert(left and right, "pair combo creates both sides: " .. combo[1] .. "+" .. combo[2])
  -- UM contorno so, no cartao combinado; nenhum no cartao de dentro.
  local strokes = 0
  for _, obj in ipairs(pair.Instance:GetDescendants()) do
    if obj:IsA("UIStroke") and obj.Parent == pair.Instance then strokes += 1 end
  end
  assert(strokes == 1, "pair has exactly one outline: " .. combo[1] .. "+" .. combo[2])
  for _, side in ipairs({ left, right }) do
    assert(not side.Instance:FindFirstChildOfClass("UIStroke"), "pair inner card has no outline: " .. combo[1] .. "+" .. combo[2])
    assert(side.Instance.Size.X.Scale == 1, "pair inner card fills its slot")
  end
  -- Nenhum contorno em volta de texto dentro do par.
  for _, obj in ipairs(pair.Instance:GetDescendants()) do
    if obj:IsA("TextLabel") then assert(not obj:FindFirstChildOfClass("UIStroke"), "no outline around text in pair") end
    if obj.Name == "Star" then assert(not obj:FindFirstChildOfClass("UIStroke"), "no outline around star in pair") end
  end
  -- Slots: esquerdo 0.5/-3, direito 0.5/+3, gap 6.
  local slots = {}
  for _, child in ipairs(pair.Instance:GetChildren()) do
    if child.Name == "Slot" then slots[#slots + 1] = child end
  end
  assert(#slots == 2 and slots[1].Position.X.Scale == 0 and slots[2].Position.X.Scale == 0.5, "pair slots are left/right")
end
r4win:Destroy()
r4:Destroy()
-- Rodada 4 (seções 5/8/9): arrastar, redimensionar, conteúdo dinâmico,
-- Restart preservando o estado. A animação em si já é toda centralizada
-- no Motion (nenhum TweenService fora de core/motion.luau); aqui vão as
-- verificações de comportamento das seções 8 e 9.
local r5 = loadLibrary()
local r5win = r5:CreateWindow({ Title = "R5", AllowOffscreen = "partial", Animations = true, Visible=true })
local r5panel = r5win.Instance
local r5titleBar = r5panel:FindFirstChild("TitleBar")
local r5actions = r5titleBar:FindFirstChild("HeaderActions")
local function fireTitleDrag(from, to)
  beginPointer(r5titleBar,{ UserInputType = Enum.UserInputType.MouseButton1, Position = from })
  input.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = to })
  input.InputEnded:Fire({ UserInputType = Enum.UserInputType.MouseButton1 })
end
-- Arrastar: clique num botão do header não move a janela (seção 8).
-- A geometria do stub é plana (tudo 0,0/580,460), então qualquer posição
-- está sobre os botões do header — o que testa exatamente o filtro.
local posBefore = r5panel.Position
fireTitleDrag(Vector2.new(100, 100), Vector2.new(300, 200))
assert(r5panel.Position.X.Offset == posBefore.X.Offset and r5panel.Position.Y.Offset == posBefore.Y.Offset,
  "clicking a header button does not drag the window")
-- Arrastar pela title bar (sem botão embaixo) move a janela.
r5actions.Visible = false
fireTitleDrag(Vector2.new(100, 100), Vector2.new(300, 200))
-- Centro (290,230) + delta (200,100) = (490,330); Offset = centro - metade da viewport.
assert(r5panel.Position.X.Offset == 200 and r5panel.Position.Y.Offset == 100, "dragging the title bar moves the window")
-- Arrastar trava a janela na área disponível (seção 8).
r5panel.Position = UDim2.fromScale(0.5, 0.5)
fireTitleDrag(Vector2.new(100, 100), Vector2.new(2000, 2000))
-- Centro trava em (750,630); Offset = (460,400).
assert(r5panel.Position.X.Offset == 460 and r5panel.Position.Y.Offset == 400, "drag clamps the window inside the viewport")
r5actions.Visible = true
-- Redimensionar (seção 8): grip no canto, hold + arrastar.
local grip = r5win._resizeGrip
assert(grip and grip.Name == "ResizeGrip", "window has a resize grip")
assert(grip:FindFirstChildOfClass("ImageLabel"), "resize grip has a visible handle")
local function gripPress(pos)
  beginPointer(grip,{ UserInputType = Enum.UserInputType.MouseButton1, Position = pos })
end
local function gripMove(pos)
  input.InputChanged:Fire({ UserInputType = Enum.UserInputType.MouseMovement, Position = pos })
end
local function gripRelease()
  input.InputEnded:Fire({ UserInputType = Enum.UserInputType.MouseButton1 })
end
-- A escala inteira muda proporcionalmente, sem alterar o tamanho lógico.
local originalSize = r5panel.Size
local r5scale = r5panel:FindFirstChildOfClass("UIScale")
local originalScale = r5scale.Scale
gripPress(Vector2.new(570,450))
gripMove(Vector2.new(500,400))
assert(r5scale.Scale < originalScale and r5panel.Size == originalSize, "drag uniformly scales all content")
gripMove(Vector2.new(570,450))
assert(math.abs(r5scale.Scale-originalScale)<1e-6, "returning to the same point restores the original scale")
gripRelease()
for _, name in ipairs({"ResizeLeft","ResizeRight","ResizeTop","ResizeBottom","ResizeTL","ResizeTR","ResizeBL",
  "MoveLeft","MoveRight","MoveBottom"}) do assert(r5panel:FindFirstChild(name)) end
local rightEdge = r5panel:FindFirstChild("ResizeRight")
local before = r5scale.Scale
beginPointer(rightEdge,{UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(448,230)})
gripMove(Vector2.new(448-before*580*0.01,230))
assert(math.abs(r5scale.Scale-before*0.99)<1e-6, "1% edge movement changes the displayed scale by 1%")
gripRelease()
r5panel.Position = UDim2.fromScale(0.5,0.5)
local moveBeforePos = r5panel.Position
local moveLeft = r5panel:FindFirstChild("MoveLeft")
local beforeMoveScale = r5scale.Scale
beginPointer(moveLeft,{UserInputType=Enum.UserInputType.MouseButton1,Position=Vector2.new(140,230)})
gripMove(Vector2.new(180,260))
assert(r5panel.Position.X.Offset == moveBeforePos.X.Offset+40 and r5panel.Position.Y.Offset == moveBeforePos.Y.Offset+30)
assert(r5scale.Scale==beforeMoveScale, "move band does not resize")
gripRelease()
-- Resizable = false: sem grip e sem handles de resize, mas com mover.
local noRsz = r5:CreateWindow({ Title = "NoRsz", Resizable = false })
local noRszPanel = noRsz.Instance
assert(noRszPanel:FindFirstChild("ResizeGrip") == nil, "Resizable=false has no grip")
assert(noRszPanel:FindFirstChild("ResizeRight") == nil, "Resizable=false has no edge resize handle")
assert(noRszPanel:FindFirstChild("MoveLeft"), "Resizable=false still has the move band")
noRsz:Destroy()
r5win:Destroy()
r5:Destroy()
-- Conteúdo dinâmico (seção 9): SetValue/SetTitle atualizam sem recriar.
local r6 = loadLibrary()
local r6win = r6:CreateWindow({ Title = "R6", Animations = false })
local r6tab = r6win:AddTab({ Title = "Main" })
local r6section = r6tab:AddSection("S")
local dynToggle = r6section:AddToggle("dyn", { Title = "Dyn", Default = false })
dynToggle:SetValue(true)
assert(dynToggle.Value == true, "SetValue updates the toggle live")
assert(find(dynToggle.Instance, "Thumb").Position.X.Scale == 1, "toggle thumb moves on SetValue")
dynToggle:SetTitle("Novo nome")
assert(find(dynToggle.Instance, "Title").Text == "Novo nome", "SetTitle updates the title live")
local dynLabel = r6section:AddLabel({ Text = "Antes" })
dynLabel:SetValue("Depois")
assert(dynLabel.Instance.Text == "Depois", "SetValue updates the label live")
-- Reiniciar preserva o estado (seção 9): o valor volta na instância nova.
local keepToggle = r6section:AddToggle("keep", { Title = "Keep", Default = false })
local keepSlider = r6section:AddSlider("vol", { Title = "Vol", Default = 10, Min = 0, Max = 100 })
keepToggle:SetValue(true)
keepSlider:SetValue(77)
r6win:Restart()
assert(shared.ExodusUiSavedOptions and shared.ExodusUiSavedOptions.keep == true
  and shared.ExodusUiSavedOptions.vol == 77, "restart snapshots Options to the global env")
finishTweens()
assert(r6win._destroyed, "restart destroys the window after the exit fade")
local r7 = loadLibrary()
local r7win = r7:CreateWindow({ Title = "R7", Animations = false })
local r7section = r7win:AddTab({ Title = "Main" }):AddSection("S")
local r7toggle = r7section:AddToggle("keep", { Title = "Keep", Default = false })
local r7slider = r7section:AddSlider("vol", { Title = "Vol", Default = 10, Min = 0, Max = 100 })
assert(r7toggle.Value == true, "restart restores the toggle value in the new instance")
assert(r7slider.Value == 77, "restart restores the slider value in the new instance")
shared.ExodusUiSavedOptions = nil
r7win:Destroy()
r7:Destroy()
r6:Destroy()
-- API pública (seção 10): catálogo, acesso, páginas padrão, validação.
-- Função própria: o chunk do teste já está perto do limite de 200
-- registradores locais do Luau, e os locais daqui vivem só dentro dela.
local function apiTests()
local api = loadLibrary()
-- GetCatalog: 181 entradas, cópia (mexer na devolvida não afeta a próxima).
local catalog = api:GetCatalog()
assert(type(catalog) == "table" and #catalog == 181, "catalog has 181 entries")
assert(catalog[1].Id == "exodus.catalog.alert", "catalog first entry")
catalog[1].Id = "x"
assert(api:GetCatalog()[1].Id == "exodus.catalog.alert", "catalog returns a copy")
-- Catálogo baixa do GitHub raw (download ligado, sem rbxassetid).
-- HttpGet mockado: devolve bytes falsos e grava as URLs pedidas. O
-- writefile/getcustomasset já são mockados (shared) e devolvem
-- "rbxasset://" .. path. Restaura o HttpGet logo depois de criar a
-- janela (o download acontece na criação; as asserções só leem).
local downloadedUrls = {}
local realHttpGet = game.HttpGet
game.HttpGet = function(_, url)
  downloadedUrls[#downloadedUrls + 1] = url
  return "\137PNG\r\n\26\nmock"
end
local dlWin = api:CreateWindow({ Title = "Download", Animations = false })
local dlTab = dlWin:AddTab({ Title = "Main", Icon = "exodus.catalog.back" })
local dlSection = dlTab:AddSection("S")
local dlLocked = dlSection:AddToggle("dlLocked", { Title = "Bloqueada", Locked = true })
game.HttpGet = realHttpGet
-- O cadeado usa o lock.png do catálogo.
local dlLockLayer = find(dlLocked.Instance, "Locked")
local dlLockIcon = find(dlLockLayer, "LockIcon")
local dlLockImage = dlLockIcon:FindFirstChildOfClass("ImageLabel")
assert(dlLockImage and dlLockImage.Image == "rbxasset://ExodusUi/ui_catalog_1_lock.png", "lock uses the catalog lock.png download")
assert(table.find(downloadedUrls, "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/lock.png"), "lock.png downloads from assets/catalog")
-- Ícone do catálogo numa aba: ImageLabel com o PNG baixado e a cor
-- AccentLight (Recolorable = true na tabela CATALOG).
local dlTabIcon = dlTab.NavButton:FindFirstChild("IconHolder"):FindFirstChildOfClass("ImageLabel")
assert(dlTabIcon and dlTabIcon.Image == "rbxasset://ExodusUi/ui_catalog_1_back.png", "catalog icon uses the GitHub raw download")
assert(table.find(downloadedUrls, "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/back.png"), "back.png downloads from assets/catalog")
local dlTint = dlTabIcon.ImageColor3
local dlAccent = api:GetTheme().AccentLight
assert(dlTint.R == dlAccent.R and dlTint.G == dlAccent.G and dlTint.B == dlAccent.B, "catalog Recolorable icon gets AccentLight")
-- O logo também usa o PNG baixado (o teste do rbxasset:// não pode
-- engolir o caminho do getcustomasset — ver assets.luau).
local dlLogo = find(dlWin.Instance, "LogoHolder"):FindFirstChildOfClass("ImageLabel")
assert(dlLogo and dlLogo.Image:match("^rbxasset://ExodusUi/ui_logo_ghost_%d+%.png$"), "logo uses the downloaded ghost PNG")
assert(table.find(downloadedUrls, "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/ghost-logo.png"), "ghost logo downloads from assets")
-- rbxassetid registrado continua tendo precedência sobre o download.
api:RegisterAsset("exodus.catalog.back", "rbxassetid://123456789")
local dlWin2 = api:CreateWindow({ Title = "Precedence", Animations = false })
local dlTab2 = dlWin2:AddTab({ Title = "Main", Icon = "exodus.catalog.back" })
local dlTab2Icon = dlTab2.NavButton:FindFirstChild("IconHolder"):FindFirstChildOfClass("ImageLabel")
assert(dlTab2Icon and dlTab2Icon.Image == "rbxassetid://123456789", "registered rbxassetid wins over the catalog download")
-- Sem imagem, não há substituto nem recuo reservado na aba.
dlTab:SetIcon("exodus.missing")
assert(not dlTab.NavButton:FindFirstChild("IconHolder"), "unknown asset leaves no icon")
game.HttpGet = function() return "<html>404</html>" end
dlTab:SetIcon("exodus.catalog.compass")
assert(not dlTab.NavButton:FindFirstChild("IconHolder"), "invalid PNG leaves no icon")
game.HttpGet = function() error("offline") end
dlTab:SetIcon("exodus.catalog.gauge")
assert(not dlTab.NavButton:FindFirstChild("IconHolder"), "offline leaves no icon")
dlTab:SetIcon("exodus.lock")
assert(find(dlTab.NavButton, "Icon").Image == dlLockImage.Image, "cached PNG works offline")
game.HttpGet = realHttpGet
local dlCard = dlSection:AddImage({ Image = "exodus.catalog.crosshair" })
assert(find(dlCard.Instance, "Icon").Image == "rbxasset://ExodusUi/ui_catalog_1_crosshair.png")
dlCard:SetValue("exodus.missing")
assert(not findOpt(dlCard.Instance, "Icon"), "invalid image clears the card")
-- Limpa as janelas do teste: o GetWindows abaixo espera só a apiWin.
dlWin:Destroy()
dlWin2:Destroy()
-- GetThemes: Exodus + tema criado.
assert(table.find(api:GetThemes(), "Exodus"), "themes list has Exodus")
api:CreateTheme("Azul", { Accent = Color3.fromRGB(0, 120, 255) })
assert(table.find(api:GetThemes(), "Azul"), "themes list has the new theme")
assert(api:SetTheme("Azul") and api:GetTheme().Name == "Azul", "set theme by name")
api:SetTheme("Exodus")
-- GetOption / GetWindows.
local apiWin = api:CreateWindow({ Title = "API", Animations = false, Visible=true })
local apiTab = apiWin:AddTab({ Title = "Main" })
local apiSection = apiTab:AddSection("S")
local apiToggle = apiSection:AddToggle("apiToggle", { Title = "T", Default = true })
assert(api:GetOption("apiToggle") == apiToggle, "GetOption returns the handle")
assert(api:GetOption("missing") == nil, "GetOption returns nil for unknown Id")
assert(api:GetOption(123) == nil, "GetOption ignores non-string Id")
local wins = api:GetWindows()
assert(#wins == 1 and wins[1] == apiWin, "GetWindows lists the window")
table.clear(wins)
assert(#api:GetWindows() == 1, "GetWindows returns a copy")
-- Validação sem quebrar: nomes e configs inválidos.
assert(api:SaveConfig(123) == false, "SaveConfig rejects a non-string name")
assert(api:LoadConfig(nil) == 0, "LoadConfig rejects a missing name")
assert(api:Notify("x") == nil, "Notify rejects a non-table config")
assert(api:CreateWindow(123) == nil, "CreateWindow rejects invalid configs")
-- MinimizeKey inválida cai para LeftControl: LeftControl alterna, X não.
local badKeyWin = api:CreateWindow({ Title = "BadKey", MinimizeKey = "x", Visible=true })
assert(badKeyWin, "CreateWindow falls back on a bad MinimizeKey")
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.LeftControl }, false)
assert(not badKeyWin.Instance.Visible, "fallback MinimizeKey hides on LeftControl")
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.LeftControl }, false)
assert(badKeyWin.Instance.Visible, "fallback MinimizeKey shows on LeftControl again")
input.InputBegan:Fire({ KeyCode = Enum.KeyCode.X }, false)
assert(badKeyWin.Instance.Visible, "other keys do not toggle the window")
badKeyWin:Destroy()
-- AddMini / AddTab / AddFooterButton / Dialog com config inválida.
assert(apiWin:AddMini(nil) == nil, "AddMini rejects a missing Id")
assert(apiWin:AddMini("Str", "x") ~= nil, "AddMini ignores a non-table config")
local strTab = apiWin:AddTab("x")
assert(strTab and strTab.Title == "x", "AddTab accepts a string title")
assert(apiWin:AddFooterButton({ Id = "dup", Title = "X", Callback = function() end }) ~= nil, "AddFooterButton adds a button")
assert(apiWin:AddFooterButton({ Id = "dup", Title = "X", Callback = function() end }) == nil, "AddFooterButton rejects a duplicate Id")
local badDialog = apiWin:Dialog("x")
assert(badDialog, "Dialog ignores a non-table config")
badDialog:Close(true)
local badButtons = apiWin:Dialog({ Title = "B", Buttons = "x" })
assert(badButtons, "Dialog ignores non-table Buttons")
badButtons:Close(true)
-- GetTab / GetTabs / IsMinimized / SetTitle / SetSubTitle / SetSize.
assert(apiWin:GetTab("Main") == apiTab, "GetTab finds by title")
assert(apiWin:GetTab("Missing") == nil, "GetTab returns nil when missing")
assert(#apiWin:GetTabs() == 2, "GetTabs lists the tabs")
assert(apiWin:IsMinimized() == false, "window starts open")
apiWin:Hide()
assert(apiWin:IsMinimized(), "Hide minimizes")
apiWin:Show()
assert(not apiWin:IsMinimized(), "Show restores")
apiWin:SetTitle("Novo")
assert(apiWin.Title == "Novo" and find(apiWin.Instance, "Title").Text == "Novo", "SetTitle updates the topbar")
apiWin:SetSubTitle("Sub")
assert(find(apiWin.Instance, "SubTitle").Text == "Sub", "SetSubTitle creates the subtitle")
apiWin:SetSubTitle("")
assert(not findOpt(apiWin.Instance, "SubTitle"), "SetSubTitle removes the subtitle")
apiWin:SetSize(UDim2.fromOffset(400, 300))
assert(apiWin.Instance.Size.X.Offset == 400 and apiWin.Instance.Size.Y.Offset == 300, "SetSize resizes the panel")
-- SetDescription e AddRateSelector sem Modes.
local apiDesc = apiSection:AddToggle("apiDesc", { Title = "D", Description = "Antes" })
apiDesc:SetDescription("Depois")
assert(find(apiDesc.Instance, "Description").Text == "Depois", "SetDescription updates the description")
assert(apiSection:AddRateSelector("badRate", { Title = "R" }) == nil, "AddRateSelector needs Modes")
local dd = apiSection:AddDropdown("apiDD", { Title = "DD", Values = { "A", "B" }, Default = "A" })
dd:SetValues({ "X", "Y" })
assert(dd.Value == "X", "SetValues resets to the first option when the current one is gone")
dd:SetValues("x")
assert(dd, "SetValues ignores a non-table list")
-- Uma só conexão de DescendantAdded por gui (otimização, seção 11).
local mergeWin = api:CreateWindow({ Title = "Merge", Animations = false })
assert(mergeWin.Gui.DescendantAdded:Count() == 1, "one DescendantAdded listener per window gui")
mergeWin:Destroy()
-- AddInfoTab: página padrão, extensível, com atualização em tempo real.
local infoTab = apiWin:AddInfoTab({
  Name = "MeuHub", Version = "2.0", About = "Sobre o meu hub.",
  Extra = function(tab) tab:AddSection("Extra"):AddLabel({ Text = "Extra" }) end,
})
assert(infoTab and infoTab.Title == "Info" and infoTab.Header == "Info", "AddInfoTab creates the Info page")
assert(infoTab._info.Version:GetValue() == "2.0", "info page shows the version")
infoTab:SetInfoVersion("2.1")
assert(infoTab._info.Version:GetValue() == "2.1", "SetInfoVersion updates live")
infoTab:SetInfoAbout("Novo texto.")
assert(infoTab._info.About:GetValue() == "Novo texto.", "SetInfoAbout updates live")
assert(find(apiWin.Instance, "Label", "Extra"), "info Extra runs")
assert(find(apiWin.Instance, "Info").Visible, "Info tab lights the topbar shortcut")
-- AddConfigTab: salvar/carregar com FileName, aparência e Extra.
local savedOk
local cfgTab = apiWin:AddConfigTab({
  FileName = "teste-api",
  OnSave = function(ok) savedOk = ok end,
  Extra = function(tab) tab:AddSection("Mais"):AddLabel({ Text = "Mais" }) end,
})
assert(cfgTab and cfgTab.Title == "Config" and cfgTab.Header == "Config", "AddConfigTab creates the Config page")
assert(find(apiWin.Instance, "Label", "Mais"), "config Extra runs")
click(find(cfgTab.Instance, "Button", "Salvar config"))
assert(savedOk == true, "config tab saves")
api:GetOption("apiToggle"):SetValue(false)
click(find(cfgTab.Instance, "Button", "Carregar config"))
assert(api:GetOption("apiToggle").Value == true, "config tab loads and applies")
-- Padrões desligáveis e Id duplicado do colorpicker não quebram.
local minimal = apiWin:AddConfigTab({ Title = "Cfg2", SaveButton = false, LoadButton = false, Appearance = false })
assert(minimal, "AddConfigTab with defaults off still creates the page")
assert(not findOpt(minimal.Instance, "Button", "Salvar config"), "SaveButton=false omits the save button")
local dupCfg = apiWin:AddConfigTab({})
assert(dupCfg, "second AddConfigTab does not crash on a duplicate colorpicker Id")
apiWin:Destroy()
api:Destroy()
assert(input.InputBegan:Count() == 0 and input.InputChanged:Count() == 0 and input.InputEnded:Count() == 0, "api windows release input listeners")
end
apiTests()
-- Rodada 5 (seções 12/14): interações repetidas, animações
-- interrompidas, expansões simultâneas, último item, textos longos,
-- filhos aninhados, conteúdo dinâmico, redimensionamento, várias
-- resoluções, mouse/toque, fechamento durante animações e
-- reinicialização. Função própria: o chunk já está perto do limite
-- de 200 registradores locais do Luau.
local function r5Tests()
local r5 = loadLibrary()
local r5win = r5:CreateWindow({ Title = "R5T", Animations = true })
local r5tab = r5win:AddTab({ Title = "Main" })
local r5section = r5tab:AddSection("S")
-- Interações repetidas: 10 alternâncias, um callback por mudança.
local reps = 0
local repToggle = r5section:AddToggle("rep", { Title = "Rep", Default = false,
  Callback = function() reps += 1 end })
for _ = 1, 10 do repToggle:SetValue(not repToggle.Value) end
assert(repToggle.Value == false and reps == 10, "repeated toggles fire every change")
-- Expansão/recolhimento repetidos no mesmo grupo.
local repGroup = r5tab:AddGroup({ Title = "RG", Collapsible = true, Collapsed = true })
for _ = 1, 5 do repGroup:SetCollapsed(false) repGroup:SetCollapsed(true) end
assert(repGroup:IsCollapsed(), "repeated group collapse ends collapsed")
-- Mini Show/Hide repetidos.
local repMini = r5win:AddMini("RepMini", { Title = "R" })
for _ = 1, 5 do repMini:Show() repMini:Hide() end
assert(not repMini.Instance.Visible, "repeated mini show/hide ends hidden")
-- Animações interrompidas: reabrir no meio do fade de saída vence;
-- recolher no meio da expansão termina recolhido.
deferTweens = true
local intWin = r5:CreateWindow({ Title = "Int", Animations = true })
intWin:Hide()
intWin:Show()
finishTweens()
assert(intWin.Instance.Visible, "reopening during the hide fade wins")
intWin:Hide()
finishTweens()
assert(not intWin.Instance.Visible, "hide completes after interruption")
local intGroup = r5tab:AddGroup({ Title = "IG", Collapsible = true, Collapsed = true })
intGroup:SetCollapsed(false)
intGroup:SetCollapsed(true)
finishTweens()
assert(intGroup:IsCollapsed(), "collapse during expand ends collapsed")
repMini:Show()
repMini:Hide()
finishTweens()
assert(not repMini.Instance.Visible, "mini hide during show ends hidden")
deferTweens = false
intWin:Destroy()
-- Expansões simultâneas: dois grupos e um filho, todos de uma vez.
local simA = r5tab:AddGroup({ Title = "SA", Collapsible = true, Collapsed = true })
local simB = r5tab:AddGroup({ Title = "SB", Collapsible = true, Collapsed = true })
local simParent = r5section:AddToggle("simParent", { Title = "SP" })
simParent:AddChildren():AddToggle("simChild", { Title = "SC" })
simA:SetCollapsed(false)
simB:SetCollapsed(false)
simParent:SetExpanded(true)
assert(not simA:IsCollapsed() and not simB:IsCollapsed() and simParent:IsExpanded(),
  "simultaneous expansions all open")
assert(find(simA.Instance, "Chevron").Rotation == 180, "group chevron rotates on simultaneous expand")
-- Filhos aninhados: neto dentro do filho, dentro do pai.
local nestParent = r5section:AddToggle("nest", { Title = "Nest" })
local nestChild = nestParent:AddChildren():AddToggle("nestChild", { Title = "NestChild" })
local nestGrand = nestChild:AddChildren():AddToggle("nestGrand", { Title = "NestGrand" })
nestParent:SetExpanded(true)
nestChild:SetExpanded(true)
assert(nestGrand.Value == false, "nested grandchild registers")
click(find(nestGrand.Instance, "Click"))
assert(nestGrand.Value == true, "nested grandchild toggles")
-- Último item: o grupo no fim da página expande e o filho aparece.
local lastGroup = r5tab:AddGroup({ Title = "LastGroup", Collapsible = true, Collapsed = true })
local lastChild = lastGroup:AddToggle("lastChild", { Title = "LastChild" })
local lastToggle = r5section:AddToggle("lastToggle", { Title = "Last" })
lastGroup:SetCollapsed(false)
assert(lastChild.Instance.Visible and lastToggle.Instance.Visible, "last items stay visible after expanding")
-- Grupo nascido expandido (sem Collapsed) no fim da pagina: o MaxSize
-- nao pode ficar travado em 0 (medido com o container vazio na
-- criacao), senao os filhos adicionados depois ficam invisiveis
-- (fechado E aberto ao mesmo tempo: chevron aberto, conteudo cortado).
local bornOpen = r5tab:AddGroup({ Title = "BornOpen", Collapsible = true })
local bornChild1 = bornOpen:AddToggle("born1", { Title = "Born1" })
local bornChild2 = bornOpen:AddToggle("born2", { Title = "Born2" })
finishTweens()
local bornContainer = bornOpen.Instance:FindFirstChild("Container")
assert(bornContainer.AutomaticSize == Enum.AutomaticSize.Y, "born-open group grows with content")
assert(bornChild1.Instance.Visible and bornChild2.Instance.Visible, "children of a group born expanded are visible")
assert(not bornOpen:IsCollapsed(), "group born expanded reports expanded")
-- Textos longos: opção de dropdown e texto de input guardam tudo.
local longText = ("Opção muito longa "):rep(4)
local longDD = r5section:AddDropdown("longDD", { Title = "LongDD", Values = { longText, "Curta" }, Default = "Curta" })
longDD:SetValue(longText)
assert(longDD.Value == longText, "long dropdown option selects")
local longInput = r5section:AddInput("longInput", { Title = "LongInput" })
local longBox = longInput.Instance:FindFirstChild("Input")
longBox.Text = ("texto longo "):rep(20)
longBox.FocusLost:Fire()
assert(longInput.Value == ("texto longo "):rep(20), "long input stores the full text")
local longToggle = r5section:AddToggle("longToggle", { Title = ("Título muito longo "):rep(8) })
assert(find(longToggle.Instance, "Title").Text == ("Título muito longo "):rep(8), "long title keeps the full text")
-- Conteúdo dinâmico: SetValue/SetTitle/SetVisible em runtime, criar e
-- destruir depois da janela aberta.
local dynToggle = r5section:AddToggle("dyn2", { Title = "Dyn2", Default = false })
dynToggle:SetValue(true)
assert(dynToggle.Value == true and find(dynToggle.Instance, "Thumb").Position.X.Scale == 1, "dynamic SetValue moves the thumb")
dynToggle:SetTitle("Dyn2 renomeado")
assert(find(dynToggle.Instance, "Title").Text == "Dyn2 renomeado", "dynamic SetTitle renames")
dynToggle:SetVisible(false)
assert(not dynToggle.Instance.Visible, "dynamic SetVisible hides")
dynToggle:SetVisible(true)
assert(dynToggle.Instance.Visible, "dynamic SetVisible shows again")
local late = r5section:AddToggle("late", { Title = "Late" })
assert(r5.Options.late == late, "component created after open registers in Options")
late:Destroy()
assert(r5.Options.late == nil, "destroyed component leaves Options")
-- Redimensionamento: SetSize (mesmo caminho do grip), com grupo
-- expandido; o grupo continua expandido depois do resize.
local rszWin = r5:CreateWindow({ Title = "Rsz", Animations = false, Visible=true })
local rszPanel = rszWin.Instance
assert(rszPanel.Size.X.Offset == 580 and rszPanel.Size.Y.Offset == 460, "window starts at the default size")
rszWin:SetSize(UDim2.fromOffset(400, 300))
assert(rszPanel.Size.X.Offset == 400 and rszPanel.Size.Y.Offset == 300, "SetSize resizes the panel")
local rszGroup = rszWin:AddTab({ Title = "Main" }):AddGroup({ Title = "G", Collapsible = true, Collapsed = true })
rszGroup:SetCollapsed(false)
rszWin:SetSize(UDim2.fromOffset(700, 500))
assert(not rszGroup:IsCollapsed() and rszPanel.Size.X.Offset == 700, "resize keeps the group expanded")
rszWin:SetSize(UDim2.fromOffset(580, 460))
-- Várias resoluções: o fit recalcula a escala quando o viewport muda.
local rszGui = rszWin.Gui
local rszScale = rszPanel:FindFirstChild("UIScale")
rszGui.AbsoluteSize = { X = 300, Y = 200 }
rszGui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(rszScale.Scale < 1, "small viewport scales the window down")
rszGui.AbsoluteSize = { X = 1200, Y = 900 }
rszGui:GetPropertyChangedSignal("AbsoluteSize"):Fire()
assert(rszScale.Scale == 1, "large viewport restores full scale")
rszWin:Destroy()
-- Mouse e toque: a title bar arrasta com toque; o grip com toque
-- também respeita o hold (igual ao mouse da rodada 4).
local touchWin = r5:CreateWindow({ Title = "Touch", AllowOffscreen = "partial", Animations = false, Visible=true })
local touchPanel = touchWin.Instance
local touchBar = touchPanel:FindFirstChild("TitleBar")
local touchActions = touchBar:FindFirstChild("HeaderActions")
touchActions.Visible = false
local touchStart = touchPanel.Position
local finger = {UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(100,100)}
beginPointer(touchBar,finger)
finger.Position=Vector2.new(200,150)
input.InputChanged:Fire(finger)
input.InputEnded:Fire(finger)
assert(touchPanel.Position.X.Offset == touchStart.X.Offset+100 and touchPanel.Position.Y.Offset == touchStart.Y.Offset+50)
touchActions.Visible=true
local touchGrip=touchWin._resizeGrip
local touchScale=touchPanel:FindFirstChildOfClass("UIScale")
local atRest=touchScale.Scale
-- Um gesto iniciado fora não ganha a borda ao atravessá-la.
local outside={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(700,500)}
input.InputBegan:Fire(outside,false)
outside.Position=Vector2.new(570,450)
touchGrip.InputBegan:Fire(outside)
input.InputChanged:Fire(outside)
assert(touchScale.Scale==atRest,"outside touch cannot claim resize")
input.InputEnded:Fire(outside)
finger.Position=Vector2.new(570,450)
beginPointer(touchGrip,finger)
finger.Position=Vector2.new(500,400)
input.InputChanged:Fire(finger)
assert(touchScale.Scale<atRest,"direct touch scales")
local heldScale=touchScale.Scale
local second={UserInputType=Enum.UserInputType.Touch,Position=Vector2.new(100,100)}
beginPointer(touchPanel:FindFirstChild("ResizeTL"),second)
second.Position=Vector2.new(300,300)
input.InputChanged:Fire(second)
input.InputEnded:Fire(second)
assert(touchScale.Scale==heldScale,"second finger cannot resize or end the first touch")
finger.Position=Vector2.new(570,450)
input.InputChanged:Fire(finger)
assert(math.abs(touchScale.Scale-atRest)<1e-6,"the original touch retains control")
input.InputEnded:Fire(finger)
touchWin:Destroy()
-- Fechar durante animações: destruir no meio da entrada e reiniciar
-- no meio da entrada terminam destruindo a janela.
deferTweens = true
local dying = r5:CreateWindow({ Title = "Dying", Animations = true, Visible=true })
local dyingPanel = dying.Instance
dying:Destroy()
finishTweens()
assert(dying._destroyed and not dyingPanel.Parent, "destroy during the entrance fade still destroys")
local restarting = r5:CreateWindow({ Title = "Restarting", Animations = true, Visible=true })
restarting:Restart()
finishTweens()
assert(restarting._destroyed, "restart during the entrance fade destroys the old window")
shared.ExodusUiSavedOptions = nil
deferTweens = false
-- Mini UIs: todas as variantes (seção 6.1/12).
local sqMini = r5win:AddMini("Sq", { Title = "Sq" })
assert(sqMini.Instance.Size.X.Offset == 48 and sqMini.Instance.Size.Y.Offset == 48, "default mini is 48x48 square")
assert(sqMini.Instance:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 12, "default mini corner is 12 (square)")
assert(sqMini:GetShape() == "square", "default mini shape is square")
local pillMini = r5win:AddMini("PillT", { Title = "P", Shape = "pill" })
assert(pillMini.Instance.Size.X.Offset == 144 and pillMini.Instance.Size.Y.Offset == 48, "pill mini is 144x48")
assert(pillMini:GetShape() == "pill", "pill shape")
pillMini:SetShape("circle")
assert(pillMini:GetShape() == "circle" and pillMini.Instance.Size.X.Offset == 48, "SetShape changes to circle")
pillMini:SetShape("square")
assert(pillMini:GetShape() == "square", "SetShape changes back to square")
local circMini = r5win:AddMini("CircT", { Title = "C", Shape = "circle", Size = 56 })
assert(circMini.Instance.Size.X.Offset == 56 and circMini.Instance.Size.Y.Offset == 56, "circle mini is Size x Size")
local panelMini = r5win:AddMini("PanelT", { Title = "Panel", Shape = "panel", Size = 64 })
assert(panelMini.Instance.Size.X.Offset == 224 and panelMini.Instance.Size.Y.Offset == 128, "panel mini is 224x128 at Size 64")
assert(panelMini.Header and panelMini.Header.Text == "Panel", "panel mini has a header")
assert(panelMini.Header.BackgroundTransparency == 1 and not panelMini.Header:FindFirstChildOfClass("UIStroke"),
  "header cannot draw past the rounded outer surface")
local headerGradient = panelMini.Instance:FindFirstChildOfClass("UIGradient")
assert(headerGradient and headerGradient.Rotation == 90 and headerGradient.Color,
  "the rounded background draws the header color")
panelMini:SetCornerRadius(24)
panelMini:SetTransparency(0.5)
assert(panelMini.Instance:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 24
  and panelMini.Header.BackgroundTransparency == 1 and panelMini.Instance.BackgroundTransparency == 0.5)
panelMini:SetInvisible(true)
assert(panelMini.Instance.BackgroundTransparency == 1 and panelMini.Header.TextTransparency == 1)
panelMini:SetInvisible(false)
local iconMini = r5win:AddMini("IconT", { Title = "I", Icon = "exodus.home" })
assert(iconMini.Button.Text == "", "icon mini shows no text")
local statesMini = r5win:AddMini("StatesT", { Title = "S", Default = "A",
  States = { { Value = "A" }, { Value = "B" }, { Value = "C" } } })
statesMini:Show()
assert(statesMini:GetState() == "A", "states mini starts at the default")
click(statesMini.Button)
assert(statesMini:GetState() == "B", "states mini cycles on click")
click(statesMini.Button)
assert(statesMini:GetState() == "C", "states mini cycles again")
local invMini = r5win:AddMini("InvT", { Title = "Inv", Invisible = true })
invMini:Show()
invMini:SetInvisible(true)
assert(invMini:IsInvisible() and invMini.Button.Interactable, "invisible mini stays clickable")
local lockMini = r5win:AddMini("LockT", { Title = "L", Locked = true })
lockMini:Show()
local lockPos = lockMini.Instance.Position
local dragPointer = { UserInputType = Enum.UserInputType.MouseButton1, Position = { X = 100, Y = 100 } }
beginPointer(lockMini.Button,dragPointer)
dragPointer.Position = { X = 150, Y = 150 }
input.InputChanged:Fire(dragPointer)
input.InputEnded:Fire(dragPointer)
assert(lockMini.Instance.Position == lockPos, "locked mini does not move")
lockMini:SetLocked(false)
beginPointer(lockMini.Button,dragPointer)
dragPointer.Position = { X = 170, Y = 170 }
input.InputChanged:Fire(dragPointer)
input.InputEnded:Fire(dragPointer)
assert(lockMini.Instance.Position ~= lockPos, "unlocked mini drags with the mouse")
r5win:Destroy()
r5:Destroy()
assert(input.InputBegan:Count() == 0 and input.InputChanged:Count() == 0 and input.InputEnded:Count() == 0,
  "r5 windows release input listeners")
end
r5Tests()
print("Runtime lifecycle/state and test-all checks passed")
