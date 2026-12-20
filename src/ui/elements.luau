--!optimize 2
-- Elementos da ExodusUi. Um nome por componente, sem aliases.
-- Todo elemento com estado tem Id (primeiro argumento) e entra em
-- ExodusUi.Options[Id]. Todo handle tem: Value, GetValue, SetValue,
-- OnChanged, SetTitle, SetVisible, SetEnabled, Destroy.
-- Erro de uso da warn e ignora a chamada, nunca quebra a janela.

local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)

local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)

local Picker = require(script.Parent.picker)
local Controls = require(script.Parent.controls)
local Layout = require(script.Parent.layout)
local Popover = require(script.Parent.popover)
local Elements = {}

local corner = Controls.corner
local stroke = Motion.outline

local function makeCard(ctx, parent, config, height)
  local theme = ctx.theme
  local inRow = parent:GetAttribute("InRow") == true
  local card = Instance.new("Frame")
  card.Name = "Card"
  card.BackgroundColor3 = ctx.noCardOutline and theme.NestedElement or theme.Element
  card.BackgroundTransparency = theme.TransparencyTable.Element or 0.1
  card.BorderSizePixel = 0
  card.AutomaticSize = Enum.AutomaticSize.Y
  if inRow then
    card.Size = UDim2.new(0.5, -4, 0, height or Spec.CARD_H)
  else
    card.Size = UDim2.new(1, 0, 0, height or Spec.CARD_H)
  end
  card.Parent = parent
  ctx = Scope.attach(ctx, card)
  ctx.motion = Motion.new(ctx.lifetime, ctx.animations)
  corner(card, theme.RadiusTable.Card or 10)
  -- Sem contorno proprio quando o contexto pede (filho de Group
  -- colapsavel ou de container de filho): o contorno do Group / do
  -- pai ja cobre o componente. O atributo marca a superficie para o
  -- Motion.feedback nao recriar o contorno no hover/clique.
  local cardStroke
  if not ctx.noCardOutline then cardStroke = stroke(card, theme.Outline) end
  if ctx.noCardOutline then card:SetAttribute("NoOutline", true) end
  local title = Instance.new("TextLabel")
  title.Name = "Title"
  title.BackgroundTransparency = 1
  title.Text = config.Title or config.Text or ""
  title.TextColor3 = Spec.textColor(title, theme.Text)
  title.Font = Enum.Font.GothamMedium
  title.TextSize = Spec.TEXT.control
  title.TextWrapped = true
  title.AutomaticSize = Enum.AutomaticSize.Y
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Position = UDim2.fromOffset(12, 6)
  title.Size = UDim2.new(1, -24, 0, 18)
  title.Parent = card
  local description = Instance.new("TextLabel")
  description.Name = "Description"
  description.BackgroundTransparency = 1
  description.Text = tostring(config.Description or "")
  description.Visible = description.Text ~= ""
  description.TextColor3 = Spec.textColor(description, theme.TextMuted)
  description.TextTransparency = theme.TransparencyTable.SecondaryText
  description.Font = Enum.Font.Gotham
  description.TextSize = Spec.TEXT.caption + 1
  description.TextWrapped = true
  description.AutomaticSize = Enum.AutomaticSize.Y
  description.TextXAlignment = Enum.TextXAlignment.Left
  description.Parent = card
  local dynamicContent
  function ctx.setDescription(text)
    description.Text = tostring(text or "")
    description.Visible = description.Text ~= ""
  end
  local function layoutText()
    local bottom = title.Position.Y.Offset + math.max(18, title.TextBounds and title.TextBounds.Y or 0)
    description.Position = UDim2.new(title.Position.X.Scale, title.Position.X.Offset, 0, bottom + 2)
    description.Size = UDim2.new(title.Size.X.Scale, title.Size.X.Offset, 0, 14)
    if description.Visible then bottom += math.max(14, description.TextBounds and description.TextBounds.Y or 0) + 2 end
    if dynamicContent then dynamicContent(bottom) end
  end
  function ctx.flowBelow(callback)
    dynamicContent = callback
    layoutText()
  end
  for _, signal in ipairs({ "AbsoluteSize", "Position", "Size", "TextBounds" }) do
    ctx.lifetime:connect(title:GetPropertyChangedSignal(signal), layoutText)
  end
  for _, signal in ipairs({ "TextBounds", "Visible" }) do
    ctx.lifetime:connect(description:GetPropertyChangedSignal(signal), layoutText)
  end
  layoutText()
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      local t = ctx.theme
      local alert = card:GetAttribute("ExodusAlert")
      card.BackgroundColor3 = alert == "warn" and t.Warning or (alert == "error" and t.Error or (alert and t.ToastInfo or (ctx.noCardOutline and t.NestedElement or t.Element)))
      card.BackgroundTransparency = card:GetAttribute("CombinedCard") and 1 or (alert and 0.85 or t.TransparencyTable.Element)
      card:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Card)
      if cardStroke then
        -- Bloqueado: contorno apagado (mais transparente), acompanhando
        -- o estado; o atributo "Locked" e setado por handle:SetLocked.
        -- Cartao combinado nao tem contorno proprio (o do wrapper
        -- cobre): nao mexer na transparencia dele aqui.
        cardStroke.Color = t.Outline
        if not card:GetAttribute("CombinedCard") then
          cardStroke.Transparency = card:GetAttribute("Locked") == true and 0.75 or 0.46
        end
      end
      title.TextColor3 = Spec.textColor(title, t.Text)
      if description then
        description.TextColor3 = Spec.textColor(description, t.TextMuted)
        description.TextTransparency = t.TransparencyTable.SecondaryText
      end
    end
  end
  return card, title, description.Visible and description or nil, ctx
end

local function fitSideControls(ctx, card, title, controls)
  card:SetAttribute("ManagesExpandTitle", true)
  local desktopWidth = title.Size.X
  local threshold = #controls == 1 and 205 or 238
  local compact, inset = false, 0
  local original = {}
  local updating = false
  for index, control in ipairs(controls) do
    original[index] = { Position = control.Position, Size = control.Size, Anchor = control.AnchorPoint }
  end
  local function refresh(bottom)
    if updating then return end
    updating = true
    for index, control in ipairs(controls) do
      local base = original[index]
      control.AnchorPoint = compact and Vector2.new(1, 0) or base.Anchor
      control.Position = compact and UDim2.new(base.Position.X.Scale, base.Position.X.Offset, 0, bottom + 6) or base.Position
      control.Size = compact and UDim2.new(base.Size.X.Scale, base.Size.X.Offset, 0, 38) or base.Size
    end
    local height = compact and bottom + 52 or math.max(Spec.CARD_H, bottom + 6)
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, height)
    updating = false
  end
  local function update()
    local width = card.AbsoluteSize.X
    compact = width > 0 and width < threshold
    inset = card:GetAttribute("ExpandInset") or 0
    local description = card:FindFirstChild("Description")
    local y = compact and 9 or (description and description.Visible and 6 or 13)
    title.Position = UDim2.fromOffset(Spec.BRANCH_INSET + inset, y)
    title.Size = compact and UDim2.new(1, -24 - inset, 0, 18)
      or UDim2.new(desktopWidth.Scale, desktopWidth.Offset - inset, 0, 18)
    title.TextTruncate = compact and Enum.TextTruncate.None or Enum.TextTruncate.AtEnd
    ctx.flowBelow(refresh)
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), update)
  ctx.lifetime:connect(card:GetAttributeChangedSignal("ExpandInset"), update)
  update()
end

-- Handle com o contrato comum. `apply(value)` atualiza o visual.
-- `destroyFn` limpa o que o elemento criou.
local function newHandle(ctx, id, kind, initial, apply, root, titleLabel)
  local handle = {}
  handle.Instance = root
  handle.Id = id
  handle.Kind = kind
  handle.Value = initial
  handle._apply = apply
  handle._lifetime = ctx.lifetime
  local listeners = {}
  local notifying = false
  function handle:Subscribe(fn)
    if type(fn) ~= "function" or self._destroyed then return function() end end
    local entry = { Callback = fn }
    listeners[#listeners + 1] = entry
    return function()
      entry.Callback = nil
      local index = table.find(listeners, entry)
      if index then table.remove(listeners, index) end
    end
  end
  handle._enabled = true
  handle._userEnabled = true
  handle._locked = false
  handle._destroyed = false
  function handle:GetValue() return self.Value end
  local function same(first, second)
    if first == second then return true end
    if type(first) ~= "table" or type(second) ~= "table" or kind ~= "Dropdown" then return false end
    if #first ~= #second then return false end
    for index, value in ipairs(first) do
      if value ~= second[index] then return false end
    end
    return true
  end
  local function emit(value, previous)
    notifying = true
    for _, listener in ipairs(table.clone(listeners)) do
      if handle._destroyed then break end
      if listener.Callback then
        local ok, problem = pcall(listener.Callback, value, previous)
        if not ok then warn("[ExodusUi] Callback de " .. tostring(id or kind) .. ": " .. tostring(problem)) end
      end
    end
    notifying = false
  end
  function handle:SetValue(value)
    if self._destroyed then return false end
    if notifying then return same(self.Value, value) end
    local ok, applied, normalized = pcall(apply, value)
    if not ok then
      warn("[ExodusUi] Valor inválido para " .. tostring(id or kind) .. ": " .. tostring(applied))
      return false
    end
    if applied == false then return false end
    if normalized ~= nil then value = normalized end
    if same(self.Value, value) then return true end
    local previous = self.Value
    self.Value = value
    emit(value, previous)
    return true
  end
  function handle:OnChanged(fn)
    self:Subscribe(fn)
    return self
  end
  function handle:SetTitle(text)
    if not self._destroyed and titleLabel then
      Motion.text(ctx.motion, titleLabel, tostring(text or ""), self._enabled and 0 or ctx.theme.TransparencyTable.Disabled)
    end
  end
  function handle:SetDescription(text)
    if not self._destroyed and ctx.setDescription then ctx.setDescription(text) end
  end
  function handle:SetVisible(visible)
    if not self._destroyed then root.Visible = visible ~= false end
  end
  function handle:_emit() if not self._destroyed and not notifying then emit(self.Value, self.Value) end end
  local badge
  local function updateControl(object)
    if object.Name == "Expand" then return end
    if object:IsA("TextBox") then object.TextEditable = handle._enabled end
    if object:IsA("GuiButton") then
      object.Selectable = handle._enabled
      object.Interactable = handle._enabled
    end
  end
  ctx.lifetime:connect(root.DescendantAdded, updateControl)
  local function updateAvailability()
    if handle._destroyed then return end
    handle._enabled = handle._userEnabled and not handle._locked
    root:SetAttribute("Blocked", not handle._enabled)
    if titleLabel then
      ctx.motion:to(titleLabel, {
        TextTransparency = handle._enabled and 0 or ctx.theme.TransparencyTable.Disabled,
      })
    end
    for _, object in ipairs(root:GetDescendants()) do updateControl(object) end
    if handle._paintInput then handle._paintInput() end
  end
  function handle:SetEnabled(enabled)
    handle._userEnabled = enabled ~= false
    updateAvailability()
  end
  local ownLock, parentLock = false, false
  function handle:IsLocked() return self._locked end
  local function updateLock()
    if handle._destroyed then return end
    local locked = ownLock or parentLock
    if handle._locked == locked then return end
    handle._locked = locked
    if locked and handle._onLock then handle._onLock() end
    if locked and not badge then
      badge = Instance.new("Frame")
      badge.Name = "Locked"
      badge.BackgroundColor3 = ctx.theme.LockedSurface
      badge.BackgroundTransparency = .78
      badge.BorderSizePixel = 0
      badge.Size = UDim2.fromScale(1, 1)
      badge.ZIndex = 4
      corner(badge, ctx.theme.RadiusTable.Card)
      local lockIcon = Instance.new("Frame")
      lockIcon.Name = "LockIcon"
      lockIcon.BackgroundTransparency = 1
      lockIcon.AnchorPoint = Vector2.new(1, 0)
      lockIcon.Position = UDim2.new(1, -5, 0, 5)
      lockIcon.Size = UDim2.fromOffset(13, 13)
      lockIcon.Parent = badge
      ctx.assets.createIcon(lockIcon, "exodus.lock")
      badge.Parent = root
      ctx.paints[1] = function() badge.BackgroundColor3 = ctx.theme.LockedSurface end
    end
    if badge then badge.Visible = locked end
    root:SetAttribute("Locked", locked)
    local surface = root:GetAttribute("CombinedCard") and root.Parent or root
    local edge = surface:FindFirstChildOfClass("UIStroke")
    if edge then edge.Transparency = locked and .72 or .46 end
    for child in pairs(handle._foldedChildren or {}) do child:_setParentLocked(locked) end
    updateAvailability()
  end
  function handle:SetLocked(locked)
    ownLock = locked == true
    updateLock()
  end
  function handle:_setParentLocked(locked)
    parentLock = locked == true
    updateLock()
  end
  function handle:Destroy()
    if self._destroyed then return end
    ctx.lifetime:destroy()
    root:Destroy()
  end
  ctx.lifetime:onDestroy(function()
    handle._destroyed = true
    ctx.lib._state:unregister(id, handle)
    table.clear(listeners)
  end)
  if ctx.registerCallback then ctx.registerCallback(handle, ctx.lifetime) end
  return handle
end

-- Registra o handle em Options; se o Id ja existe, avisa e devolve nil.
-- O chamador deve destruir o card nesse caso.
local function registerOrWarn(ctx, id, handle, card)
  if not ctx.lib._state:register(id, handle) then
    if card then
      pcall(function()
        card:Destroy()
      end)
    end
    return nil
  end
  local ok, accepted, normalized = pcall(handle._apply, handle.Value)
  if ok and accepted ~= false and normalized ~= nil then handle.Value = normalized end
  ctx.paints[#ctx.paints + 1] = function()
    if not handle._destroyed and handle.Kind ~= "Input" and handle.Kind ~= "Number" and handle.Kind ~= "Stepper" then handle._apply(handle.Value) end
  end
  return handle
end

local function connectClick(ctx, button, fn)
  if ctx.lifetime then
    ctx.lifetime:connect(button.Activated, fn)
  else
    pcall(function()
      button.Activated:Connect(fn)
    end)
  end
end

function Elements.addToggle(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -68, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -68, 0, 18) end
  -- Clique no FUNDO do card: alterna o toggle E clareia o contorno do
  -- card (sutil, na cor atual do componente). O clique no switch em si
  -- (clickArea, abaixo) alterna sem clarear o card inteiro.
  local background = Instance.new("TextButton")
  background.Name = "Background"
  background.BackgroundTransparency = 1
  background.Text = ""
  background.Size = UDim2.fromScale(1, 1)
  background.ZIndex = 1
  background:SetAttribute("FeedbackSurface", "Card")
  background.Parent = card
  local track = Instance.new("Frame")
  track.Name = "Track"
  track.BackgroundColor3 = theme.ToggleSlider
  track.BorderSizePixel = 0
  track.AnchorPoint = Vector2.new(1, 0.5)
  track.Position = UDim2.new(1, -12, 0.5, 0)
  track.Size = UDim2.fromOffset(44, 22)
  track.Parent = card
  corner(track, 999)
  local trackStroke = stroke(track)
  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BackgroundColor3 = theme.ToggleThumb
  thumb.BorderSizePixel = 0
  thumb.AnchorPoint = Vector2.new(0, 0.5)
  thumb.Position = UDim2.new(0, 3, 0.5, 0)
  thumb.Size = UDim2.fromOffset(16, 16)
  thumb.Parent = track
  corner(thumb, 999)
  stroke(thumb)
  local clickArea = Instance.new("TextButton")
  clickArea.Name = "Click"
  clickArea.BackgroundTransparency = 1
  clickArea.Text = ""
  clickArea.AnchorPoint = Vector2.new(1, 0.5)
  clickArea.Position = UDim2.new(1, 6, 0.5, 0)
  clickArea.Size = UDim2.fromOffset(54, 42)
  clickArea.ZIndex = 2
  clickArea:SetAttribute("FeedbackSurface", "Parent")
  clickArea.Parent = track
  local handle
  local function apply(value)
    local on = value == true
    ctx.motion:to(track, { BackgroundColor3 = on and theme.ToggleToggled or theme.ToggleSlider })
    ctx.motion:to(thumb, { Position = on and UDim2.new(1, -19, 0.5, 0) or UDim2.new(0, 3, 0.5, 0) })
    return true, on
  end
  handle = newHandle(ctx, id, "Toggle", config.Default == true, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  connectClick(ctx, clickArea, function()
    if handle._enabled then
      handle:SetValue(not handle.Value)
    end
  end)
  connectClick(ctx, background, function()
    if handle._enabled then
      handle:SetValue(not handle.Value)
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    trackStroke.Color = ctx.theme.Outline
    thumb.BackgroundColor3 = ctx.theme.ToggleThumb
  end
  return handle
end

function Elements.addSlider(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = math.max(min, State.clampNumber(config.Max, nil, nil, 100))
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.SLIDER_H)
  title.Size = UDim2.new(1, -104, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -104, 0, 18) end
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundTransparency = 1
  valueLabel.Text = ""
  valueLabel.TextColor3 = Spec.textColor(valueLabel, theme.Text)
  valueLabel.Font = Enum.Font.GothamMedium
  valueLabel.TextSize = 12
  valueLabel.TextXAlignment = Enum.TextXAlignment.Right
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AnchorPoint = Vector2.new(1, 0)
  valueLabel.Position = UDim2.new(1, -12, 0, 6)
  valueLabel.Size = UDim2.new(0, 80, 0, 18)
  valueLabel.Parent = card
  local handle
  local rangeMin, rangeMax = min, max
  local slider = Controls.slider(card, ctx.lifetime, ctx.motion, {
    Theme = ctx.theme,
    Position = UDim2.fromOffset(12, description and 46 or 36),
    Size = UDim2.new(1, -24, 0, 9),
    Enabled = function() return handle and handle._enabled end,
    Step = function() return step / math.max(step, rangeMax - rangeMin) end,
  })
  ctx.flowBelow(function(bottom)
    local inset = card:GetAttribute("ExpandInset") or 0
    slider.Rail.Position = UDim2.fromOffset(12 + inset, bottom + 13)
    slider.Rail.Size = UDim2.new(1, -24 - inset, 0, 9)
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, bottom + 42)
  end)
  local function formatValue(value)
    return tostring(value) .. (config.Suffix or "")
  end
  local function apply(value)
    local number = State.clampNumber(value, rangeMin, rangeMax, rangeMin)
    number = State.snapStep(number, step, rangeMin)
    number = State.clampNumber(number, rangeMin, rangeMax, rangeMin)
    local fraction = rangeMax > rangeMin and (number - rangeMin) / (rangeMax - rangeMin) or 0
    slider:SetValue(fraction)
    valueLabel.Text = formatValue(number)
    return true, number
  end
  handle = newHandle(ctx, id, "Slider", State.clampNumber(config.Default, min, max, min), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  function handle:SetRange(newMin, newMax)
    rangeMin = State.clampNumber(newMin, nil, nil, rangeMin)
    rangeMax = math.max(rangeMin, State.clampNumber(newMax, nil, nil, rangeMax))
    handle:SetValue(handle.Value)
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  slider:OnChanged(function(fraction)
    handle:SetValue(rangeMin + fraction * (rangeMax - rangeMin))
  end)
  ctx.paints[1] = function()
    valueLabel.TextColor3 = Spec.textColor(valueLabel, ctx.theme.Text)
    slider:Paint()
  end
  return handle
end

function Elements.addInput(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  local box = Instance.new("TextBox")
  box.Name = "Input"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = config.Default or ""
  box.PlaceholderText = config.Placeholder or "Digite aqui"
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.InputPlaceholder
  box.Font = Enum.Font.Gotham
  box.TextSize = 12
  box.TextXAlignment = Enum.TextXAlignment.Left
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -12, 0.5, 0)
  box.Size = UDim2.new(0.45, 0, 0, 28)
  box.ClearTextOnFocus = false
  box.Parent = card
  box.Size = UDim2.new(.45, 0, 0, 36)
  Controls.field(box, ctx.theme)
  fitSideControls(ctx, card, title, { box })
  local handle
  local function apply(value)
    box.Text = tostring(value or "")
    return true, box.Text
  end
  handle = newHandle(ctx, id, "Input", config.Default or "", apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  ctx.lifetime:connect(box.FocusLost, function(enterPressed)
    if handle._enabled then
      handle:SetValue(box.Text)
    else box.Text = tostring(handle.Value) end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    box.BackgroundColor3 = ctx.theme.Input
    box.TextColor3 = Spec.textColor(box, ctx.theme.InputText)
    box.PlaceholderColor3 = ctx.theme.TextMuted
  end
  return handle
end

function Elements.addNumber(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local min = config.Min ~= nil and State.clampNumber(config.Min, nil, nil, 0) or nil
  local max = config.Max ~= nil and State.clampNumber(config.Max, min, nil, min or 100) or nil
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -114, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -114, 0, 18) end
  local box = Instance.new("TextBox")
  box.Name = "Number"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = tostring(config.Default or 0)
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.Font = Enum.Font.Gotham
  box.TextSize = 12
  box.TextXAlignment = Enum.TextXAlignment.Right
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -12, 0.5, 0)
  box.Size = UDim2.new(0, 90, 0, 28)
  box.ClearTextOnFocus = false
  box.Parent = card
  box.Size = UDim2.fromOffset(90, 36)
  Controls.field(box, ctx.theme)
  if not config._Stepper then fitSideControls(ctx, card, title, { box }) end
  local handle
  local function apply(value)
    local number = State.clampNumber(value, min, max, config.Default or 0)
    number = State.snapStep(number, step, min)
    number = State.clampNumber(number, min, max, 0)
    Motion.text(ctx.motion, box, tostring(number), 0)
    return true, number
  end
  handle = newHandle(ctx, id, "Number", State.clampNumber(config.Default, min, max, 0), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  ctx.lifetime:connect(box.FocusLost, function()
    if handle._enabled then
      local number = tonumber(box.Text)
      if number == nil then
        warn("[ExodusUi] Number '" .. id .. "': valor invalido, ignorado.")
        box.Text = tostring(handle.Value)
      else
        handle:SetValue(number)
      end
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    box.BackgroundColor3 = ctx.theme.Input
    box.TextColor3 = Spec.textColor(box, ctx.theme.InputText)
  end
  return handle, ctx, title, box
end

function Elements.addDropdown(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local values = config.Values or {}
  local multi = config.Multi == true
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  local button = Instance.new("TextButton")
  button.Name = "Dropdown"
  button.BackgroundColor3 = theme.DropdownFrame
  button.BorderSizePixel = 0
  button.Text = ""
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0.5, 0, 0, 28)
  button.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 36)
  button.Parent = card
  fitSideControls(ctx, card, title, { button })
  corner(button, theme.RadiusTable.Control or 8)
  local buttonLabel = Instance.new("TextLabel")
  buttonLabel.Name = "Label"
  buttonLabel.BackgroundTransparency = 1
  buttonLabel.Text = ""
  buttonLabel.TextColor3 = Spec.textColor(buttonLabel, theme.DropdownOptionText)
  buttonLabel.Font = Enum.Font.Gotham
  buttonLabel.TextSize = 12
  buttonLabel.TextXAlignment = Enum.TextXAlignment.Left
  buttonLabel.Position = UDim2.fromOffset(10, 0)
  buttonLabel.Size = UDim2.new(1, -40, 1, 0)
  buttonLabel.Parent = button
  local chevronHolder = Instance.new("Frame")
  chevronHolder.Name = "Chevron"
  chevronHolder.BackgroundTransparency = 1
  chevronHolder.AnchorPoint = Vector2.new(1, 0.5)
  chevronHolder.Position = UDim2.new(1, -8, 0.5, 0)
  chevronHolder.Size = UDim2.fromOffset(16, 16)
  chevronHolder.Parent = button
  ctx.assets.createIcon(chevronHolder, "exodus.chevron")
  buttonLabel.TextTruncate = Enum.TextTruncate.AtEnd
  local choices = State.choices(values)
  if not choices then
    warn("[ExodusUi] Dropdown requer uma lista de textos, números ou booleanos.")
    ctx.lifetime:destroy()
    card:Destroy()
    return nil
  end

  local popup
  local options = {}
  local function paintOptions(value)
    for option, item in pairs(options) do
      local selected = (multi and table.find(value, option) ~= nil) or option == value
      ctx.motion:to(item.Button, { BackgroundColor3 = selected and theme.DropdownSelected or theme.DropdownOption })
    end
  end
  local function apply(value)
    if multi then
      if type(value) ~= "table" then return false end
      local selected, labels = {}, {}
      for _, option in ipairs(choices) do
        if table.find(value, option) then
          selected[#selected + 1] = option
          labels[#labels + 1] = tostring(option)
        end
      end
      value = table.freeze(selected)
      buttonLabel.Text = table.concat(labels, ", ")
    else
      if not table.find(choices, value) and (value ~= nil or #choices > 0) then return false end
      buttonLabel.Text = value == nil and "" or tostring(value)
    end
    paintOptions(value)
    return true, value
  end
  local default = config.Default
  if multi then
    default = type(default) == "table" and default or {}
  elseif not table.find(choices, default) then
    default = choices[1]
  end
  local handle = newHandle(ctx, id, "Dropdown", default, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  handle:OnChanged(config.Callback)

  local function close()
    if popup then popup.Close() end
  end
  handle._onLock = close
  handle._paintInput = function() if not handle._enabled then close() end end

  local function syncOptions()
    if not popup then return end
    for value, item in pairs(options) do
      if not table.find(choices, value) then
        options[value] = nil
        item.Life:destroy()
        item.Button:Destroy()
      end
    end
    for index, value in ipairs(choices) do
      local item = options[value]
      if not item then
        local choice = Instance.new("TextButton")
        choice.Name = "Option"
        choice.Text = tostring(value)
        choice.Font = Enum.Font.Gotham
        choice.TextSize = Spec.TEXT.body
        choice.TextColor3 = theme.DropdownOptionText
        choice.TextXAlignment = Enum.TextXAlignment.Left
        choice.TextTruncate = Enum.TextTruncate.AtEnd
        choice.BackgroundColor3 = theme.DropdownOption
        choice.BorderSizePixel = 0
        choice.Size = UDim2.new(1, 0, 0, Spec.HIT)
        corner(choice, theme.RadiusTable.Control)
        Layout.padding(choice, 10, 0)
        choice.Parent = popup.Body
        item = { Button = choice, Life = popup.Life:child() }
        options[value] = item
        Motion.feedback(choice, Motion.new(item.Life, ctx.animations), theme)
        item.Life:connect(choice.Activated, function()
          if not popup or not handle._enabled or not ctx.overlay.canInteract(ctx.dialog) then return end
          if multi then
            local selected = table.clone(handle.Value)
            local at = table.find(selected, value)
            if at then table.remove(selected, at) else selected[#selected + 1] = value end
            handle:SetValue(selected)
          else
            handle:SetValue(value)
            close()
          end
        end)
      end
      item.Button.LayoutOrder = index
    end
    paintOptions(handle.Value)
    popup:SetCount(#choices)
  end

  function handle:SetValues(nextValues)
    local nextChoices = State.choices(nextValues or {})
    if self._destroyed or not nextChoices then return false end
    choices = nextChoices
    if multi or table.find(choices, self.Value) then self:SetValue(self.Value)
    else self:SetValue(choices[1]) end
    syncOptions()
    return true
  end

  connectClick(ctx, button, function()
    if popup then
      close()
      return
    end
    if not handle._enabled or #choices == 0 or not ctx.overlay.canInteract(ctx.dialog) then return end
    popup = Popover.open(ctx, button, function()
      popup = nil
      table.clear(options)
      ctx.motion:to(chevronHolder, { Rotation = 0 })
    end)
    ctx.motion:to(chevronHolder, { Rotation = 180 })
    syncOptions()
  end)
  ctx.paints[1] = function()
    button.BackgroundColor3 = theme.DropdownFrame
    buttonLabel.TextColor3 = Spec.textColor(buttonLabel, theme.DropdownOptionText)
    if popup then popup.Root.BackgroundColor3 = theme.DropdownHolder end
  end
  return handle
end

local function addSegments(owner, parent, id, config, withNumber)
  local theme = owner.theme
  local choices = State.choices(config.Values or {})
  if not choices then return nil end
  local card, title, _, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  local row = Instance.new("ScrollingFrame")
  row.Name = "Segments"
  row.BorderSizePixel = 0
  row.BackgroundColor3 = theme.SelectionTrack
  row.ScrollBarThickness = 2
  row.ScrollBarImageColor3 = theme.Scrollbar
  row.ScrollingDirection = Enum.ScrollingDirection.X
  row.Size = UDim2.new(1, withNumber and -104 or -24, 0, Spec.HIT)
  corner(row, theme.RadiusTable.Control)
  stroke(row, theme.Outline)
  row.Parent = card

  local strip = Instance.new("Frame")
  strip.BackgroundTransparency = 1
  strip.Size = UDim2.fromScale(1, 1)
  strip.Parent = row
  local indicator = Instance.new("Frame")
  indicator.Name = "Selection"
  indicator.BorderSizePixel = 0
  indicator.BackgroundColor3 = theme.SelectionThumb
  corner(indicator, theme.RadiusTable.Control)
  indicator.Parent = strip

  local valueInput
  local flowBottom
  local function layout(bottom)
    flowBottom = bottom
    local inset = card:GetAttribute("ExpandInset") or 0
    local width = card.AbsoluteSize.X
    local reserved = withNumber and 84 or 0
    local indexWidth = math.max(Spec.HIT, math.floor((width - 28 - inset - reserved) / math.max(#choices, 1)))
    local contentWidth = math.max(1, indexWidth * #choices)
    row.Position = UDim2.fromOffset(12 + inset, bottom + 8)
    row.Size = UDim2.new(1, -24 - inset - reserved, 0, Spec.HIT)
    strip.Size = UDim2.new(0, contentWidth, 1, 0)
    row.CanvasSize = UDim2.fromOffset(contentWidth, 0)
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, bottom + Spec.HIT + 18)
    if valueInput then valueInput.Position = UDim2.new(1, -12, 0, bottom + 8) end
    return indexWidth
  end
  ctx.flowBelow(layout)

  local buttons = {}
  local function apply(value)
    local index = table.find(choices, value)
    if not index and (#choices ~= 0 or value ~= nil) then return false end
    local cell = layout(flowBottom)
    indicator.Visible = index ~= nil
    if index then
      ctx.motion:to(indicator, {
        Position = UDim2.fromOffset((index - 1) * cell + 3, 3),
        Size = UDim2.new(0, cell - 6, 1, -8),
        BackgroundColor3 = (config.Colors or {})[value] or theme.SelectorColors[value] or theme.SelectionThumb,
      })
    end
    for i, option in ipairs(choices) do
      local item = buttons[option]
      if item then
        item.Button.Size = UDim2.new(0, cell - 6, 1, -8)
        item.Button.Position = UDim2.fromOffset((i - 1) * cell + 3, 3)
        item.Button.TextColor3 = Spec.textColor(item.Button, i == index and theme.Text or theme.TextMuted)
      end
    end
    return true, value
  end

  local initial = config.Default
  if not table.find(choices, initial) then initial = choices[1] end
  local handle = newHandle(ctx, id, withNumber and "RateSelector" or "Segmented", initial, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end

  local function sync()
    for value, item in pairs(buttons) do
      if not table.find(choices, value) then
        buttons[value] = nil
        item.Life:destroy()
        item.Button:Destroy()
      end
    end
    for _, option in ipairs(choices) do
      local item = buttons[option]
      if not item then
        local button = Instance.new("TextButton")
        button.Name = "Segment"
        button.BackgroundTransparency = 1
        button.BorderSizePixel = 0
        button.TextTruncate = Enum.TextTruncate.AtEnd
        button.Font = Enum.Font.GothamMedium
        button.TextSize = Spec.TEXT.body
        button.ZIndex = 2
        button:SetAttribute("FeedbackSurface", "None")
        button.Parent = strip
        item = { Button = button, Life = ctx.lifetime:child() }
        buttons[option] = item
        item.Life:connect(button.Activated, function()
          if handle._enabled and ctx.overlay.canInteract(ctx.dialog) then handle:SetValue(option) end
        end)
      end
      item.Button.Text = tostring((config.Labels or {})[option] or option)
    end
    apply(handle.Value)
  end
  local function setChoices(nextChoices)
    if handle._destroyed or not nextChoices then return false end
    choices = nextChoices
    if not table.find(choices, handle.Value) then handle:SetValue(choices[1]) end
    sync()
    return true
  end
  if not withNumber then
    function handle:SetValues(values) return setChoices(State.choices(values)) end
  end
  handle:OnChanged(config.Callback)
  ctx.paints[1] = function() row.BackgroundColor3 = theme.SelectionTrack end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), function() apply(handle.Value) end)
  ctx.lifetime:connect(card:GetAttributeChangedSignal("ExpandInset"), function() apply(handle.Value) end)
  sync()

  return handle, ctx, setChoices, function(box)
    valueInput = box
    layout(flowBottom)
  end
end

function Elements.addSegmented(ctx, parent, id, config)
  return (addSegments(ctx, parent, id, config or {}, false))
end

function Elements.addRateSelector(ctx, parent, id, config)
  config = config or {}
  local function parse(definitions)
    if type(definitions) ~= "table" then return nil end
    local modes, values, labels, colors = {}, {}, {}, {}
    for _, mode in ipairs(definitions) do
      if type(mode) ~= "table" or type(mode.Value) ~= "string" or mode.Value == "" or modes[mode.Value] then return nil end
      modes[mode.Value] = table.clone(mode)
      values[#values + 1] = mode.Value
      labels[mode.Value] = mode.Label
      colors[mode.Value] = mode.Color
    end
    if #values == 0 then return nil end
    return modes, values, labels, colors
  end

  local modes, values, labels, colors = parse(config.Modes)
  if not modes then return nil end
  local properties = table.clone(config)
  properties.Values, properties.Labels, properties.Colors = values, labels, colors
  local handle, scoped, setChoices, putBox = addSegments(ctx, parent, id, properties, true)
  if not handle then return nil end
  local box = Instance.new("TextBox")
  box.Name = "ValueInput"
  box.BorderSizePixel = 0
  box.AnchorPoint = Vector2.new(1, 0)
  box.Size = UDim2.fromOffset(74, Spec.HIT)
  Controls.field(box, ctx.theme)
  box.Parent = handle.Instance
  putBox(box)

  local function optionFor(mode)
    local option = mode and ctx.lib.Options[mode.Option]
    return option and type(option.Value) == "number" and option or nil
  end
  local function refresh()
    local mode = modes[handle.Value]
    local option = optionFor(mode)
    box.TextEditable = handle._enabled and option ~= nil and not mode.ReadOnly
    box.Text = option and tostring(option:GetValue()) or (mode and tostring(mode.Label or mode.Value) or "")
  end
  handle._paintInput = refresh
  handle:OnChanged(refresh)
  local subscriptions
  local function rebind()
    if subscriptions then subscriptions:destroy() end
    subscriptions = scoped.lifetime:child()
    for _, mode in pairs(modes) do
      local option = optionFor(mode)
      if option then subscriptions:add(option:Subscribe(refresh)) end
    end
    refresh()
  end
  function handle:SetModes(nextModes)
    if self._destroyed then return false end
    local index, ordered, nextLabels, nextColors = parse(nextModes)
    if not index then return false end
    modes, properties.Labels, properties.Colors = index, nextLabels, nextColors
    setChoices(ordered)
    rebind()
    return true
  end
  scoped.lifetime:connect(box.FocusLost, function()
    local mode = modes[handle.Value]
    local option = optionFor(mode)
    if handle._enabled and option and not mode.ReadOnly then
      local value = State.clampNumber(box.Text, mode.Min, mode.Max, nil)
      if value ~= nil then option:SetValue(value) end
    end
    refresh()
  end)
  rebind()
  return handle
end

function Elements.addRate(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local max = math.floor(State.clampNumber(config.Max, 1, 20, 5))
  local card, title, _, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  card:SetAttribute("ManagesExpandTitle", true)
  local row = Instance.new("Frame")
  row.Name = "Stars"
  row.BackgroundTransparency = 1
  row.Parent = card

  local stars, icons = {}, {}
  local function apply(value)
    local number = math.round(State.clampNumber(value, 0, max, 0))
    for index, star in ipairs(stars) do
      local selected = index <= number
      ctx.assets.tint(icons[index], selected and theme.Accent or theme.TextMuted)
      ctx.motion:to(star, { BackgroundTransparency = selected and .12 or 1 })
    end
    return true, number
  end
  local handle = newHandle(ctx, id, "Rate", State.clampNumber(config.Default, 0, max, 0), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  for index = 1, max do
    local star = Instance.new("TextButton")
    star.Name = "Star"
    star.BackgroundTransparency = 1
    star.BackgroundColor3 = theme.SelectionTrack
    star.BorderSizePixel = 0
    star.Text = ""
    corner(star, 6)
    icons[index] = ctx.assets.createIcon(star, "exodus.star", { Size = UDim2.fromOffset(18, 18) })
    star:SetAttribute("FeedbackSurface", "None")
    star.Parent = row
    stars[index] = star
    connectClick(ctx, star, function()
      if handle._enabled then handle:SetValue(index) end
    end)
  end

  local gap, inset = 3, Spec.BRANCH_INSET
  local arranging = false
  local function arrange(textBottom)
    if arranging then return end
    arranging = true
    local width = card.AbsoluteSize.X
    local ancestor = card.Parent
    while ancestor and ancestor:IsA("GuiObject") do
      local scale = ancestor:FindFirstChildOfClass("UIScale")
      if scale and scale.Scale > 0 then width /= scale.Scale end
      ancestor = ancestor.Parent
    end
    if width <= 0 then width = Spec.PANEL_W - Spec.TAB_WIDTH end
    local reserve = card:GetAttribute("ExpandInset") or 0
    local usable = math.max(1, width - 2 * inset - reserve)
    local cell = State.inputMode() == "touch" and 38 or 28
    local total = max * (cell + gap) - gap
    local single = usable - total >= 110 + inset
    local limit = math.min(max, math.max(1, math.floor((usable + gap) / (cell + gap))))
    local rows = math.ceil(max / limit)
    local height = rows * cell + (rows - 1) * gap
    local textWidth = single and -(total + 3 * inset + reserve) or -(2 * inset + reserve)
    title.Position = UDim2.fromOffset(inset + reserve, inset)
    title.Size = UDim2.new(1, textWidth, 0, 18)
    row.AnchorPoint = single and Vector2.new(1, 0) or Vector2.zero
    row.Position = single and UDim2.new(1, -inset, 0, inset) or UDim2.fromOffset(inset + reserve, textBottom + gap + 3)
    row.Size = UDim2.fromOffset(math.min(usable, limit * (cell + gap) - gap), height)
    local cardHeight = single and math.max(cell + inset, textBottom) or (textBottom + gap + 3 + height)
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, cardHeight + inset)
    for index, star in ipairs(stars) do
      star.Size = UDim2.fromOffset(math.min(usable, cell), cell)
      star.Position = UDim2.fromOffset((index - 1) % limit * (cell + gap), math.floor((index - 1) / limit) * (cell + gap))
    end
    arranging = false
  end
  local lastBottom
  ctx.flowBelow(function(bottom)
    lastBottom = bottom
    arrange(bottom)
  end)
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), function() arrange(lastBottom) end)
  ctx.lifetime:connect(card:GetAttributeChangedSignal("ExpandInset"), function() arrange(lastBottom) end)
  apply(handle.Value)
  handle:OnChanged(config.Callback)
  return handle
end

function Elements.addColorpicker(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local defaultColor = config.Default or Color3.fromRGB(233,240,255)
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -68, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -68, 0, 18) end
  local swatch = Instance.new("TextButton")
  swatch.Name = "Swatch"
  swatch.BackgroundColor3 = defaultColor
  swatch.BorderSizePixel = 0
  swatch.Text = ""
  swatch.AnchorPoint = Vector2.new(1, 0.5)
  swatch.Position = UDim2.new(1, -12, 0.5, 0)
  swatch.Size = UDim2.fromOffset(44, 24)
  swatch.Parent = card
  corner(swatch, theme.RadiusTable.Control)
  stroke(swatch)
  local transparency = State.clampNumber(config.Transparency, 0, 1, 0)
  local handle
  local function isColor3(value)
    if typeof(value) == "Color3" then
      return true
    end
    -- Duck-typing: Color3 tem R, G e B numericos.
    return type(value) == "table"
      and type(value.R) == "number"
      and type(value.G) == "number"
      and type(value.B) == "number"
  end
  local function apply(value)
    if not isColor3(value) then
      warn("[ExodusUi] Colorpicker '" .. id .. "': precisa de um Color3.")
      return false
    end
    swatch.BackgroundColor3 = value
    return true
  end
  handle = newHandle(ctx, id, "Colorpicker", defaultColor, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  local setValue = handle.SetValue
  function handle:SetValue(value, nextTransparency)
    if self._destroyed or not isColor3(value) then return false end
    local oldTransparency = transparency
    if nextTransparency ~= nil then
      nextTransparency = State.clampNumber(nextTransparency, 0, 1, nil)
      if nextTransparency == nil then return false end
      transparency = nextTransparency
      swatch.BackgroundTransparency = transparency
    end
    local previous = self.Value
    local accepted = setValue(self, value)
    if accepted and previous == self.Value and oldTransparency ~= transparency then self:_emit() end
    return accepted
  end
  function handle:SetTransparency(value) return self:SetValue(self.Value, value) end
  function handle:GetTransparency() return transparency end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  handle:SetTransparency(transparency)
  local trigger = Instance.new("TextButton")
  trigger.Name = "OpenColor"
  trigger.Text = ""
  trigger.BackgroundTransparency = 1
  trigger.Size = UDim2.fromScale(1,1)
  trigger:SetAttribute("FeedbackSurface", "Card")
  trigger.Parent = card
  swatch.Selectable = false
  swatch.Interactable = false
  local function open()
    if handle._enabled and ctx.overlay.canInteract(ctx.dialog) then Picker.open(ctx,handle,title.Text) end
  end
  connectClick(ctx, trigger, open)
  return handle
end

function Elements.addKeybind(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local mode = config.Mode or "Toggle"
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -134, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -134, 0, 18) end
  local button = Instance.new("TextButton")
  button.Name = "Keybind"
  button.BackgroundColor3 = theme.Keybind
  button.BorderSizePixel = 0
  button.Text = ""
  button.TextColor3 = Spec.textColor(button, theme.Text)
  button.Font = Enum.Font.Gotham
  button.TextSize = 12
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 110, 0, 28)
  button.Size = UDim2.new(button.Size.X.Scale, button.Size.X.Offset, 0, 36)
  button.Parent = card
  fitSideControls(ctx, card, title, { button })
  corner(button, theme.RadiusTable.Control or 8)
  local handle
  local capturing = false
  local held = false
  local function keyName(keyCode)
    if typeof(keyCode) == "EnumItem" then
      return keyCode.Name
    end
    return "Unknown"
  end
  local function apply(value)
    if type(value) == "string" then
      local ok, key = pcall(function() return Enum.KeyCode[value] end)
      if not ok then return false end
      value = key
    end
    if typeof(value) ~= "EnumItem" or value.EnumType ~= Enum.KeyCode then return false end
    Motion.text(ctx.motion, button, keyName(value), 0)
    return true, value
  end
  handle = newHandle(ctx, id, "Keybind", config.Default or Enum.KeyCode.Unknown, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  function handle:GetState()
    return held
  end
  -- Segurado: o botao fica com a cor de ativo enquanto a tecla esta
  -- pressionada (modo Hold) ou ativada (modo Toggle).
  local function paintHeld()
    ctx.motion:to(button, { BackgroundColor3 = held and ctx.theme.ToggleToggled or ctx.theme.Keybind })
  end
  apply(handle.Value)
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    ctx.lifetime:connect(uis.InputBegan, function(input, gameProcessed)
      if not handle._enabled or handle._destroyed or not ctx.overlay.canInteract(ctx.dialog) then return end
      if capturing and input.KeyCode == Enum.KeyCode.Escape then
        capturing = false
        apply(handle.Value)
        return
      end
      if State.isBlocked() then return end
      if gameProcessed then
        return
      end
      if capturing then
        if input.UserInputType == Enum.UserInputType.Keyboard then
          capturing = false
          handle:SetValue(input.KeyCode)
        end
        return
      end
      if input.KeyCode == handle.Value and handle.Value ~= Enum.KeyCode.Unknown then
        if mode == "Hold" then
          held = true
        elseif mode == "Toggle" then
          held = not held
        end
        paintHeld()
        if type(config.Callback) == "function" then
          pcall(config.Callback, held)
        end
      end
    end)
    ctx.lifetime:connect(uis.InputEnded, function(input)
      if handle._enabled and mode == "Hold" and held and input.KeyCode == handle.Value then
        held = false
        paintHeld()
        if type(config.Callback) == "function" then pcall(config.Callback, false) end
      end
    end)
  end
  connectClick(ctx, button, function()
    if handle._enabled then
      capturing = not capturing
      Motion.text(ctx.motion, button, capturing and "..." or keyName(handle.Value), 0)
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = held and ctx.theme.ToggleToggled or ctx.theme.Keybind
    button.TextColor3 = Spec.textColor(button, ctx.theme.Text)
  end
  return handle
end

function Elements.addReadout(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  -- Campo compacto, do tamanho do conteudo: sem retangulo gigante vazio.
  -- Mas com teto: no maximo metade da largura do cartao, senao um valor
  -- longo cobre o titulo e sai do cartao. Acima do teto, trunca com "...".
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundColor3 = theme.Readout
  valueLabel.BackgroundTransparency = theme.TransparencyTable.Readout or 0.2
  valueLabel.BorderSizePixel = 0
  valueLabel.Text = tostring(config.Default or "")
  valueLabel.TextColor3 = Spec.textColor(valueLabel, theme.Text)
  valueLabel.Font = Enum.Font.Gotham
  valueLabel.TextSize = 12
  valueLabel.TextXAlignment = Enum.TextXAlignment.Center
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AutomaticSize = Enum.AutomaticSize.X
  valueLabel.AnchorPoint = Vector2.new(1, 0.5)
  valueLabel.Position = UDim2.new(1, -12, 0.5, 0)
  valueLabel.Size = UDim2.new(0, 0, 0, 28)
  valueLabel.Parent = card
  local valueCap = Instance.new("UISizeConstraint")
  valueCap.MaxSize = Vector2.new(200, 28)
  valueCap.Parent = valueLabel
  local function capValue()
    local cardWidth = card.AbsoluteSize.X
    if cardWidth <= 0 then cardWidth = 400 end
    valueCap.MaxSize = Vector2.new(math.max(60, cardWidth * 0.5), 28)
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), capValue)
  capValue()
  local valuePadding = Instance.new("UIPadding")
  valuePadding.PaddingLeft = UDim.new(0, 12)
  valuePadding.PaddingRight = UDim.new(0, 12)
  valuePadding.Parent = valueLabel
  corner(valueLabel, theme.RadiusTable.Control)
  stroke(valueLabel)
  local handle
  local function apply(value)
    Motion.text(ctx.motion, valueLabel, tostring(value or ""), 0)
    return true, valueLabel.Text
  end
  handle = newHandle(ctx, id, "Readout", config.Default or "", apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  ctx.paints[#ctx.paints + 1] = function()
    valueLabel.BackgroundColor3 = ctx.theme.Readout
    valueLabel.TextColor3 = Spec.textColor(valueLabel, ctx.theme.Text)
  end
  return handle
end

function Elements.addProgressBar(owner, parent, id, config)
  config = config or {}
  local theme = owner.theme
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = State.clampNumber(config.Max, min, nil, math.max(min, 100))
  local card, title, _, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  local bar = Instance.new("Frame")
  bar.Name = "Bar"
  bar.BackgroundColor3 = theme.SliderRail
  bar.BorderSizePixel = 0
  bar.Position = UDim2.new(0, 12, 0, 30)
  bar.Size = UDim2.new(1, -24, 0, 8)
  bar.Parent = card
  corner(bar, 999)
  stroke(bar)
  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BackgroundColor3 = theme.ProgressFill
  fill.BorderSizePixel = 0
  fill.Size = UDim2.new(0, 0, 1, 0)
  fill.Parent = bar
  corner(fill, 999)
  stroke(fill)
  local handle
  local function apply(value)
    local number = State.clampNumber(value, min, max, min)
    local fraction = max > min and (number - min) / (max - min) or 0
    ctx.motion:to(fill, { Size = UDim2.new(fraction, 0, 1, 0) })
    return true, number
  end
  handle = newHandle(ctx, id, "ProgressBar", State.clampNumber(config.Default, min, max, min), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  apply(handle.Value)
  ctx.paints[#ctx.paints + 1] = function()
    bar.BackgroundColor3 = ctx.theme.SliderRail
    fill.BackgroundColor3 = ctx.theme.ProgressFill
  end
  return handle
end

function Elements.addButton(owner, parent, config)
  config = config or {}
  local theme = owner.theme
  if type(config.Callback) ~= "function" then
    warn("[ExodusUi] AddButton precisa de um Callback.")
    return nil
  end
  local card, title, description, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -134, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -134, 0, 14) end
  local button = Instance.new("TextButton")
  button.Name = "Button"
  button.BackgroundColor3 = theme.HeaderButton
  button.BorderSizePixel = 0
  button.Text = config.Title or "Button"
  button:SetAttribute("FeedbackSurface", "Card")
  button.TextTransparency = 1
  button.BackgroundTransparency = 1
  button.Size = UDim2.fromScale(1,1)
  button.Parent = card
  title.Size = UDim2.new(1,-60,0,18)
  if description then description.Size = UDim2.new(1,-60,0,14) end
  local actionIcon = Instance.new("Frame")
  actionIcon.Name = "ActionIcon"
  actionIcon.AnchorPoint = Vector2.new(1,.5)
  actionIcon.Position = UDim2.new(1,-14,.5,0)
  actionIcon.Size = UDim2.fromOffset(16,16)
  actionIcon.BackgroundTransparency = 1
  actionIcon.Parent = card
  ctx.assets.createIcon(actionIcon,config.Icon or "exodus.chevron")
  if not config.Icon then actionIcon.Rotation = -90 end
  local callback = config.Callback
  local handle = newHandle(ctx, nil, "Button", nil, function() return false end, card, title)
  function handle:SetCallback(fn)
    if type(fn) ~= "function" or self._destroyed then return false end
    callback = fn
    return true
  end
  function handle:SetIcon(icon)
    if self._destroyed then return false end
    for _, child in ipairs(actionIcon:GetChildren()) do child:Destroy() end
    ctx.assets.createIcon(actionIcon, icon or "exodus.chevron")
    actionIcon.Rotation = icon and 0 or -90
    return true
  end
  connectClick(ctx, button, function()
    if handle._enabled and ctx.overlay.canInteract(ctx.dialog) then callback() end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = ctx.theme.HeaderButton
    button.TextColor3 = Spec.textColor(button, ctx.theme.Text)
  end
  return handle
end

function Elements.addLabel(ctx, parent, config)
  config = config or {}
  local theme = ctx.theme
  local label = Instance.new("TextLabel")
  label.Name = "Label"
  label.BackgroundTransparency = 1
  label.Text = config.Text or ""
  label.TextColor3 = Spec.textColor(label, theme.TextMuted)
  label.TextTransparency = theme.TransparencyTable.SecondaryText
  label.Font = Enum.Font.Gotham
  label.TextSize = 12
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextWrapped = true
  label.AutomaticSize = Enum.AutomaticSize.Y
  label.Size = UDim2.new(1, 0, 0, 18)
  label.Parent = parent
  ctx = Scope.attach(ctx, label)
  ctx.paints[1] = function()
    label.TextColor3 = Spec.textColor(label, ctx.theme.TextMuted)
    label.TextTransparency = ctx.theme.TransparencyTable.SecondaryText
  end
  ctx.motion = Motion.new(ctx.lifetime, ctx.animations)
  local function apply(value)
    local text = tostring(value or "")
    Motion.text(ctx.motion, label, text, theme.TransparencyTable.SecondaryText)
    return true, text
  end
  local handle = newHandle(ctx, nil, "Label", label.Text, apply, label)
  handle.SetTitle = handle.SetValue
  return handle
end

local function addContent(owner, parent, config, kind)
  config = config or {}
  local theme = owner.theme
  local card, title, _, ctx = makeCard(owner, parent, config, Spec.CARD_H)
  card:SetAttribute("ManagesExpandContent", true)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.Parent = card
  local icon = Instance.new("Frame")
  icon.Name = "IconHolder"
  icon.BackgroundTransparency = 1
  icon.AnchorPoint = Vector2.new(1, 0)
  icon.Position = UDim2.new(1, -12, 0, 8)
  icon.Size = UDim2.fromOffset(18, 18)
  icon.Parent = card

  if kind == "Alert" then
    local level = config.Type or "info"
    card:SetAttribute("ExodusAlert", level)
    card.BackgroundColor3 = level == "warn" and theme.Warning or (level == "error" and theme.Error or theme.ToastInfo)
    card.BackgroundTransparency = .85
  end
  local function paint()
    body.TextColor3 = Spec.textColor(body, theme.TextMuted)
    body.TextTransparency = theme.TransparencyTable.BodyText
  end
  ctx.paints[1] = paint
  paint()

  local function flow(bottom)
    local inset = card:GetAttribute("ExpandInset") or 0
    body.Position = UDim2.fromOffset(12 + inset, bottom + 6)
    body.Size = UDim2.new(1, -(24 + inset), 0, 14)
    local measured = body.TextBounds and body.TextBounds.Y or 0
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, bottom + 15 + math.max(14, measured))
  end
  local lastBottom
  ctx.flowBelow(function(bottom)
    lastBottom = bottom
    flow(bottom)
  end)
  ctx.lifetime:connect(body:GetPropertyChangedSignal("TextBounds"), function() flow(lastBottom) end)
  local function apply(value)
    local text = tostring(value or "")
    Motion.text(ctx.motion, body, text, theme.TransparencyTable.BodyText)
    return true, text
  end
  local handle = newHandle(ctx, nil, kind, body.Text, apply, card, title)
  function handle:SetIcon(name)
    if self._destroyed or (name ~= nil and type(name) ~= "string") then return false end
    for _, child in ipairs(icon:GetChildren()) do child:Destroy() end
    icon.Visible = name ~= nil
    local inset = card:GetAttribute("ExpandInset") or 0
    title.Size = UDim2.new(1, -(24 + inset + (name and 24 or 0)), 0, 18)
    if name then ctx.assets.createIcon(icon, name) end
    return true
  end
  handle:SetIcon(config.Icon)
  return handle
end

function Elements.addParagraph(ctx, parent, config) return addContent(ctx, parent, config, "Paragraph") end
function Elements.addDisplay(ctx, parent, config) return addContent(ctx, parent, config, "Display") end
function Elements.addAlert(ctx, parent, config) return addContent(ctx, parent, config, "Alert") end

function Elements.addDivider(ctx, parent)
  local theme = ctx.theme
  local line = Instance.new("Frame")
  line.Name = "Divider"
  line.BackgroundColor3 = theme.Divider
  line.BackgroundTransparency = theme.TransparencyTable.Divider or 0.35
  line.BorderSizePixel = 0
  line.Size = UDim2.new(1, 0, 0, 1)
  line.Parent = parent
  ctx = Scope.attach(ctx, line)
  ctx.paints[1] = function()
    line.BackgroundColor3 = ctx.theme.Divider
    line.BackgroundTransparency = line:FindFirstChild("Expand") and 1 or ctx.theme.TransparencyTable.Divider
  end
  local handle = {}
  handle.Instance = line
  handle.Kind = "Divider"
  handle.Value = nil
  function handle:GetValue()
    return nil
  end
  function handle:SetValue(_value)
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(_text)
  end
  function handle:SetVisible(visible)
    line.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      line:Destroy()
    end)
  end
  return handle
end

-- Compact boolean control with the same Options contract as Toggle.
function Elements.addCheckbox(ctx, parent, id, config)
  local handle = Elements.addToggle(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Checkbox"
  local track = handle.Instance:FindFirstChild("Track")
  track.Size = UDim2.fromOffset(22, 22)
  track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, ctx.theme.RadiusTable.Control)
  track:FindFirstChild("Thumb").Visible = false
  local mark = ctx.assets.createIcon(track, "exodus.check", {
    Size = UDim2.fromOffset(15, 15), ImageColor3 = ctx.theme.Checkmark,
  })
  mark.Name = "Checkmark"
  mark.Visible = handle.Value
  local scoped = Scope.attach(ctx, handle.Instance)
  scoped.paints[1] = function() ctx.assets.tint(mark, ctx.theme.Checkmark) end
  local motion = Motion.new(scoped.lifetime, ctx.animations)
  handle:OnChanged(function(value) Motion.reveal(motion, mark, value) end)
  return handle
end

-- Exibe uma imagem (asset registrado ou rbxassetid://...) dentro de um
-- card, com titulo opcional. Sem estado: nao entra em ExodusUi.Options.
function Elements.addImage(owner, parent, config)
  config = config or {}
  local size = config.Size
  if typeof(size) ~= "UDim2" then size = UDim2.fromOffset(120, 120) end
  local height = Spec.CARD_H + size.Y.Offset
  local card, title, description, ctx = makeCard(owner, parent, config, height)
  local holder = Instance.new("Frame")
  holder.Name = "Image"
  holder.BackgroundTransparency = 1
  holder.BorderSizePixel = 0
  holder.AnchorPoint = Vector2.new(0.5, 0)
  holder.Position = UDim2.new(0.5, 0, 0, description and 44 or 30)
  holder.Size = size
  holder.Parent = card
  local function applyImage(value)
    if value ~= nil and type(value) ~= "string" then return false end
    for _, child in ipairs(holder:GetChildren()) do child:Destroy() end
    if value and value ~= "" then
      ctx.assets.createIcon(holder, value, { Animate = config.Animate ~= false and ctx.animations })
    end
    return true, value or ""
  end
  local textBottom = 0
  local function imageSize()
    local mediaHeight = math.max(1, size.Y.Offset + size.Y.Scale * ctx.gui.AbsoluteSize.Y)
    holder.Size = UDim2.new(size.X.Scale, size.X.Offset, 0, mediaHeight)
    holder.Position = UDim2.new(.5, 0, 0, textBottom + 8)
    card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, textBottom + mediaHeight + 16)
  end
  ctx.flowBelow(function(bottom)
    textBottom = bottom
    imageSize()
  end)
  ctx.lifetime:connect(ctx.gui:GetPropertyChangedSignal("AbsoluteSize"), imageSize)
  local widthLimit = Instance.new("UISizeConstraint")
  widthLimit.Parent = holder
  local function constrain()
    widthLimit.MaxSize = Vector2.new(math.max(1, card.AbsoluteSize.X - 24), math.huge)
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), constrain)
  constrain()
  applyImage(config.Image)
  local handle = newHandle(ctx, nil, "Image", config.Image or "", applyImage, card, title)
  handle.SetImage = handle.SetValue
  handle.SetIcon = handle.SetValue
  return handle
end

-- Espaco vazio, para dar respiro no layout sem gambiarra de Label.
function Elements.addSpacer(ctx, parent, config)
  config = config or {}
  local height = State.clampNumber(config.Height, 0, 400, 12)
  local space = Instance.new("Frame")
  space.Name = "Spacer"
  space.BackgroundTransparency = 1
  space.BorderSizePixel = 0
  space.Size = UDim2.new(1, 0, 0, height)
  space.Parent = parent
  ctx = Scope.attach(ctx, space)
  local handle = {}
  handle.Instance = space
  handle.Kind = "Spacer"
  handle.Value = height
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = State.clampNumber(value, 0, 400, handle.Value)
    space.Size = UDim2.new(1, 0, 0, handle.Value)
  end
  function handle:SetHeight(value)
    handle:SetValue(value)
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(_text)
  end
  function handle:SetVisible(visible)
    space.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      space:Destroy()
    end)
  end
  return handle
end

-- Number entry plus deterministic +/- steps; no per-frame repeat loop.
function Elements.addStepper(ctx, parent, id, config)
  config = table.clone(config or {})
  config._Stepper = true
  local handle, scoped, title, box = Elements.addNumber(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Stepper"
  local card = handle.Instance
  -- Respiro de 8px entre os botoes e o campo: menos (-138..-110),
  -- campo (-102..-48), mais (-40..-12).
  box.Position = UDim2.new(1, -48, 0.5, 0)
  box.Size = UDim2.fromOffset(54, 36)
  box.TextXAlignment = Enum.TextXAlignment.Center
  card:FindFirstChild("Title").Size = UDim2.new(1, -156, 0, 18)
  local positionControls = { box }
  local step = State.clampNumber(config.Step, 0.001, nil, 1)
  for index, delta in ipairs({ -step, step }) do
    local button = Instance.new("TextButton")
    button.Name = index == 1 and "Decrease" or "Increase"
    button.Text = ""
    button.TextSize = 16
    button.TextColor3 = Spec.textColor(button, ctx.theme.Text)
    button.BackgroundColor3 = ctx.theme.HeaderButton
    button.BorderSizePixel = 0
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, index == 1 and -110 or -12, 0.5, 0)
    button.Size = UDim2.fromOffset(28, 36)
    ctx.assets.createIcon(button, index == 1 and "exodus.minimize" or "exodus.plus", { Size = UDim2.fromOffset(14, 14) })
    button.Parent = card
    positionControls[#positionControls + 1] = button
    corner(button, ctx.theme.RadiusTable.Control)
    connectClick(scoped, button, function()
      if handle._enabled then handle:SetValue(handle.Value + delta) end
    end)
    scoped.paints[1] = function()
      button.TextColor3 = Spec.textColor(button, ctx.theme.Text)
      button.BackgroundColor3 = ctx.theme.HeaderButton
    end
  end
  fitSideControls(scoped, card, title, positionControls)
  return handle
end

return Elements
