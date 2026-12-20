--!optimize 2
-- Elementos da ExodusUi. Um nome por componente, sem aliases.
-- Todo elemento com estado tem Id (primeiro argumento) e entra em
-- ExodusUi.Options[Id]. Todo handle tem: Value, GetValue, SetValue,
-- OnChanged, SetTitle, SetVisible, SetEnabled, Destroy.
-- Erro de uso da warn e ignora a chamada, nunca quebra a janela.

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)

local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)

local Elements = {}

local function currentTheme()
  return Theme.current
end

local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end

local function stroke(parent, color)
  local s = Instance.new("UIStroke")
  s.Color = color or Theme.borderColor(currentTheme().Element)
  s.Thickness = 1
  s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  s.Parent = parent
  return s
end

-- Card base de um elemento: titulo + descricao opcional.
local function makeCard(ctx, parent, config, height)
  local theme = currentTheme()
  local inRow = false
  pcall(function()
    inRow = parent:GetAttribute("InRow") == true
  end)
  local card = Instance.new("Frame")
  card.Name = "Card"
  card.BackgroundColor3 = theme.Element
  card.BackgroundTransparency = theme.TransparencyTable.Element or 0.1
  card.BorderSizePixel = 0
  card.AutomaticSize = Enum.AutomaticSize.Y
  if inRow then
    card.Size = UDim2.new(0.5, -4, 0, height or 44)
  else
    card.Size = UDim2.new(1, 0, 0, height or 44)
  end
  card.Parent = parent
  ctx = Scope.attach(ctx, card)
  ctx.motion = Motion.new(ctx.lifetime, ctx.animations)
  corner(card, theme.RadiusTable.Card or 10)
  local cardStroke = stroke(card)
  local function focus(on)
    ctx.motion:to(cardStroke, {
      Color = Theme.borderColor(currentTheme().Element, false, on and 1 or 0),
    }, 0.12)
  end
  ctx.lifetime:connect(card.MouseEnter, function() focus(true) end)
  ctx.lifetime:connect(card.MouseLeave, function() focus(false) end)
  local title = Instance.new("TextLabel")
  title.Name = "Title"
  title.BackgroundTransparency = 1
  title.Text = config.Title or config.Text or ""
  title.TextColor3 = theme.Text
  title.Font = Enum.Font.GothamSemibold
  title.TextSize = 13
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Position = UDim2.fromOffset(12, 6)
  title.Size = UDim2.new(1, -24, 0, 18)
  title.Parent = card
  local description
  if config.Description then
    description = Instance.new("TextLabel")
    description.Name = "Description"
    description.BackgroundTransparency = 1
    description.Text = config.Description
    description.TextColor3 = theme.Text
    description.TextTransparency = theme.TransparencyTable.SecondaryText or 0.4
    description.Font = Enum.Font.Gotham
    description.TextSize = 11
    description.TextXAlignment = Enum.TextXAlignment.Left
    description.Position = UDim2.fromOffset(12, 24)
    description.Size = UDim2.new(1, -24, 0, 14)
    description.Parent = card
  end
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      local t = currentTheme()
      local alert = card:GetAttribute("ExodusAlert")
      card.BackgroundColor3 = alert == "warn" and t.Warning or (alert == "error" and t.Error or (alert and t.ToastInfo or t.Element))
      card.BackgroundTransparency = alert and 0.85 or t.TransparencyTable.Element
      card:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Card)
      cardStroke.Color = Theme.borderColor(t.Element)
      title.TextColor3 = t.Text
      if description then
        description.TextColor3 = t.Text
      end
      if ctx.font then
        Spec.applyFont(title, ctx.font, "label")
        if description then
          Spec.applyFont(description, ctx.font, "body")
        end
      end
    end
  end
  return card, title, description, ctx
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
  handle._callbacks = {}
  handle._enabled = true
  handle._destroyed = false
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    if handle._destroyed then
      return
    end
    local ok, applied, normalized = pcall(apply, value)
    if not ok then
      return
    end
    if applied == false then
      return
    end
    if normalized ~= nil then value = normalized end
    if handle.Value == value then return end
    handle.Value = value
    for _, callback in ipairs(handle._callbacks) do
      pcall(callback, value)
    end
  end
  function handle:OnChanged(fn)
    if type(fn) == "function" then
      handle._callbacks[#handle._callbacks + 1] = fn
    end
    return handle
  end
  function handle:SetTitle(text)
    if titleLabel then
      titleLabel.Text = text or ""
    end
  end
  function handle:SetVisible(visible)
    if root then
      root.Visible = visible ~= false
    end
  end
  function handle:SetEnabled(enabled)
    handle._enabled = enabled ~= false
    if titleLabel then titleLabel.TextTransparency = handle._enabled and 0 or currentTheme().TransparencyTable.Disabled end
    if root then
      pcall(function()
        root.Active = handle._enabled
        for _, object in ipairs(root:GetDescendants()) do
          if object:IsA("TextBox") then object.TextEditable = handle._enabled end
          if object:IsA("GuiButton") then object.Selectable = handle._enabled end
        end
      end)
    end
  end
  function handle:Destroy()
    if handle._destroyed then
      return
    end
    handle._destroyed = true
    State.unregister(id, handle)
    table.clear(handle._callbacks)
    ctx.lifetime:destroy()
    pcall(function()
      if root then
        root:Destroy()
      end
    end)
  end
  ctx.lifetime:onDestroy(function()
    handle._destroyed = true
    State.unregister(id, handle)
    table.clear(handle._callbacks)
  end)
  if ctx and ctx.registerCallback then
    ctx.registerCallback(handle)
  end
  return handle
end

-- Registra o handle em Options; se o Id ja existe, avisa e devolve nil.
-- O chamador deve destruir o card nesse caso.
local function registerOrWarn(ctx, id, handle, card)
  if not State.register(id, handle) then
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
    if not handle._destroyed then handle._apply(handle.Value) end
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

-- Slider arrastavel reutilizado (Slider, Colorpicker, Rate usa botoes).
local function bindDrag(ctx, area, onFraction)
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if not okUis or not uis then
    return
  end
  local dragging = false
  local pointer
  local function update(input)
    local pos = area.AbsolutePosition
    local size = area.AbsoluteSize
    if size.X <= 0 then
      return
    end
    local fraction = math.clamp((input.Position.X - pos.X) / size.X, 0, 1)
    onFraction(fraction)
  end
  ctx.lifetime:connect(area.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
      if dragging then return end
      dragging = true
      pointer = input
      update(input)
    end
  end)
  ctx.lifetime:connect(uis.InputChanged, function(input)
    if dragging and (input == pointer or (pointer.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseMovement)) then
      update(input)
    end
  end)
  ctx.lifetime:connect(uis.InputEnded, function(input)
    if input == pointer then
      dragging = false
      pointer = nil
    end
  end)
end

function Elements.addToggle(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(1, -68, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -68, 0, 18) end
  local track = Instance.new("Frame")
  track.Name = "Track"
  track.BackgroundColor3 = theme.ToggleSlider
  track.BorderSizePixel = 0
  track.AnchorPoint = Vector2.new(1, 0.5)
  track.Position = UDim2.new(1, -12, 0.5, 0)
  track.Size = UDim2.fromOffset(44, 22)
  track.Parent = card
  corner(track, 999)
  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BackgroundColor3 = theme.ToggleThumb
  thumb.BorderSizePixel = 0
  thumb.AnchorPoint = Vector2.new(0, 0.5)
  thumb.Position = UDim2.new(0, 3, 0.5, 0)
  thumb.Size = UDim2.fromOffset(16, 16)
  thumb.Parent = track
  corner(thumb, 999)
  local clickArea = Instance.new("TextButton")
  clickArea.Name = "Click"
  clickArea.BackgroundTransparency = 1
  clickArea.Text = ""
  clickArea.Size = UDim2.fromScale(1, 1)
  clickArea.Parent = card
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
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      apply(handle.Value)
    end
  end
  ctx.paints[#ctx.paints + 1] = function()
    thumb.BackgroundColor3 = currentTheme().ToggleThumb
  end
  return handle
end

function Elements.addSlider(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = math.max(min, State.clampNumber(config.Max, nil, nil, 100))
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config, 60)
  title.Size = UDim2.new(1, -104, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -104, 0, 18) end
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundTransparency = 1
  valueLabel.Text = ""
  valueLabel.TextColor3 = theme.Text
  valueLabel.Font = Enum.Font.GothamSemibold
  valueLabel.TextSize = 12
  valueLabel.TextXAlignment = Enum.TextXAlignment.Right
  valueLabel.AnchorPoint = Vector2.new(1, 0)
  valueLabel.Position = UDim2.new(1, -12, 0, 6)
  valueLabel.Size = UDim2.new(0, 80, 0, 18)
  valueLabel.Parent = card
  local rail = Instance.new("Frame")
  rail.Active = true
  rail.Name = "Rail"
  rail.BackgroundColor3 = theme.SliderRail
  rail.BorderSizePixel = 0
  rail.Position = UDim2.new(0, 12, 0, 34)
  rail.Size = UDim2.new(1, -24, 0, 6)
  rail.Parent = card
  corner(rail, 999)
  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BackgroundColor3 = theme.SliderFill
  fill.BorderSizePixel = 0
  fill.Size = UDim2.new(0, 0, 1, 0)
  fill.Parent = rail
  corner(fill, 999)
  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BackgroundColor3 = theme.SliderThumb
  thumb.BorderSizePixel = 0
  thumb.AnchorPoint = Vector2.new(0.5, 0.5)
  thumb.Position = UDim2.new(0, 0, 0.5, 0)
  thumb.Size = UDim2.fromOffset(14, 14)
  thumb.Parent = rail
  corner(thumb, 999)
  local handle
  local rangeMin, rangeMax = min, max
  local function formatValue(value)
    return tostring(value) .. (config.Suffix or "")
  end
  local function apply(value)
    local number = State.clampNumber(value, rangeMin, rangeMax, rangeMin)
    number = State.snapStep(number, step, rangeMin)
    number = State.clampNumber(number, rangeMin, rangeMax, rangeMin)
    local fraction = rangeMax > rangeMin and (number - rangeMin) / (rangeMax - rangeMin) or 0
    fill.Size = UDim2.new(fraction, 0, 1, 0)
    thumb.Position = UDim2.new(fraction, 0, 0.5, 0)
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
  bindDrag(ctx, rail, function(fraction)
    if handle._enabled then
      handle:SetValue(rangeMin + fraction * (rangeMax - rangeMin))
    end
  end)
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      apply(handle.Value)
    end
  end
  ctx.paints[#ctx.paints + 1] = function()
    valueLabel.TextColor3 = currentTheme().Text
    rail.BackgroundColor3 = currentTheme().SliderRail
    fill.BackgroundColor3 = currentTheme().SliderFill
    thumb.BackgroundColor3 = currentTheme().SliderThumb
  end
  return handle
end

function Elements.addInput(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  local box = Instance.new("TextBox")
  box.Name = "Input"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = config.Default or ""
  box.PlaceholderText = config.Placeholder or ""
  box.TextColor3 = theme.InputText
  box.PlaceholderColor3 = theme.InputPlaceholder
  box.Font = Enum.Font.Gotham
  box.TextSize = 12
  box.TextXAlignment = Enum.TextXAlignment.Left
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -12, 0.5, 0)
  box.Size = UDim2.new(0.45, 0, 0, 28)
  box.ClearTextOnFocus = false
  box.Parent = card
  corner(box, theme.RadiusTable.Control or 8)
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
    box.BackgroundColor3 = currentTheme().Input
    box.TextColor3 = currentTheme().InputText
    box.PlaceholderColor3 = currentTheme().InputPlaceholder
  end
  return handle
end

function Elements.addNumber(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local min = config.Min ~= nil and State.clampNumber(config.Min, nil, nil, 0) or nil
  local max = config.Max ~= nil and State.clampNumber(config.Max, min, nil, min or 100) or nil
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(1, -114, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -114, 0, 18) end
  local box = Instance.new("TextBox")
  box.Name = "Number"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = tostring(config.Default or 0)
  box.TextColor3 = theme.InputText
  box.Font = Enum.Font.Gotham
  box.TextSize = 12
  box.TextXAlignment = Enum.TextXAlignment.Right
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -12, 0.5, 0)
  box.Size = UDim2.new(0, 90, 0, 28)
  box.ClearTextOnFocus = false
  box.Parent = card
  corner(box, theme.RadiusTable.Control or 8)
  local handle
  local function apply(value)
    local number = State.clampNumber(value, min, max, config.Default or 0)
    number = State.snapStep(number, step, min)
    number = State.clampNumber(number, min, max, 0)
    box.Text = tostring(number)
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
    box.BackgroundColor3 = currentTheme().Input
    box.TextColor3 = currentTheme().InputText
  end
  return handle
end

function Elements.addDropdown(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local values = config.Values or {}
  local multi = config.Multi == true
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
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
  button.Parent = card
  corner(button, theme.RadiusTable.Control or 8)
  local buttonLabel = Instance.new("TextLabel")
  buttonLabel.Name = "Label"
  buttonLabel.BackgroundTransparency = 1
  buttonLabel.Text = ""
  buttonLabel.TextColor3 = theme.DropdownOptionText
  buttonLabel.Font = Enum.Font.Gotham
  buttonLabel.TextSize = 12
  buttonLabel.TextXAlignment = Enum.TextXAlignment.Left
  buttonLabel.Position = UDim2.fromOffset(8, 0)
  buttonLabel.Size = UDim2.new(1, -28, 1, 0)
  buttonLabel.Parent = button
  local chevronHolder = Instance.new("Frame")
  chevronHolder.Name = "Chevron"
  chevronHolder.BackgroundTransparency = 1
  chevronHolder.AnchorPoint = Vector2.new(1, 0.5)
  chevronHolder.Position = UDim2.new(1, -8, 0.5, 0)
  chevronHolder.Size = UDim2.fromOffset(16, 16)
  chevronHolder.Parent = button
  Assets.createIcon(chevronHolder, "exodus.chevron")
  local list = Instance.new("ScrollingFrame")
  list.Name = "Options"
  list.BackgroundColor3 = theme.DropdownHolder
  list.BorderSizePixel = 0
  list.Visible = false
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.ScrollBarThickness = Spec.SCROLLBAR
  list.Position = UDim2.fromOffset(8, 44)
  list.Size = UDim2.new(1, -16, 0, math.min(180, #values * 30 + 8))
  list.ZIndex = 10
  list.Parent = card
  corner(list, theme.RadiusTable.Control or 8)
  local listLayout = Instance.new("UIListLayout")
  listLayout.SortOrder = Enum.SortOrder.LayoutOrder
  listLayout.Padding = UDim.new(0, 2)
  listLayout.Parent = list
  local padding = Instance.new("UIPadding")
  padding.PaddingTop = UDim.new(0, 4)
  padding.PaddingBottom = UDim.new(0, 4)
  padding.PaddingLeft = UDim.new(0, 4)
  padding.PaddingRight = UDim.new(0, 4)
  padding.Parent = list
  local handle
  local currentValues = {}
  for _, value in ipairs(values) do
    currentValues[#currentValues + 1] = value
  end
  local function displayText(value)
    if multi then
      if type(value) == "table" then
        local labels = {}
        for _, item in ipairs(value) do labels[#labels + 1] = tostring(item) end
        return table.concat(labels, ", ")
      end
      return tostring(value or "")
    end
    return tostring(value or "")
  end
  local listLifetime
  local function rebuildList()
    if listLifetime then listLifetime:destroy() end
    listLifetime = ctx.lifetime:child()
    list.Size = UDim2.new(1, -16, 0, math.min(180, #currentValues * 30 + 8))
    local listCtx = table.clone(ctx)
    listCtx.lifetime = listLifetime
    for _, child in ipairs(list:GetChildren()) do
      if child:IsA("TextButton") then
        child:Destroy()
      end
    end
    for _, option in ipairs(currentValues) do
      local optionButton = Instance.new("TextButton")
      optionButton.Name = "Option"
      optionButton.BackgroundColor3 = theme.DropdownOption
      optionButton.BorderSizePixel = 0
      optionButton.Text = tostring(option)
      optionButton.TextColor3 = theme.DropdownOptionText
      optionButton.Font = Enum.Font.Gotham
      optionButton.TextSize = 12
      optionButton.TextXAlignment = Enum.TextXAlignment.Left
      optionButton.Size = UDim2.new(1, 0, 0, 28)
      optionButton.Parent = list
      corner(optionButton, 6)
      connectClick(listCtx, optionButton, function()
        if not handle._enabled then
          return
        end
        if multi then
          local selected = {}
          if type(handle.Value) == "table" then
            for _, item in ipairs(handle.Value) do
              selected[#selected + 1] = item
            end
          end
          local foundAt
          for index, item in ipairs(selected) do
            if item == option then
              foundAt = index
            end
          end
          if foundAt then
            table.remove(selected, foundAt)
          else
            selected[#selected + 1] = option
          end
          handle:SetValue(selected)
        else
          handle:SetValue(option)
          list.Visible = false
        end
      end)
    end
  end
  local function apply(value)
    if multi then
      if type(value) ~= "table" then return false end
      local selected = {}
      for _, option in ipairs(value) do
        if table.find(currentValues, option) and not table.find(selected, option) then
          selected[#selected + 1] = option
        end
      end
      value = selected
    else
      local known = false
      for _, option in ipairs(currentValues) do
        if option == value then
          known = true
        end
      end
      if not known and #currentValues > 0 then
        warn("[ExodusUi] Dropdown '" .. id .. "': valor fora da lista, ignorado.")
        return false
      end
    end
    buttonLabel.Text = displayText(value)
    return true, value
  end
  local defaultValue = config.Default
  if multi then
    defaultValue = type(defaultValue) == "table" and defaultValue or {}
  elseif defaultValue == nil then
    defaultValue = currentValues[1]
  end
  handle = newHandle(ctx, id, "Dropdown", defaultValue, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  function handle:SetValues(newValues)
    currentValues = {}
    for _, value in ipairs(newValues or {}) do
      currentValues[#currentValues + 1] = value
    end
    rebuildList()
    if multi then handle:SetValue(handle.Value) end
    if not multi then
      local stillValid = false
      for _, option in ipairs(currentValues) do
        if option == handle.Value then
          stillValid = true
        end
      end
      if not stillValid then
        handle:SetValue(currentValues[1])
      end
    end
  end
  rebuildList()
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  connectClick(ctx, button, function()
    if handle._enabled then
      list.Visible = not list.Visible
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = currentTheme().DropdownFrame
    buttonLabel.TextColor3 = currentTheme().DropdownOptionText
    list.BackgroundColor3 = currentTheme().DropdownHolder
  end
  return handle
end

function Elements.addSegmented(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local values = config.Values or {}
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  local row = Instance.new("Frame")
  row.Name = "Segments"
  row.BackgroundTransparency = 1
  row.AnchorPoint = Vector2.new(1, 0.5)
  row.Position = UDim2.new(1, -12, 0.5, 0)
  row.Size = UDim2.new(0.5, 0, 0, 28)
  row.Parent = card
  local layout = Instance.new("UIListLayout")
  layout.FillDirection = Enum.FillDirection.Horizontal
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, 4)
  layout.Parent = row
  local buttons = {}
  local handle
  local function apply(value)
    local known = false
    for _, option in ipairs(values) do
      if option == value then
        known = true
      end
    end
    if not known and #values > 0 then
      warn("[ExodusUi] Segmented '" .. id .. "': valor fora da lista, ignorado.")
      return false
    end
    for option, button in pairs(buttons) do
      button.BackgroundColor3 = option == value and theme.DropdownSelected or theme.DropdownOption
    end
    return true
  end
  handle = newHandle(ctx, id, "Segmented", config.Default or values[1], apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  for _, option in ipairs(values) do
    local button = Instance.new("TextButton")
    button.Name = "Segment"
    button.BackgroundColor3 = theme.DropdownOption
    button.BorderSizePixel = 0
    button.Text = tostring(option)
    button.TextColor3 = theme.DropdownOptionText
    button.Font = Enum.Font.Gotham
    button.TextSize = 12
    button.Size = UDim2.new(1 / math.max(#values, 1), -4, 1, 0)
    button.Parent = row
    corner(button, 6)
    buttons[option] = button
    connectClick(ctx, button, function()
      if handle._enabled then
        handle:SetValue(option)
      end
    end)
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  return handle
end

function Elements.addRate(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local max = math.floor(State.clampNumber(config.Max, 1, 20, 5))
  local card, title, description, ctx = makeCard(ctx, parent, config, 64)
  local row = Instance.new("Frame")
  row.Name = "Stars"
  row.BackgroundTransparency = 1
  row.Position = UDim2.fromOffset(12, 28)
  row.Size = UDim2.new(1, -24, 0, 28)
  row.Parent = card
  local layout = Instance.new("UIListLayout")
  layout.FillDirection = Enum.FillDirection.Horizontal
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, 4)
  layout.Parent = row
  local stars = {}
  local handle
  local function apply(value)
    local number = State.clampNumber(value, 0, max, 0)
    for index, star in ipairs(stars) do
      star.Text = index <= number and "★" or "☆"
      star.TextColor3 = index <= number and theme.Accent or theme.Text
    end
    return true, number
  end
  handle = newHandle(ctx, id, "Rate", State.clampNumber(config.Default, 0, max, 0), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  for index = 1, max do
    local star = Instance.new("TextButton")
    star.Name = "Star"
    star.BackgroundTransparency = 1
    star.Text = "☆"
    star.TextColor3 = theme.Text
    star.Font = Enum.Font.Gotham
    star.TextSize = 20
    star.Size = UDim2.fromOffset(28, 28)
    star.Parent = row
    stars[index] = star
    connectClick(ctx, star, function()
      if handle._enabled then
        handle:SetValue(index)
      end
    end)
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  return handle
end

function Elements.addColorpicker(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local defaultColor = config.Default or Color3.new(1, 1, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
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
  corner(swatch, 6)
  stroke(swatch)
  local transparency = config.Transparency or 0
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
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  function handle:SetTransparency(value)
    local number = tonumber(value)
    if number then
      transparency = math.clamp(number, 0, 1)
      swatch.BackgroundTransparency = transparency
    end
  end
  function handle:GetTransparency()
    return transparency
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  handle:SetTransparency(transparency)
  -- Editor simples: 3 sliders RGB num popup dentro do card.
  local editor = Instance.new("Frame")
  editor.Name = "Editor"
  editor.BackgroundColor3 = theme.DropdownHolder
  editor.BorderSizePixel = 0
  editor.Visible = false
  editor.AutomaticSize = Enum.AutomaticSize.Y
  editor.Position = UDim2.fromOffset(8, 44)
  editor.Size = UDim2.new(1, -16, 0, 0)
  editor.ZIndex = 10
  editor.Parent = card
  corner(editor, 8)
  local editorLayout = Instance.new("UIListLayout")
  editorLayout.SortOrder = Enum.SortOrder.LayoutOrder
  editorLayout.Padding = UDim.new(0, 6)
  editorLayout.Parent = editor
  local editorPadding = Instance.new("UIPadding")
  editorPadding.PaddingTop = UDim.new(0, 8)
  editorPadding.PaddingBottom = UDim.new(0, 8)
  editorPadding.PaddingLeft = UDim.new(0, 8)
  editorPadding.PaddingRight = UDim.new(0, 8)
  editorPadding.Parent = editor
  local channels = { "R", "G", "B" }
  for channelIndex, channel in ipairs(channels) do
    local channelRow = Instance.new("Frame")
    channelRow.Name = channel
    channelRow.BackgroundTransparency = 1
    channelRow.Size = UDim2.new(1, 0, 0, 20)
    channelRow.Parent = editor
    local channelLabel = Instance.new("TextLabel")
    channelLabel.BackgroundTransparency = 1
    channelLabel.Text = channel
    channelLabel.TextColor3 = theme.Text
    channelLabel.Font = Enum.Font.GothamSemibold
    channelLabel.TextSize = 12
    channelLabel.Size = UDim2.fromOffset(16, 20)
    channelLabel.Parent = channelRow
    local channelRail = Instance.new("Frame")
    channelRail.Active = true
    channelRail.BackgroundColor3 = theme.SliderRail
    channelRail.BorderSizePixel = 0
    channelRail.AnchorPoint = Vector2.new(0, 0.5)
    channelRail.Position = UDim2.new(0, 20, 0.5, 0)
    channelRail.Size = UDim2.new(1, -20, 0, 6)
    channelRail.Parent = channelRow
    corner(channelRail, 999)
    local channelFill = Instance.new("Frame")
    channelFill.BackgroundColor3 = theme.SliderFill
    channelFill.BorderSizePixel = 0
    channelFill.Size = UDim2.new(0, 0, 1, 0)
    channelFill.Parent = channelRail
    corner(channelFill, 999)
    local function refreshFill()
      local r, g, b = handle.Value.R, handle.Value.G, handle.Value.B
      local component = channelIndex == 1 and r or (channelIndex == 2 and g or b)
      channelFill.Size = UDim2.new(component, 0, 1, 0)
    end
    refreshFill()
    handle:OnChanged(refreshFill)
    bindDrag(ctx, channelRail, function(fraction)
      if not handle._enabled then
        return
      end
      local r, g, b = handle.Value.R, handle.Value.G, handle.Value.B
      if channelIndex == 1 then
        r = fraction
      elseif channelIndex == 2 then
        g = fraction
      else
        b = fraction
      end
      handle:SetValue(Color3.new(r, g, b))
      refreshFill()
    end)
  end
  connectClick(ctx, swatch, function()
    if handle._enabled then
      editor.Visible = not editor.Visible
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    editor.BackgroundColor3 = currentTheme().DropdownHolder
  end
  return handle
end

function Elements.addKeybind(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local mode = config.Mode or "Toggle"
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(1, -134, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -134, 0, 18) end
  local button = Instance.new("TextButton")
  button.Name = "Keybind"
  button.BackgroundColor3 = theme.Keybind
  button.BorderSizePixel = 0
  button.Text = ""
  button.TextColor3 = theme.Text
  button.Font = Enum.Font.Gotham
  button.TextSize = 12
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 110, 0, 28)
  button.Parent = card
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
    button.Text = keyName(value)
    return true, value
  end
  handle = newHandle(ctx, id, "Keybind", config.Default or Enum.KeyCode.Unknown, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  function handle:GetState()
    return held
  end
  apply(handle.Value)
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    ctx.lifetime:connect(uis.InputBegan, function(input, gameProcessed)
      if not handle._enabled or handle._destroyed or State.isBlocked() then return end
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
        if type(config.Callback) == "function" then
          pcall(config.Callback, held)
        end
      end
    end)
    ctx.lifetime:connect(uis.InputEnded, function(input)
      if handle._enabled and mode == "Hold" and held and input.KeyCode == handle.Value then
        held = false
        if type(config.Callback) == "function" then pcall(config.Callback, false) end
      end
    end)
  end
  connectClick(ctx, button, function()
    if handle._enabled then
      capturing = true
      button.Text = "..."
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = currentTheme().Keybind
    button.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addReadout(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(0.45, -24, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -24, 0, 18) end
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundColor3 = theme.Readout
  valueLabel.BackgroundTransparency = theme.TransparencyTable.Readout or 0.2
  valueLabel.BorderSizePixel = 0
  valueLabel.Text = tostring(config.Default or "")
  valueLabel.TextColor3 = theme.Text
  valueLabel.Font = Enum.Font.Gotham
  valueLabel.TextSize = 12
  valueLabel.TextXAlignment = Enum.TextXAlignment.Right
  valueLabel.AnchorPoint = Vector2.new(1, 0.5)
  valueLabel.Position = UDim2.new(1, -12, 0.5, 0)
  valueLabel.Size = UDim2.new(0.5, 0, 0, 28)
  valueLabel.Parent = card
  corner(valueLabel, theme.RadiusTable.Readout or 8)
  local handle
  local function apply(value)
    valueLabel.Text = tostring(value or "")
    return true, valueLabel.Text
  end
  handle = newHandle(ctx, id, "Readout", config.Default or "", apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then
    return nil
  end
  ctx.paints[#ctx.paints + 1] = function()
    valueLabel.BackgroundColor3 = currentTheme().Readout
    valueLabel.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addProgressBar(ctx, parent, id, config)
  config = config or {}
  local theme = currentTheme()
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = State.clampNumber(config.Max, min, nil, math.max(min, 100))
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  local bar = Instance.new("Frame")
  bar.Name = "Bar"
  bar.BackgroundColor3 = theme.SliderRail
  bar.BorderSizePixel = 0
  bar.Position = UDim2.new(0, 12, 0, 30)
  bar.Size = UDim2.new(1, -24, 0, 8)
  bar.Parent = card
  corner(bar, 999)
  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BackgroundColor3 = theme.ProgressFill
  fill.BorderSizePixel = 0
  fill.Size = UDim2.new(0, 0, 1, 0)
  fill.Parent = bar
  corner(fill, 999)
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
    bar.BackgroundColor3 = currentTheme().SliderRail
    fill.BackgroundColor3 = currentTheme().ProgressFill
  end
  return handle
end

function Elements.addButton(ctx, parent, config)
  config = config or {}
  local theme = currentTheme()
  if type(config.Callback) ~= "function" then
    warn("[ExodusUi] AddButton precisa de um Callback.")
    return nil
  end
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  title.Size = UDim2.new(1, -134, 0, 18)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -134, 0, 14) end
  local button = Instance.new("TextButton")
  button.Name = "Button"
  button.BackgroundColor3 = theme.HeaderButton
  button.BorderSizePixel = 0
  button.Text = config.Title or "Button"
  button.TextColor3 = theme.Text
  button.Font = Enum.Font.GothamSemibold
  button.TextSize = 13
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -12, 0.5, 0)
  button.Size = UDim2.new(0, 110, 0, 30)
  button.Parent = card
  corner(button, theme.RadiusTable.Control or 8)
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(0, 0.5)
    holder.Position = UDim2.new(0, 10, 0.5, 0)
    holder.Size = UDim2.fromOffset(16, 16)
    holder.Parent = button
    Assets.createIcon(holder, config.Icon)
  end
  local handle = {}
  handle.Kind = "Button"
  handle._enabled = true
  handle.Value = nil
  handle._destroyed = false
  function handle:GetValue()
    return nil
  end
  function handle:SetValue(_value)
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    title.Text = text or ""
    button.Text = text or ""
  end
  function handle:SetVisible(visible)
    card.Visible = visible ~= false
  end
  function handle:SetEnabled(enabled)
    handle._enabled = enabled ~= false
    button.Active = handle._enabled
  end
  function handle:Destroy()
    if handle._destroyed then
      return
    end
    handle._destroyed = true
    pcall(function()
      card:Destroy()
    end)
  end
  connectClick(ctx, button, function()
    if handle._enabled and not handle._destroyed then pcall(config.Callback) end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = currentTheme().HeaderButton
    button.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addLabel(ctx, parent, config)
  config = config or {}
  local theme = currentTheme()
  local label = Instance.new("TextLabel")
  label.Name = "Label"
  label.BackgroundTransparency = 1
  label.Text = config.Text or ""
  label.TextColor3 = theme.Text
  label.Font = Enum.Font.Gotham
  label.TextSize = 12
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextWrapped = true
  label.AutomaticSize = Enum.AutomaticSize.Y
  label.Size = UDim2.new(1, 0, 0, 18)
  label.Parent = parent
  ctx = Scope.attach(ctx, label)
  ctx.paints[1] = function() label.TextColor3 = currentTheme().Text end
  local handle = {}
  handle.Kind = "Label"
  handle.Value = config.Text or ""
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    label.Text = handle.Value
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    handle:SetValue(text)
  end
  function handle:SetVisible(visible)
    label.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      label:Destroy()
    end)
  end
  return handle
end

function Elements.addParagraph(ctx, parent, config)
  config = config or {}
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = theme.Text
  body.TextTransparency = theme.TransparencyTable.BodyText or 0.1
  body.Font = Enum.Font.Gotham
  body.TextSize = 12
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(12, 26)
  body.Size = UDim2.new(1, -24, 0, 30)
  body.Parent = card
  local handle = {}
  handle.Kind = "Paragraph"
  handle.Value = config.Content or ""
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    title.Text = text or ""
  end
  function handle:SetVisible(visible)
    card.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      card:Destroy()
    end)
  end
  ctx.paints[#ctx.paints + 1] = function()
    body.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addDisplay(ctx, parent, config)
  config = config or {}
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = theme.Text
  body.Font = Enum.Font.Gotham
  body.TextSize = 12
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(12, 26)
  body.Size = UDim2.new(1, -24, 0, 30)
  body.Parent = card
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(1, 0)
    holder.Position = UDim2.new(1, -12, 0, 8)
    holder.Size = UDim2.fromOffset(18, 18)
    holder.Parent = card
    Assets.createIcon(holder, config.Icon)
  end
  local handle = {}
  handle.Kind = "Display"
  handle.Value = config.Content or ""
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    title.Text = text or ""
  end
  function handle:SetVisible(visible)
    card.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      card:Destroy()
    end)
  end
  ctx.paints[#ctx.paints + 1] = function()
    body.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addAlert(ctx, parent, config)
  config = config or {}
  local theme = currentTheme()
  local alertType = config.Type or "info"
  local alertColor = alertType == "warn" and theme.Warning
    or (alertType == "error" and theme.Error or theme.ToastInfo)
  local card, title, description, ctx = makeCard(ctx, parent, config, 44)
  card:SetAttribute("ExodusAlert", alertType)
  card.BackgroundColor3 = alertColor
  card.BackgroundTransparency = 0.85
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = theme.Text
  body.Font = Enum.Font.Gotham
  body.TextSize = 12
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(12, 26)
  body.Size = UDim2.new(1, -24, 0, 30)
  body.Parent = card
  local handle = {}
  handle.Kind = "Alert"
  handle.Value = config.Content or ""
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    title.Text = text or ""
  end
  function handle:SetVisible(visible)
    card.Visible = visible ~= false
  end
  function handle:SetEnabled(_enabled)
  end
  function handle:Destroy()
    pcall(function()
      card:Destroy()
    end)
  end
  ctx.paints[#ctx.paints + 1] = function()
    body.TextColor3 = currentTheme().Text
  end
  return handle
end

function Elements.addDivider(ctx, parent)
  local theme = currentTheme()
  local line = Instance.new("Frame")
  line.Name = "Divider"
  line.BackgroundColor3 = theme.Divider
  line.BackgroundTransparency = theme.TransparencyTable.Divider or 0.35
  line.BorderSizePixel = 0
  line.Size = UDim2.new(1, 0, 0, 1)
  line.Parent = parent
  ctx = Scope.attach(ctx, line)
  ctx.paints[1] = function()
    line.BackgroundColor3 = currentTheme().Divider
    line.BackgroundTransparency = currentTheme().TransparencyTable.Divider
  end
  local handle = {}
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
  track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, 6)
  track:FindFirstChild("Thumb").Visible = false
  local mark = Instance.new("TextLabel")
  mark.Name = "Checkmark"
  mark.BackgroundTransparency = 1
  mark.Text = "✓"
  mark.TextSize = 16
  mark.TextColor3 = Theme.current.Checkmark
  mark.Size = UDim2.fromScale(1, 1)
  mark.Visible = handle.Value
  mark.Parent = track
  local scoped = Scope.attach(ctx, handle.Instance)
  scoped.paints[1] = function() mark.TextColor3 = Theme.current.Checkmark end
  handle:OnChanged(function(value) mark.Visible = value end)
  return handle
end

-- Number entry plus deterministic +/- steps; no per-frame repeat loop.
function Elements.addStepper(ctx, parent, id, config)
  config = config or {}
  local handle = Elements.addNumber(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Stepper"
  local card = handle.Instance
  local scoped = Scope.attach(ctx, card)
  local box = card:FindFirstChild("Number")
  box.Position = UDim2.new(1, -44, 0.5, 0)
  box.Size = UDim2.fromOffset(64, 28)
  card:FindFirstChild("Title").Size = UDim2.new(1, -156, 0, 18)
  local step = State.clampNumber(config.Step, 0.001, nil, 1)
  for index, delta in ipairs({ -step, step }) do
    local button = Instance.new("TextButton")
    button.Name = index == 1 and "Decrease" or "Increase"
    button.Text = index == 1 and "−" or "+"
    button.TextSize = 16
    button.TextColor3 = Theme.current.Text
    button.BackgroundColor3 = Theme.current.HeaderButton
    button.BorderSizePixel = 0
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, index == 1 and -112 or -12, 0.5, 0)
    button.Size = UDim2.fromOffset(28, 28)
    button.Parent = card
    corner(button, 6)
    connectClick(scoped, button, function()
      if handle._enabled then handle:SetValue(handle.Value + delta) end
    end)
    scoped.paints[1] = function()
      button.TextColor3 = Theme.current.Text
      button.BackgroundColor3 = Theme.current.HeaderButton
    end
  end
  return handle
end

return Elements
