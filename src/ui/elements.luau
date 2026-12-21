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

local Overlay = require(script.Parent.overlay)
local Picker = require(script.Parent.picker)
local Controls = require(script.Parent.controls)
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
  return Motion.outline(parent, color or Theme.current.Outline)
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
    card.Size = UDim2.new(0.5, -Spec.ROW_CARD_INSET, 0, height or Spec.CARD_H)
  else
    card.Size = UDim2.new(1, 0, 0, height or Spec.CARD_H)
  end
  card.Parent = parent
  ctx = Scope.attach(ctx, card)
  ctx.motion = Motion.new(ctx.lifetime, ctx.animations)
  corner(card, theme.RadiusTable.Card or Spec.RADIUS.card)
  -- Sem contorno proprio quando o contexto pede (filho de Group
  -- colapsavel ou de container de filho): o contorno do Group / do
  -- pai ja cobre o componente. O atributo marca a superficie para o
  -- Motion.feedback nao recriar o contorno no hover/clique.
  local cardStroke
  if not ctx.noCardOutline then cardStroke = stroke(card) end
  if ctx.noCardOutline then card:SetAttribute("NoOutline", true) end
  local title = Instance.new("TextLabel")
  title.Name = "Title"
  title.BackgroundTransparency = 1
  title.Text = config.Title or config.Text or ""
  title.TextColor3 = Spec.textColor(title, theme.Text)
  title.Font = Enum.Font.GothamMedium
  title.TextSize = Spec.TEXT.control
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_GAP)
  title.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
  title.Parent = card
  local description
  if config.Description then
    description = Instance.new("TextLabel")
    description.Name = "Description"
    description.BackgroundTransparency = 1
    description.Text = config.Description
    description.TextColor3 = Spec.textColor(description, theme.TextMuted)
    description.TextTransparency = theme.TransparencyTable.SecondaryText or 0.4
    description.Font = Enum.Font.Gotham
    description.TextSize = Spec.TEXT.small
    description.TextTruncate = Enum.TextTruncate.AtEnd
    description.TextXAlignment = Enum.TextXAlignment.Left
    description.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_GAP + Spec.CARD_TITLE_H)
    description.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_DESC_H)
    description.Parent = card
  end
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      local t = currentTheme()
      local alert = card:GetAttribute("ExodusAlert")
      card.BackgroundColor3 = alert == "warn" and t.Warning or (alert == "error" and t.Error or (alert and t.ToastInfo or t.Element))
      card.BackgroundTransparency = card:GetAttribute("CombinedCard") and 1 or (alert and 0.85 or t.TransparencyTable.Element)
      card:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Card)
      if cardStroke then
        -- Bloqueado: contorno apagado (mais transparente), acompanhando
        -- o estado; o atributo "Locked" e setado por handle:SetLocked.
        -- Cartao combinado nao tem contorno proprio (o do wrapper
        -- cobre): nao mexer na transparencia dele aqui.
        cardStroke.Color = t.Outline
        if not card:GetAttribute("CombinedCard") then
          cardStroke.Transparency = card:GetAttribute("Locked") == true and Spec.OUTLINE_TRANSPARENCY_LOCKED or Spec.OUTLINE_TRANSPARENCY
        end
      end
      title.TextColor3 = Spec.textColor(title, t.Text)
      if description then
        description.TextColor3 = Spec.textColor(description, t.TextMuted)
        description.TextTransparency = t.TransparencyTable.SecondaryText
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
  function handle:Subscribe(fn)
    handle:OnChanged(fn)
    return function()
      local index = table.find(handle._callbacks,fn)
      if index then table.remove(handle._callbacks,index) end
    end
  end
  handle._enabled = true
  handle._userEnabled = true
  handle._locked = false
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
  function handle:SetDescription(text)
    local descriptionLabel = root and root:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
  end
  function handle:SetVisible(visible)
    if root then
      Motion.reveal(ctx.motion, root, visible ~= false)
    end
  end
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
    handle._enabled = handle._userEnabled and not handle._locked
    root:SetAttribute("Blocked", not handle._enabled)
    if titleLabel then
      -- Bloqueado usa dim menor que o de desabilitado (6.5): o selo
      -- cinza ja escurece por cima, e com o dim cheio o titulo ficava
      -- ilegivel (contraste ~1.6:1). Desabilitado sem selo mantem o dim.
      ctx.motion:to(titleLabel, {
        TextTransparency = handle._enabled and 0
          or (handle._locked and Spec.LOCKED_TITLE_TRANSPARENCY or currentTheme().TransparencyTable.Disabled),
      })
    end
    for _, object in ipairs(root:GetDescendants()) do updateControl(object) end
    if handle._paintInput then handle._paintInput() end
  end
  function handle:SetEnabled(enabled)
    handle._userEnabled = enabled ~= false
    updateAvailability()
  end
  function handle:IsLocked() return handle._locked end
  function handle:SetLocked(locked)
    handle._locked = locked == true
    if handle._locked and handle._onLock then handle._onLock() end
    -- Bloqueado: uma camada cinza ESCURA por cima do componente INTEIRO,
    -- com o cadeado centralizado. Os filhos de verdade (os de dentro,
    -- abertos pelo `^`) trancam junto; a seta de expandir (ZIndex 5)
    -- fica por cima da camada (ZIndex 4) para continuar clicavel e os
    -- filhos continuarem visiveis.
    if handle._locked and not badge then
      badge = Instance.new("Frame")
      badge.Name = "Locked"
      badge.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
      badge.BackgroundTransparency = Spec.LOCKED_BADGE_TRANSPARENCY
      badge.BorderSizePixel = 0
      badge.Size = UDim2.fromScale(1, 1)
      badge.ZIndex = 4
      badge.Parent = root
      corner(badge, Theme.current.RadiusTable.Card)
      -- Sem contorno proprio quando o contexto pede (6.9): filho
      -- dentro do cartao combinado nao tem contorno — o contorno do
      -- pai ja cobre. Antes o selo de cadeado desenhava um contorno
      -- em volta do filho bloqueado (print 01).
      if not ctx.noCardOutline then Motion.outline(badge, Theme.current.Outline) end
      local lockIcon = Instance.new("Frame")
      lockIcon.Name = "LockIcon"
      lockIcon.BackgroundTransparency = 1
      lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
      lockIcon.Position = UDim2.fromScale(0.5, 0.5)
      lockIcon.Size = UDim2.fromOffset(24, 24)
      lockIcon.Parent = badge
      Assets.createIcon(lockIcon, "exodus.lock", { Size = UDim2.fromScale(1, 1) })
    end
    if badge then badge.Visible = handle._locked end
    -- Contorno apagado quando bloqueado, acompanhando o estado: o
    -- contorno normal some e volta ao destrancar. Vale para o cartao,
    -- para o selo cinza por cima dele e, quando o componente tem
    -- filhos, para o contorno do bloco combinado (o wrapper e o
    -- contorno visivel nesse caso). A pintura do tema le o atributo
    -- "Locked" e mantem o contorno apagado.
    root:SetAttribute("Locked", handle._locked)
    local function dimEdge(edge)
      if not edge then return end
      edge.Color = currentTheme().Outline
      edge.Transparency = handle._locked and Spec.OUTLINE_TRANSPARENCY_LOCKED or Spec.OUTLINE_TRANSPARENCY
    end
    local combined = root:GetAttribute("CombinedCard") == true
    if not combined then
      dimEdge(root:FindFirstChildOfClass("UIStroke"))
    end
    if badge then dimEdge(badge:FindFirstChildOfClass("UIStroke")) end
    if combined and root.Parent then
      -- Cartao combinado: o contorno visivel e o do wrapper, nao o do
      -- cartao (que fica escondido); apagar o do wrapper.
      dimEdge(root.Parent:FindFirstChildOfClass("UIStroke"))
    end
    -- Propaga para os filhos de verdade do container dobrado. Filhos
    -- trancados pelo pai destrancam junto; filho trancado por conta
    -- propria (_lockedByParent == false) continua trancado.
    if handle._foldedChildren then
      for _, child in ipairs(handle._foldedChildren) do
        if child ~= handle and type(child.SetLocked) == "function" then
          if locked then
            child._lockedByParent = true
            child:SetLocked(true)
          elseif child._lockedByParent then
            child:SetLocked(false)
          end
        end
      end
    end
    if not locked then handle._lockedByParent = false end
    updateAvailability()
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

function Elements.addToggle(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -(Spec.INSET + Spec.TOGGLE_TRACK_W + Spec.INSET), 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -(Spec.INSET + Spec.TOGGLE_TRACK_W + Spec.INSET), 0, Spec.CARD_TITLE_H) end
  -- Clique no FUNDO do card: alterna o toggle E clareia o contorno do
  -- card (sutil, na cor atual do componente). O clique no switch em si
  -- (clickArea, abaixo) alterna sem clarear o card inteiro.
  local background = Instance.new("TextButton")
  background.Name = "Background"
  background.BackgroundTransparency = 1
  background.Text = ""
  background.Size = UDim2.fromScale(1, 1)
  background.ZIndex = Spec.LAYER.ClickSurface
  background:SetAttribute("FeedbackSurface", "Card")
  background.Parent = card
  local track = Instance.new("Frame")
  track.Name = "Track"
  track.BackgroundColor3 = theme.ToggleSlider
  track.BorderSizePixel = 0
  track.AnchorPoint = Vector2.new(1, 0.5)
  track.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  track.Size = UDim2.fromOffset(Spec.TOGGLE_TRACK_W, Spec.TOGGLE_TRACK_H)
  track.Parent = card
  corner(track, Spec.RADIUS.pill)
  local trackStroke = stroke(track)
  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BackgroundColor3 = theme.ToggleThumb
  thumb.BorderSizePixel = 0
  thumb.AnchorPoint = Vector2.new(0, 0.5)
  thumb.Position = UDim2.new(0, Spec.TOGGLE_THUMB_INSET, 0.5, 0)
  thumb.Size = UDim2.fromOffset(Spec.TOGGLE_THUMB, Spec.TOGGLE_THUMB)
  thumb.Parent = track
  corner(thumb, Spec.RADIUS.pill)
  stroke(thumb)
  local clickArea = Instance.new("TextButton")
  clickArea.Name = "Click"
  clickArea.BackgroundTransparency = 1
  clickArea.Text = ""
  clickArea.AnchorPoint = Vector2.new(1, 0.5)
  clickArea.Position = UDim2.new(1, Spec.TOGGLE_CLICK_OVERHANG, 0.5, 0)
  clickArea.Size = UDim2.fromOffset(Spec.TOGGLE_CLICK_W, Spec.TOGGLE_CLICK_H)
  clickArea.ZIndex = Spec.LAYER.ClickArea
  clickArea:SetAttribute("FeedbackSurface", "Parent")
  clickArea.Parent = track
  local handle
  local function apply(value)
    local on = value == true
    ctx.motion:to(track, { BackgroundColor3 = on and theme.ToggleToggled or theme.ToggleSlider })
    ctx.motion:to(thumb, { Position = on and UDim2.new(1, -(Spec.TOGGLE_THUMB_INSET + Spec.TOGGLE_THUMB), 0.5, 0) or UDim2.new(0, Spec.TOGGLE_THUMB_INSET, 0.5, 0) })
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
    trackStroke.Color = currentTheme().Outline
    thumb.BackgroundColor3 = currentTheme().ToggleThumb
  end
  return handle
end

function Elements.addSlider(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = math.max(min, State.clampNumber(config.Max, nil, nil, 100))
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.SLIDER_H)
  title.Size = UDim2.new(1, -(Spec.INSET + Spec.SLIDER_VALUE_W + Spec.INSET), 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -(Spec.INSET + Spec.SLIDER_VALUE_W + Spec.INSET), 0, Spec.CARD_TITLE_H) end
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundTransparency = 1
  valueLabel.Text = ""
  valueLabel.TextColor3 = Spec.textColor(valueLabel, theme.Text)
  valueLabel.Font = Enum.Font.GothamMedium
  valueLabel.TextSize = Spec.TEXT.body
  valueLabel.TextXAlignment = Enum.TextXAlignment.Right
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AnchorPoint = Vector2.new(1, 0)
  valueLabel.Position = UDim2.new(1, -Spec.INSET, 0, Spec.CARD_GAP)
  valueLabel.Size = UDim2.new(0, Spec.SLIDER_VALUE_W, 0, Spec.CARD_TITLE_H)
  valueLabel.Parent = card
  local handle
  local rangeMin, rangeMax = min, max
  local slider = Controls.slider(card, ctx.lifetime, ctx.motion, {
    Position = UDim2.fromOffset(Spec.INSET, description and Spec.SLIDER_RAIL_Y_DESC or Spec.SLIDER_RAIL_Y),
    Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.SLIDER_RAIL_H),
    Enabled = function() return handle and handle._enabled end,
    Step = function() return step / math.max(step, rangeMax - rangeMin) end,
  })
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
    valueLabel.TextColor3 = Spec.textColor(valueLabel, currentTheme().Text)
    slider:Paint()
  end
  return handle
end

function Elements.addInput(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H) end
  local box = Instance.new("TextBox")
  box.Name = "Input"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = config.Default or ""
  box.PlaceholderText = config.Placeholder or "Digite aqui"
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.InputPlaceholder
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.body
  box.TextXAlignment = Enum.TextXAlignment.Left
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  box.Size = UDim2.new(0.45, 0, 0, Spec.CONTROL_H)
  box.ClearTextOnFocus = false
  box.Parent = card
  Controls.field(box)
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
    box.TextColor3 = Spec.textColor(box, currentTheme().InputText)
    box.PlaceholderColor3 = currentTheme().TextMuted
  end
  return handle
end

function Elements.addNumber(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local min = config.Min ~= nil and State.clampNumber(config.Min, nil, nil, 0) or nil
  local max = config.Max ~= nil and State.clampNumber(config.Max, min, nil, min or 100) or nil
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -(Spec.INSET + Spec.NUMBER_BOX_W + Spec.INSET), 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -(Spec.INSET + Spec.NUMBER_BOX_W + Spec.INSET), 0, Spec.CARD_TITLE_H) end
  local box = Instance.new("TextBox")
  box.Name = "Number"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = tostring(config.Default or 0)
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.body
  box.TextXAlignment = Enum.TextXAlignment.Right
  box.AnchorPoint = Vector2.new(1, 0.5)
  box.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  box.Size = UDim2.new(0, Spec.NUMBER_BOX_W, 0, Spec.CONTROL_H)
  box.ClearTextOnFocus = false
  box.Parent = card
  Controls.field(box)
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
    box.BackgroundColor3 = currentTheme().Input
    box.TextColor3 = Spec.textColor(box, currentTheme().InputText)
  end
  return handle
end

function Elements.addDropdown(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local values = config.Values or {}
  local multi = config.Multi == true
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H) end
  local button = Instance.new("TextButton")
  button.Name = "Dropdown"
  button.BackgroundColor3 = theme.DropdownFrame
  button.BorderSizePixel = 0
  button.Text = ""
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  button.Size = UDim2.new(0.5, 0, 0, Spec.CONTROL_H)
  button.Parent = card
  corner(button, theme.RadiusTable.Control or Spec.RADIUS.control)
  local buttonLabel = Instance.new("TextLabel")
  buttonLabel.Name = "Label"
  buttonLabel.BackgroundTransparency = 1
  buttonLabel.Text = ""
  buttonLabel.TextColor3 = Spec.textColor(buttonLabel, theme.DropdownOptionText)
  buttonLabel.Font = Enum.Font.Gotham
  buttonLabel.TextSize = Spec.TEXT.body
  buttonLabel.TextXAlignment = Enum.TextXAlignment.Left
  buttonLabel.Position = UDim2.fromOffset(Spec.DROPDOWN_PAD, 0)
  buttonLabel.Size = UDim2.new(1, -(Spec.DROPDOWN_PAD + Spec.CHEVRON_SIZE + Spec.DROPDOWN_CHEVRON_RIGHT + Spec.CARD_GAP), 1, 0)
  buttonLabel.Parent = button
  local chevronHolder = Instance.new("Frame")
  chevronHolder.Name = "Chevron"
  chevronHolder.BackgroundTransparency = 1
  chevronHolder.AnchorPoint = Vector2.new(1, 0.5)
  chevronHolder.Position = UDim2.new(1, -Spec.DROPDOWN_CHEVRON_RIGHT, 0.5, 0)
  chevronHolder.Size = UDim2.fromOffset(Spec.CHEVRON_SIZE, Spec.CHEVRON_SIZE)
  chevronHolder.Parent = button
  Assets.createIcon(chevronHolder, "exodus.chevron")
  local listSurface = Instance.new(ctx.animations and "CanvasGroup" or "Frame")
  listSurface.Name = "Choices"
  listSurface.BackgroundTransparency = 1
  listSurface.BorderSizePixel = 0
  listSurface.Position = UDim2.fromOffset(Spec.DROPDOWN_SURFACE_INSET, Spec.CARD_H)
  listSurface.Size = UDim2.new(1, -2 * Spec.DROPDOWN_SURFACE_INSET, 0, 0)
  listSurface.Visible = false
  listSurface.Parent = card
  local list = Instance.new("ScrollingFrame")
  list.Name = "Options"
  list.BackgroundColor3 = theme.DropdownHolder
  list.BorderSizePixel = 0
  list.Visible = false
  card.AutomaticSize = Enum.AutomaticSize.None
  button.Position = UDim2.new(1, -Spec.INSET, 0, Spec.CARD_H / 2)
  buttonLabel.TextTruncate = Enum.TextTruncate.AtEnd
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.ScrollBarThickness = Spec.SCROLLBAR
  list.Position = UDim2.fromOffset(Spec.DROPDOWN_LIST_INSET, Spec.DROPDOWN_LIST_INSET)
  list.Size = UDim2.new(1, -2 * Spec.DROPDOWN_LIST_INSET, 1, -2 * Spec.DROPDOWN_LIST_INSET)
  list.ZIndex = Spec.LAYER.Dropdown
  list.Parent = listSurface
  corner(list, theme.RadiusTable.Control or Spec.RADIUS.control)
  stroke(list)
  local listLayout = Instance.new("UIListLayout")
  listLayout.SortOrder = Enum.SortOrder.LayoutOrder
  -- Respiro entre as opcoes: o contorno de uma nao encosta no da
  -- outra (antes o gap era so 2px).
  listLayout.Padding = UDim.new(0, Spec.CARD_GAP)
  listLayout.Parent = list
  local padding = Instance.new("UIPadding")
  -- Padding interno maior: o contorno das opcoes nao encosta no
  -- contorno da borda da lista.
  padding.PaddingTop = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingBottom = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingLeft = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingRight = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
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
  local opened = false
  local function expand(show)
    opened = show
    -- Altura da lista: n opcoes de 28 + (n-1) gaps de 6 + padding 8+8.
    local height = math.min(Spec.DROPDOWN_MAX_H, #currentValues * (Spec.CONTROL_H + Spec.CARD_GAP) + 2 * Spec.DROPDOWN_LIST_PAD - Spec.CARD_GAP)
    -- Entrada Sine, saida Quart (como a janela e o dialog): a entrada
    -- com Quart parecia seca, a lista ja nascia aberta.
    local easing = show and Enum.EasingStyle.Sine or Enum.EasingStyle.Quart
    if opened then
      if not listSurface.Visible and listSurface:IsA("CanvasGroup") then listSurface.GroupTransparency = 1 end
      listSurface.Visible = true
      list.Visible = true
    end
    list.Interactable = opened
    ctx.motion:to(chevronHolder, { Rotation = opened and Spec.CHEVRON_ROTATION_OPEN or 0 })
    ctx.motion:to(card, { Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, opened and height + Spec.CARD_H + 2 * Spec.DROPDOWN_LIST_INSET + Spec.DROPDOWN_LIST_PAD or Spec.CARD_H) }, Motion.Duration.Surface, nil, easing)
    local properties = { Size = UDim2.new(1, -14, 0, opened and height + 2 * Spec.DROPDOWN_LIST_INSET or 0) }
    if listSurface:IsA("CanvasGroup") then properties.GroupTransparency = opened and 0 or 1 end
    ctx.motion:to(listSurface, properties, Motion.Duration.Surface, function()
      listSurface.Visible = opened
      list.Visible = opened
    end, easing)
  end
  local options = {}
  local listLifetime
  local function rebuildList()
    if listLifetime then listLifetime:destroy() end
    listLifetime = ctx.lifetime:child()
    table.clear(options)
    expand(opened)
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
      optionButton.TextColor3 = Spec.textColor(optionButton, theme.DropdownOptionText)
      optionButton.Font = Enum.Font.Gotham
      optionButton.TextSize = Spec.TEXT.body
      optionButton.TextXAlignment = Enum.TextXAlignment.Left
      optionButton.TextTruncate = Enum.TextTruncate.AtEnd
      local inset = Instance.new("UIPadding")
      inset.PaddingLeft = UDim.new(0, Spec.DROPDOWN_PAD)
      inset.PaddingRight = UDim.new(0, Spec.DROPDOWN_PAD)
      inset.Parent = optionButton
      optionButton.Size = UDim2.new(1, 0, 0, Spec.CONTROL_H)
      options[optionButton] = option
      corner(optionButton, theme.RadiusTable.Control)
      stroke(optionButton)
      optionButton.Parent = list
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
          expand(false)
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
    for item, option in pairs(options) do
      local selected = option == value or (multi and table.find(value,option))
      ctx.motion:to(item, { BackgroundColor3 = selected and theme.DropdownSelected or theme.DropdownOption })
      item.TextColor3 = Spec.textColor(item, theme.DropdownOptionText)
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
  handle._onLock = function() expand(false) end
  function handle:SetValues(newValues)
    if type(newValues) ~= "table" then newValues = {} end
    currentValues = {}
    for _, value in ipairs(newValues or {}) do
      currentValues[#currentValues + 1] = value
    end
    rebuildList()
    apply(handle.Value)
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
      expand(not opened)
    end
  end)
  -- Fecha por clique fora da lista e por Escape (mesmo padrao do modal).
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    local function inside(object, position)
      local pos = object.AbsolutePosition
      local size = object.AbsoluteSize
      return position.X >= pos.X and position.X <= pos.X + size.X
        and position.Y >= pos.Y and position.Y <= pos.Y + size.Y
    end
    ctx.lifetime:connect(uis.InputBegan, function(input, gameProcessed)
      if not opened or handle._destroyed then return end
      if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB then
        expand(false)
        return
      end
      local kind = input.UserInputType
      if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
      if gameProcessed then return end
      local position = input.Position
      if not position then return end
      -- Clique dentro do card (trigger ou lista) deixa o trigger decidir.
      if inside(card, position) then return end
      expand(false)
    end)
  end
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = currentTheme().DropdownFrame
    buttonLabel.TextColor3 = Spec.textColor(buttonLabel, currentTheme().DropdownOptionText)
    list.BackgroundColor3 = currentTheme().DropdownHolder
  end
  return handle
end

local function addSegments(ctx, parent, id, config, withNumber)
  local theme = currentTheme()
  local values = config.Values or {}
  local card, title, description, ctx = makeCard(ctx, parent, config, withNumber and Spec.SEGMENTED_NUMBER_H or Spec.CARD_H)
  local row = Instance.new("Frame")
  row.Name = "Segments"
  row.BorderSizePixel = 0
  row.BackgroundColor3 = theme.SelectionTrack
  if withNumber then
    row.Position = UDim2.fromOffset(Spec.INSET, Spec.SEGMENTED_ROW_Y)
    row.Size = UDim2.new(1, -Spec.SEGMENTED_ROW_RIGHT, 0, Spec.CONTROL_H)
  else
    title.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
    if description then description.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_DESC_H) end
    row.AnchorPoint = Vector2.new(1, 0.5)
    row.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
    row.Size = UDim2.new(0.5, 0, 0, Spec.CONTROL_H)
  end
  title.TextTruncate = Enum.TextTruncate.AtEnd
  corner(row, theme.RadiusTable.Control)
  stroke(row)
  row.Parent = card

  local count = math.max(#values, 1)
  local indicator = Instance.new("Frame")
  indicator.Name = "Selection"
  indicator.BorderSizePixel = 0
  indicator.BackgroundColor3 = theme.SelectionThumb
  indicator.Size = UDim2.new(1 / count, -2 * Spec.SEGMENTED_PAD, 1, -2 * Spec.SEGMENTED_PAD)
  indicator.Visible = #values > 0
  corner(indicator, theme.RadiusTable.Control)
  stroke(indicator)
  indicator.Parent = row

  local buttons = {}
  local function apply(value)
    local index = table.find(values, value)
    if not index then return #values == 0 end
    local colors = config.Colors or {}
    ctx.motion:to(indicator, {
      Position = UDim2.new((index - 1) / count, Spec.SEGMENTED_PAD, 0, Spec.SEGMENTED_PAD),
      BackgroundColor3 = colors[value] or theme.SelectorColors[value] or theme.SelectionThumb,
    })
    for i, button in ipairs(buttons) do
      ctx.motion:to(button, {
        TextColor3 = Spec.textColor(button, i == index and theme.Text or theme.TextMuted),
        TextTransparency = i == index and 0 or theme.TransparencyTable.SecondaryText,
      })
    end
    return true
  end

  local initial = config.Default
  if not table.find(values, initial) then initial = values[1] end
  local handle = newHandle(ctx, id, withNumber and "RateSelector" or "Segmented", initial, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  for index, option in ipairs(values) do
    local button = Instance.new("TextButton")
    button.Name = "Segment"
    button.BackgroundTransparency = 1
    button.BorderSizePixel = 0
    button.Text = config.Labels and config.Labels[option] or tostring(option)
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Font = Enum.Font.GothamMedium
    button.TextSize = Spec.TEXT.control
    button.Size = UDim2.new(1 / count, -2 * Spec.SEGMENTED_PAD, 1, -2 * Spec.SEGMENTED_PAD)
    button.Position = UDim2.new((index - 1) / count, Spec.SEGMENTED_PAD, 0, Spec.SEGMENTED_PAD)
    button.ZIndex = Spec.LAYER.ClickArea
    button:SetAttribute("FeedbackSurface", "Parent")
    corner(button, theme.RadiusTable.Control)
    button.Parent = row
    buttons[index] = button
    connectClick(ctx, button, function()
      if handle._enabled then handle:SetValue(option) end
    end)
  end
  ctx.paints[1] = function() row.BackgroundColor3 = theme.SelectionTrack end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  return handle, ctx
end

function Elements.addSegmented(ctx, parent, id, config)
  return (addSegments(ctx, parent, id, config or {}, false))
end

function Elements.addRateSelector(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local modes, values, labels, colors = {}, {}, {}, {}
  for _, mode in ipairs(config.Modes or {}) do
    if type(mode.Value) == "string" and not modes[mode.Value] then
      modes[mode.Value] = mode
      values[#values + 1] = mode.Value
      labels[mode.Value] = mode.Label
      colors[mode.Value] = mode.Color
    end
  end
  if not values[1] then
    warn("[ExodusUi] AddRateSelector precisa de Modes com Value (string).")
    return nil
  end
  local properties = table.clone(config)
  properties.Values, properties.Labels, properties.Colors = values, labels, colors
  local handle, scoped = addSegments(ctx, parent, id, properties, true)
  if not handle then return nil end
  local box = Instance.new("TextBox")
  box.Name = "ValueInput"
  box.BorderSizePixel = 0
  box.Position = UDim2.new(1, -(Spec.INSET + Spec.RATESELECTOR_BOX_W), 0, Spec.SEGMENTED_ROW_Y)
  box.Size = UDim2.fromOffset(Spec.RATESELECTOR_BOX_W, Spec.CONTROL_H)
  Controls.field(box)
  box.Parent = handle.Instance
  local function optionFor(mode)
    return mode and ctx.lib.Options[mode.Option]
  end
  local function refresh()
    local mode = modes[handle.Value]
    local option = optionFor(mode)
    box.TextEditable = handle._enabled and option ~= nil and not mode.ReadOnly
    box.Text = option and tostring(option:GetValue()) or (mode.Label or mode.Value)
  end
  handle._paintInput = refresh
  handle:OnChanged(refresh)
  for _, mode in pairs(modes) do
    local option = optionFor(mode)
    if option and option.Subscribe then scoped.lifetime:add(option:Subscribe(refresh)) end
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
  refresh()
  return handle
end

function Elements.addRate(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local max = math.floor(State.clampNumber(config.Max, 1, 20, 5))
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  -- Igual aos outros componentes: titulo a esquerda, estrelas a
  -- direita, na mesma linha, como o toggle. Com muitas estrelas, elas
  -- quebram PRA BAIXO (varias linhas) e o cartao cresce na altura, em
  -- vez de estourar a largura.
  local starsWidth = max * Spec.RATE_STAR + (max - 1) * Spec.RATE_STAR_GAP
  local row = Instance.new("Frame")
  row.Name = "Stars"
  row.BackgroundTransparency = 1
  row.AnchorPoint = Vector2.new(1, 0.5)
  row.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  row.Size = UDim2.fromOffset(starsWidth, Spec.CONTROL_H)
  row.Parent = card
  -- O layout distribui as estrelas pela largura REAL (6.8): quebra so
  -- quando acaba o espaco (antes a quebra era decidida por uma medida
  -- de largura feita na criacao, antes do layout assentar, e travava
  -- em poucas por linha mesmo com espaco sobrando). A altura cresce
  -- sozinha com as linhas, e o padding embaixo iguala a margem de cima.
  local starsLayout = Instance.new("UIListLayout")
  starsLayout.FillDirection = Enum.FillDirection.Horizontal
  starsLayout.SortOrder = Enum.SortOrder.LayoutOrder
  starsLayout.Padding = UDim.new(0, Spec.RATE_STAR_GAP)
  starsLayout.Parent = row
  local starsPadding = Instance.new("UIPadding")
  starsPadding.PaddingBottom = UDim.new(0, Spec.GAP)
  starsPadding.Parent = row
  local stars = {}
  local handle
  local function apply(value)
    local number = State.clampNumber(value, 0, max, 0)
    for index, star in ipairs(stars) do
      star.Text = index <= number and "★" or "☆"
      ctx.motion:to(star, { TextColor3 = Spec.textColor(star, index <= number and theme.Accent or theme.Text) })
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
    star.TextColor3 = Spec.textColor(star, theme.Text)
    star.Font = Enum.Font.Gotham
    star.TextSize = Spec.TEXT.glyph
    star.LayoutOrder = index
    star.Size = UDim2.fromOffset(Spec.RATE_STAR, Spec.RATE_STAR)
    -- Sem contorno: a estrela e so o glifo, o contorno ficaria uma
    -- caixa (ou um circulo) em volta do texto. Sem FeedbackSurface:
    -- o feedback nao recria o contorno no hover (a cor da estrela
    -- ja muda ao marcar).
    star:SetAttribute("FeedbackSurface", "None")
    star.Parent = row
    stars[index] = star
    connectClick(ctx, star, function()
      if handle._enabled then
        handle:SetValue(index)
      end
    end)
  end
  -- Layout das estrelas: uma linha a direita quando cabe titulo +
  -- estrelas no cartao; senao as estrelas vao para baixo do titulo e o
  -- layout quebra sozinho pela largura real, e o cartao (AutomaticSize
  -- Y) cresce com as linhas + a margem de baixo (12, igual a de cima).
  local function layoutStars()
    local cardWidth = card.AbsoluteSize.X
    if cardWidth <= 0 then cardWidth = Spec.MEASURE_FALLBACK_W end
    local singleLine = (starsWidth + Spec.RATE_TITLE_RESERVE) <= cardWidth
    if singleLine then
      title.Position = UDim2.fromOffset(Spec.INSET, description and Spec.CARD_GAP or (Spec.CARD_H - Spec.CARD_TITLE_H) / 2)
      title.Size = UDim2.new(1, -(starsWidth + 2 * Spec.INSET), 0, Spec.CARD_TITLE_H)
      title.TextTruncate = Enum.TextTruncate.AtEnd
      if description then description.Size = UDim2.new(1, -(starsWidth + 2 * Spec.INSET), 0, Spec.CARD_TITLE_H) end
      row.AnchorPoint = Vector2.new(1, 0.5)
      row.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
      row.Size = UDim2.fromOffset(starsWidth, Spec.CONTROL_H)
      row.AutomaticSize = Enum.AutomaticSize.None
      starsLayout.Wraps = false
    else
      title.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_GAP)
      title.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
      title.TextTruncate = Enum.TextTruncate.AtEnd
      if description then description.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H) end
      row.AnchorPoint = Vector2.new(0, 0)
      row.Position = UDim2.new(0, Spec.INSET, 0, description and Spec.RATE_ROW_Y_DESC or Spec.RATE_ROW_Y)
      row.Size = UDim2.new(1, -2 * Spec.INSET, 0, 0)
      row.AutomaticSize = Enum.AutomaticSize.Y
      starsLayout.Wraps = true
    end
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), layoutStars)
  layoutStars()
  apply(handle.Value)
  if type(config.Callback) == "function" then
    handle:OnChanged(config.Callback)
  end
  return handle
end

function Elements.addColorpicker(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local defaultColor = config.Default or Color3.fromRGB(233,240,255)
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -(Spec.INSET + Spec.COLOR_SWATCH_W + Spec.INSET), 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -(Spec.INSET + Spec.COLOR_SWATCH_W + Spec.INSET), 0, Spec.CARD_TITLE_H) end
  local swatch = Instance.new("TextButton")
  swatch.Name = "Swatch"
  swatch.BackgroundColor3 = defaultColor
  swatch.BorderSizePixel = 0
  swatch.Text = ""
  swatch.AnchorPoint = Vector2.new(1, 0.5)
  swatch.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  swatch.Size = UDim2.fromOffset(Spec.COLOR_SWATCH_W, Spec.COLOR_SWATCH_H)
  swatch.Parent = card
  corner(swatch, theme.RadiusTable.Control)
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
    if handle._enabled and Overlay.canInteract(ctx.dialog) then Picker.open(ctx,handle,title.Text) end
  end
  connectClick(ctx, trigger, open)
  return handle
end

function Elements.addKeybind(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local mode = config.Mode or "Toggle"
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(1, -(Spec.INSET + Spec.KEYBIND_BUTTON_W + Spec.INSET), 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(1, -(Spec.INSET + Spec.KEYBIND_BUTTON_W + Spec.INSET), 0, Spec.CARD_TITLE_H) end
  local button = Instance.new("TextButton")
  button.Name = "Keybind"
  button.BackgroundColor3 = theme.Keybind
  button.BorderSizePixel = 0
  button.Text = ""
  button.TextColor3 = Spec.textColor(button, theme.Text)
  button.Font = Enum.Font.Gotham
  button.TextSize = Spec.TEXT.body
  button.AnchorPoint = Vector2.new(1, 0.5)
  button.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  button.Size = UDim2.new(0, Spec.KEYBIND_BUTTON_W, 0, Spec.CONTROL_H)
  button.Parent = card
  corner(button, theme.RadiusTable.Control or Spec.RADIUS.control)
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
    ctx.motion:to(button, { BackgroundColor3 = held and currentTheme().ToggleToggled or currentTheme().Keybind })
  end
  apply(handle.Value)
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    ctx.lifetime:connect(uis.InputBegan, function(input, gameProcessed)
      if not handle._enabled or handle._destroyed or not Overlay.canInteract(ctx.dialog) then return end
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
    button.BackgroundColor3 = held and currentTheme().ToggleToggled or currentTheme().Keybind
    button.TextColor3 = Spec.textColor(button, currentTheme().Text)
  end
  return handle
end

function Elements.addReadout(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  if description then description.Size = UDim2.new(0.45, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H) end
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
  valueLabel.TextSize = Spec.TEXT.body
  valueLabel.TextXAlignment = Enum.TextXAlignment.Center
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AutomaticSize = Enum.AutomaticSize.X
  valueLabel.AnchorPoint = Vector2.new(1, 0.5)
  valueLabel.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  valueLabel.Size = UDim2.new(0, 0, 0, Spec.CONTROL_H)
  valueLabel.Parent = card
  local valueCap = Instance.new("UISizeConstraint")
  valueCap.MaxSize = Vector2.new(Spec.READOUT_VALUE_MAX_W, Spec.CONTROL_H)
  valueCap.Parent = valueLabel
  local function capValue()
    local cardWidth = card.AbsoluteSize.X
    if cardWidth <= 0 then cardWidth = Spec.MEASURE_FALLBACK_W end
    valueCap.MaxSize = Vector2.new(math.max(Spec.READOUT_VALUE_MIN_W, cardWidth * 0.5), Spec.CONTROL_H)
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), capValue)
  capValue()
  local valuePadding = Instance.new("UIPadding")
  valuePadding.PaddingLeft = UDim.new(0, Spec.INSET)
  valuePadding.PaddingRight = UDim.new(0, Spec.INSET)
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
    valueLabel.BackgroundColor3 = currentTheme().Readout
    valueLabel.TextColor3 = Spec.textColor(valueLabel, currentTheme().Text)
  end
  return handle
end

function Elements.addProgressBar(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = State.clampNumber(config.Max, min, nil, math.max(min, 100))
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  local bar = Instance.new("Frame")
  bar.Name = "Bar"
  bar.BackgroundColor3 = theme.SliderRail
  bar.BorderSizePixel = 0
  bar.Position = UDim2.new(0, Spec.INSET, 0, Spec.CARD_H - Spec.CARD_GAP - Spec.PROGRESS_BAR_H)
  bar.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.PROGRESS_BAR_H)
  bar.Parent = card
  corner(bar, Spec.RADIUS.pill)
  stroke(bar)
  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BackgroundColor3 = theme.ProgressFill
  fill.BorderSizePixel = 0
  fill.Size = UDim2.new(0, 0, 1, 0)
  fill.Parent = bar
  corner(fill, Spec.RADIUS.pill)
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
    bar.BackgroundColor3 = currentTheme().SliderRail
    fill.BackgroundColor3 = currentTheme().ProgressFill
  end
  return handle
end

function Elements.addButton(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  if type(config.Callback) ~= "function" then
    warn("[ExodusUi] AddButton precisa de um Callback.")
    return nil
  end
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  title.TextTruncate = Enum.TextTruncate.AtEnd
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
  title.Size = UDim2.new(1, -Spec.BUTTON_TITLE_INSET, 0, Spec.CARD_TITLE_H)
  if description then description.Size = UDim2.new(1, -Spec.BUTTON_TITLE_INSET, 0, Spec.CARD_DESC_H) end
  local actionIcon = Instance.new("Frame")
  actionIcon.Name = "ActionIcon"
  actionIcon.AnchorPoint = Vector2.new(1,.5)
  actionIcon.Position = UDim2.new(1, -Spec.BUTTON_ICON_OFFSET, 0.5, 0)
  actionIcon.Size = UDim2.fromOffset(Spec.ICON_SM, Spec.ICON_SM)
  actionIcon.BackgroundTransparency = 1
  actionIcon.Parent = card
  Assets.createIcon(actionIcon,config.Icon or "exodus.chevron")
  if not config.Icon then actionIcon.Rotation = -90 end
  local handle = {}
  handle.Instance = card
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
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
  end
  function handle:SetVisible(visible)
    card.Visible = visible ~= false
  end
  function handle:SetEnabled(enabled)
    handle._enabled = enabled ~= false
    title.TextTransparency = handle._enabled and 0 or theme.TransparencyTable.Disabled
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
    button.TextColor3 = Spec.textColor(button, currentTheme().Text)
  end
  return handle
end

function Elements.addLabel(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local label = Instance.new("TextLabel")
  label.Name = "Label"
  label.BackgroundTransparency = 1
  label.Text = config.Text or ""
  label.TextColor3 = Spec.textColor(label, theme.TextMuted)
  label.TextTransparency = theme.TransparencyTable.SecondaryText
  label.Font = Enum.Font.Gotham
  label.TextSize = Spec.TEXT.body
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextWrapped = true
  label.AutomaticSize = Enum.AutomaticSize.Y
  label.Size = UDim2.new(1, 0, 0, Spec.CARD_TITLE_H)
  label.Parent = parent
  ctx = Scope.attach(ctx, label)
  ctx.paints[1] = function()
    label.TextColor3 = Spec.textColor(label, currentTheme().TextMuted)
    label.TextTransparency = currentTheme().TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = label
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
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_BODY_Y)
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
    body.TextTransparency = currentTheme().TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = card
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
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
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
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
  end
  return handle
end

function Elements.addDisplay(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_BODY_Y)
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
    body.TextTransparency = currentTheme().TransparencyTable.SecondaryText
  end
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(1, 0)
    holder.Position = UDim2.new(1, -Spec.INSET, 0, Spec.DISPLAY_ICON_Y)
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Parent = card
    Assets.createIcon(holder, config.Icon)
  end
  local handle = {}
  handle.Instance = card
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
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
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
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
  end
  return handle
end

function Elements.addAlert(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = currentTheme()
  local alertType = config.Type or "info"
  local alertColor = alertType == "warn" and theme.Warning
    or (alertType == "error" and theme.Error or theme.ToastInfo)
  local card, title, description, ctx = makeCard(ctx, parent, config, Spec.CARD_H)
  card:SetAttribute("ExodusAlert", alertType)
  card.BackgroundColor3 = alertColor
  card.BackgroundTransparency = 0.85
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Position = UDim2.fromOffset(Spec.INSET, Spec.CARD_BODY_Y)
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
    body.TextTransparency = currentTheme().TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = card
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
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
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
    body.TextColor3 = Spec.textColor(body, currentTheme().TextMuted)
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
  line.Size = UDim2.new(1, 0, 0, Spec.LINE_H)
  line.Parent = parent
  ctx = Scope.attach(ctx, line)
  ctx.paints[1] = function()
    line.BackgroundColor3 = currentTheme().Divider
    line.BackgroundTransparency = line:FindFirstChild("Expand") and 1 or currentTheme().TransparencyTable.Divider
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
  track.Size = UDim2.fromOffset(Spec.CHECKBOX_TRACK, Spec.CHECKBOX_TRACK)
  track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, Theme.current.RadiusTable.Control)
  track:FindFirstChild("Thumb").Visible = false
  local mark = Instance.new("TextLabel")
  mark.Name = "Checkmark"
  mark.BackgroundTransparency = 1
  mark.Text = "✓"
  mark.TextSize = Spec.TEXT.mark
  mark.TextColor3 = Spec.textColor(mark, Theme.current.Checkmark)
  mark.Size = UDim2.fromScale(1, 1)
  mark.TextTransparency = handle.Value and 0 or 1
  mark.Parent = track
  local scoped = Scope.attach(ctx, handle.Instance)
  scoped.paints[1] = function() mark.TextColor3 = Spec.textColor(mark, Theme.current.Checkmark) end
  local motion = Motion.new(scoped.lifetime, ctx.animations)
  local markScale = Instance.new("UIScale")
  markScale.Scale = handle.Value and 1 or Spec.CHECKBOX_MARK_SCALE_OFF
  markScale.Parent = mark
  handle:OnChanged(function(value)
    motion:to(mark, { TextTransparency = value and 0 or 1 })
    motion:to(markScale, { Scale = value and 1 or Spec.CHECKBOX_MARK_SCALE_OFF })
  end)
  return handle
end

-- Exibe uma imagem (asset registrado ou rbxassetid://...) dentro de um
-- card, com titulo opcional. Sem estado: nao entra em ExodusUi.Options.
function Elements.addImage(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local size = config.Size
  if typeof(size) ~= "UDim2" then size = UDim2.fromOffset(Spec.IMAGE_DEFAULT_SIZE, Spec.IMAGE_DEFAULT_SIZE) end
  local height = Spec.CARD_H + size.Y.Offset
  local card, title, description, ctx = makeCard(ctx, parent, config, height)
  local holder = Instance.new("Frame")
  holder.Name = "Image"
  holder.BackgroundTransparency = 1
  holder.BorderSizePixel = 0
  holder.AnchorPoint = Vector2.new(0.5, 0)
  holder.Position = UDim2.new(0.5, 0, 0, description and Spec.CARD_GAP + Spec.CARD_TITLE_H + Spec.CARD_DESC_H + Spec.CARD_GAP or Spec.CARD_GAP + Spec.CARD_TITLE_H + Spec.CARD_GAP)
  holder.Size = size
  holder.Parent = card
  local function applyImage(value)
    for _, child in ipairs(holder:GetChildren()) do child:Destroy() end
    if type(value) ~= "string" or value == "" then return end
    if Assets.isRegistered(value) then
      -- Asset registrado: createIcon resolve e respeita Recolorable (so
      -- branco vira AccentLight; asset colorido nunca e tingido).
      Assets.createIcon(holder, value, { Size = UDim2.fromScale(1, 1) })
    else
      local image = Instance.new("ImageLabel")
      image.Name = "Icon"
      image.BackgroundTransparency = 1
      image.BorderSizePixel = 0
      image.Image = value
      image.ScaleType = Enum.ScaleType.Fit
      image.Size = UDim2.fromScale(1, 1)
      image.Parent = holder
    end
  end
  applyImage(config.Image)
  local handle = {}
  handle.Instance = card
  handle.Kind = "Image"
  handle.Value = config.Image or ""
  function handle:GetValue()
    return handle.Value
  end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    applyImage(handle.Value)
  end
  function handle:SetImage(imageValue)
    handle:SetValue(imageValue)
  end
  function handle:OnChanged(fn)
    return handle
  end
  function handle:SetTitle(text)
    title.Text = text or ""
  end
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then
      descriptionLabel.Text = text or ""
    end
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
  return handle
end

-- Espaco vazio, para dar respiro no layout sem gambiarra de Label.
function Elements.addSpacer(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local height = State.clampNumber(config.Height, 0, Spec.SPACER_MAX_H, Spec.GAP)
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
    handle.Value = State.clampNumber(value, 0, Spec.SPACER_MAX_H, handle.Value)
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
  if type(config) ~= "table" then config = {} end
  local handle = Elements.addNumber(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Stepper"
  local card = handle.Instance
  local scoped = Scope.attach(ctx, card)
  local box = card:FindFirstChild("Number")
  -- Respiro de 8px entre os botoes e o campo: menos (-138..-110),
  -- campo (-102..-48), mais (-40..-12).
  box.Position = UDim2.new(1, -(Spec.INSET + Spec.CONTROL_H + Spec.STEPPER_GAP), 0.5, 0)
  box.Size = UDim2.fromOffset(Spec.STEPPER_BOX_W, Spec.CONTROL_H)
  box.TextXAlignment = Enum.TextXAlignment.Center
  card:FindFirstChild("Title").Size = UDim2.new(1, -Spec.STEPPER_TITLE_INSET, 0, Spec.CARD_TITLE_H)
  local step = State.clampNumber(config.Step, 0.001, nil, 1)
  for index, delta in ipairs({ -step, step }) do
    local button = Instance.new("TextButton")
    button.Name = index == 1 and "Decrease" or "Increase"
    button.Text = index == 1 and "−" or "+"
    button.TextSize = Spec.TEXT.mark
    button.TextColor3 = Spec.textColor(button, Theme.current.Text)
    button.BackgroundColor3 = Theme.current.HeaderButton
    button.BorderSizePixel = 0
    button.AnchorPoint = Vector2.new(1, 0.5)
    button.Position = UDim2.new(1, index == 1 and -(Spec.INSET + Spec.CONTROL_H + Spec.STEPPER_GAP + Spec.STEPPER_BOX_W + Spec.STEPPER_GAP) or -Spec.INSET, 0.5, 0)
    button.Size = UDim2.fromOffset(Spec.CONTROL_H, Spec.CONTROL_H)
    button.Parent = card
    corner(button, Theme.current.RadiusTable.Control)
    connectClick(scoped, button, function()
      if handle._enabled then handle:SetValue(handle.Value + delta) end
    end)
    scoped.paints[1] = function()
      button.TextColor3 = Spec.textColor(button, Theme.current.Text)
      button.BackgroundColor3 = Theme.current.HeaderButton
    end
  end
  return handle
end

return Elements
