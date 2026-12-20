--!optimize 2
local Motion = require(script.Parent.Parent.core.motion)
local Scope = require(script.Parent.Parent.core.scope)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Theme = require(script.Parent.Parent.theme.theme)
local Controls = require(script.Parent.controls)

local Mini = {}

function Mini.create(ctx, id, config)
  if config ~= nil and type(config) ~= "table" then return nil end
  config = table.clone(config or {})
  local theme = ctx.theme
  local Assets, Overlay = ctx.assets, ctx.overlay
  local panel = config.Shape == "panel" or (config.Shape == nil and config.Action == true)
  local function option(binding)
    local handle = type(binding) == "string" and ctx.lib.Options[binding] or binding
    if type(handle) == "table" and handle.Id and ctx.lib.Options[handle.Id] == handle and not handle._destroyed then
      return handle
    end
    return nil
  end
  local bound = option(config.Bind)
  local choices = config.States
  if choices ~= nil then
    if type(choices) ~= "table" or #choices == 0 then return nil end
    local valueSet, copy = {}, {}
    for index, choice in ipairs(choices) do
      if type(choice) ~= "table" or choice.Value == nil or valueSet[choice.Value]
        or (type(choice.Value) == "number" and not (math.abs(choice.Value) < math.huge)) then return nil end
      valueSet[choice.Value] = true
      copy[index] = table.clone(choice)
    end
    choices = copy
  end
  local function choiceIndex(value)
    if choices then
      for index, choice in ipairs(choices) do
        if choice.Value == value then return index end
      end
    end
    return nil
  end
  if bound and ((choices and not choiceIndex(bound.Value)) or (not choices and type(bound.Value) ~= "boolean")) then
    warn("[ExodusUi] Bind incompatível com a Mini UI " .. id)
    return nil
  end
  if config.Bind ~= nil and not bound then return nil end
  local action = config.Action == true
  local stateful = not action and (panel or config.Shape == "pill" or bound ~= nil or choices ~= nil or config.Default ~= nil)
  local circle = config.Shape == "circle"
  local pill = config.Shape == "pill"
  local square = config.Square == true or not (circle or pill or panel)
  local size = State.clampNumber(config.Size, 40, 256, Spec.MINI_SIZE)
  local width = panel and size * 3.5 or (pill and size * 3 or size)
  local height = panel and size * 2 or size
  width = State.clampNumber(config.Width, 28, 512, width)
  height = State.clampNumber(config.Height, 28, 384, height)
  local factor = State.clampNumber(config.Scale, 0.5, 2, 1)
  local transparency = State.clampNumber(config.Transparency, 0, 1, 0)
  local cornerRadius = typeof(config.CornerRadius) == "number" and State.clampNumber(config.CornerRadius, 0, 999, 0) or nil
  local locked = config.Locked == true
  local invisible = config.Invisible == true
  local color = config.Color
  local stateColors = {}
  local value = config.Default == true
  if choices then
    local index = choiceIndex(config.Default) or 1
    value = choices[index].Value
  end
  if bound then value = bound.Value end

  local root = Instance.new(ctx.animations and "CanvasGroup" or "Frame")
  root.Name = "Mini_" .. tostring(id)
  root.BackgroundColor3 = theme.MiniPanel
  root.BorderSizePixel = 0
  root.Size = UDim2.fromOffset(width * factor, height * factor)
  root.Position = typeof(config.Position) == "UDim2" and config.Position or UDim2.fromOffset(16, 98)
  root.Visible = false
  local corner = Controls.corner(root, theme.RadiusTable.MiniPanel)
  Motion.outline(root, theme.Outline)
  root.Parent = ctx.auxiliary
  local scope = Scope.attach(ctx, root)
  local life = scope.lifetime
  -- UMA instancia de Motion para a mini inteira: pressao e reveal
  -- animam o mesmo GroupTransparency da raiz, e com duas instancias
  -- nenhum cancelava o tween do outro — o fade era sobrescrito e a
  -- mini ficava presa meio transparente (ou sem fade nenhum).
  local motion = Motion.new(life, ctx.animations)
  if config.Acrylic ~= false then Theme.acrylic(root, theme) end

  local header
  if panel then
    header = Instance.new("TextLabel")
    header.Name = "DragHeader"
    header.BackgroundColor3 = theme.MiniHeader
    header.BorderSizePixel = 0
    header.Size = UDim2.new(1, 0, 0.28, 0)
    header.Text = config.Title or tostring(id)
    header.Font = Enum.Font.GothamBold
    header.TextTruncate = Enum.TextTruncate.AtEnd
    header.TextSize = 13
    header.Active = true
    header.Parent = root
    Motion.outline(header, theme.Outline)
  end

  local button = Instance.new("TextButton")
  button.Name = "ActionButton"
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.TextTruncate = Enum.TextTruncate.AtEnd
  button.TextScaled = true
  button.Size = panel and UDim2.new(1, -2 * Spec.MINI_PADDING, 0.72, -2 * Spec.MINI_PADDING) or UDim2.fromScale(1, 1)
  button.Position = panel and UDim2.new(0, Spec.MINI_PADDING, 0.28, Spec.MINI_PADDING) or UDim2.fromOffset(0, 0)
  local buttonCorner = Controls.corner(button, theme.RadiusTable.Control)
  if panel then
    Motion.outline(button, theme.Outline)
    button:SetAttribute("FeedbackSurface", "Button")
  else
    button:SetAttribute("FeedbackSurface", "Parent")
  end
  button.Parent = root
  local textSize = Instance.new("UITextSizeConstraint")
  textSize.MaxTextSize = panel and 28 or 15
  textSize.MinTextSize = 9
  textSize.Parent = button
  local icon
  local function updateIcon(value)
    if icon then
      icon:Destroy()
      icon = nil
    end
    if not value then return end
    icon = Instance.new("Frame")
    icon.BackgroundTransparency = 1
    icon.AnchorPoint = Vector2.new(.5, .5)
    icon.Position = UDim2.fromScale(.5, .5)
    icon.Size = UDim2.fromOffset(24, 24)
    Assets.createIcon(icon, value)
    icon.Parent = button
  end
  if not panel and not stateful then updateIcon(config.Icon) end

  local mini = { Id = id, Instance = root, Button = button, Header = header, _lifetime = life }
  local shown, held, moved = false, nil, false
  local pressLife, cancelDrag
  local enabled = true
  local dragging = false
  local settings
  local syncing = false
  local function sync(key, setting)
    if not settings or not settings[key] or syncing then return end
    syncing = true
    settings[key]:SetValue(setting)
    syncing = false
  end
  local function paint()
    local selected = choices and choices[choiceIndex(value)]
    local caption = config.Title or tostring(id)
    local stateText = selected and (selected.Text or tostring(selected.Value)) or (value and "ON" or "OFF")
    local text = config.ActionText or caption
    if stateful then text = panel and stateText or (caption .. "\n" .. stateText) end
    local oldText = button.Text
    button.Text = icon and "" or text
    if oldText ~= button.Text and motion.Enabled and not invisible then button.TextTransparency = 0.18 end
    local tint = stateColors[value] or color or (selected and selected.Color)
    if typeof(tint) ~= "Color3" then
      tint = stateful and (value == true and theme.MiniButtonOn or theme.MiniButtonOff) or theme.HeaderButton
    end
    if header then
      header.BackgroundColor3 = theme.MiniHeader
      header.TextColor3 = Spec.textColor(header, theme.TextMuted)
      header.TextTransparency = invisible and 1 or theme.TransparencyTable.SecondaryText
      motion:to(header, { BackgroundTransparency = invisible and 1 or transparency })
    end
    root.BackgroundColor3 = theme.MiniPanel
    root.BackgroundTransparency = panel and (invisible and 1 or transparency) or 1
    -- Invisivel: some visualmente, mas a hitbox continua — o botao
    -- segue clicavel e arrastavel. O contorno some junto (o reveal
    -- respeita NoOutline e nao o reexibe).
    root:SetAttribute("NoOutline", invisible)
    button:SetAttribute("NoOutline", invisible)
    if header then header:SetAttribute("NoOutline", invisible) end
    local edgeTransparency = invisible and 1 or (shown and 0.46 or 1)
    local rootEdge = root:FindFirstChildOfClass("UIStroke")
    if rootEdge then rootEdge.Transparency = edgeTransparency end
    local buttonEdge = button:FindFirstChildOfClass("UIStroke")
    if buttonEdge then buttonEdge.Transparency = edgeTransparency end
    if header then
      local headerEdge = header:FindFirstChildOfClass("UIStroke")
      if headerEdge then headerEdge.Transparency = edgeTransparency end
    end
    if icon then icon.Visible = not invisible end
    button.Interactable = enabled and shown
    motion:to(button, {
      BackgroundColor3 = tint,
      BackgroundTransparency = invisible and 1 or transparency,
      TextColor3 = Spec.textColor(button, theme.MiniText),
      TextTransparency = invisible and 1 or (enabled and 0 or (theme.TransparencyTable.Disabled or 0.6)),
    })
  end
  local requestedPosition = root.Position
  local function place(position, widthOnScreen, heightOnScreen)
    local viewport = ctx.auxiliary.AbsoluteSize
    root.Position = UDim2.fromOffset(
      math.clamp(position.X.Scale * viewport.X + position.X.Offset, 0, math.max(0, viewport.X - widthOnScreen)),
      math.clamp(position.Y.Scale * viewport.Y + position.Y.Offset, 0, math.max(0, viewport.Y - heightOnScreen)))
  end
  local function resize()
    local viewport = ctx.auxiliary.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local newWidth = math.min(width * factor, viewport.X - math.min(16, viewport.X - 1))
    local newHeight = math.min(height * factor, viewport.Y - math.min(16, viewport.Y - 1))
    place(requestedPosition, newWidth, newHeight)
    motion:to(root, { Size = UDim2.fromOffset(newWidth, newHeight) })
  end
  life:connect(ctx.auxiliary:GetPropertyChangedSignal("AbsoluteSize"), resize)
  local function appearance()
    -- Raio explicito vence a forma; sem ele, a forma decide: quadrado
    -- usa o raio quadrado, painel o raio do painel, resto e redondo
    -- (0.5 = pilula/circulo).
    local radius = cornerRadius ~= nil and UDim.new(0, cornerRadius)
      or (square and UDim.new(0, Spec.RADIUS.square)
      or (panel and UDim.new(0, theme.RadiusTable.MiniPanel) or UDim.new(0.5, 0)))
    motion:to(corner, { CornerRadius = radius })
    motion:to(buttonCorner, { CornerRadius = panel and UDim.new(0, theme.RadiusTable.Control) or radius })
  end

  function mini:SetTextColor(textColor, role)
    Spec.setTextColor(root, textColor, role)
    paint()
  end
  -- Troca o titulo em runtime (a mini pill mostra titulo + estado).
  function mini:SetText(text)
    config.Title = tostring(text or "")
    if header then header.Text = config.Title end
    paint()
  end
  mini.SetTitle = mini.SetText
  function mini:SetIcon(value)
    if panel or stateful or (value ~= nil and type(value) ~= "string") then return false end
    updateIcon(value)
    paint()
    return true
  end
  function mini:SetVisible(show)
    if show == false then self:Hide() else self:Show() end
  end
  -- Desabilita o botao: sem clique e com o texto apagado.
  function mini:SetEnabled(nextEnabled)
    enabled = nextEnabled ~= false
    paint()
  end
  function mini:IsEnabled() return enabled end
  function mini:GetState() return value end
  function mini:SetState(nextValue)
    if choices then
      if not choiceIndex(nextValue) then return false end
    else
      nextValue = nextValue == true
    end
    if bound then
      return bound:SetValue(nextValue)
    elseif value ~= nextValue then
      value = nextValue
      paint()
    end
    return true
  end
  function mini:SetColor(nextColor, forState)
    if nextColor ~= nil and typeof(nextColor) ~= "Color3" then return end
    if forState == nil then
      color = nextColor
      sync("Color", color or theme.HeaderButton)
    elseif choiceIndex(forState) then
      stateColors[forState] = nextColor
    else
      return
    end
    paint()
  end
  function mini:SetPosition(position)
    if typeof(position) == "UDim2" then
      requestedPosition = position
      place(position, root.Size.X.Offset, root.Size.Y.Offset)
    end
  end
  function mini:SetDimensions(newWidth, newHeight)
    width = State.clampNumber(newWidth, 28, 512, width)
    height = State.clampNumber(newHeight, 28, 384, height)
    resize()
    sync("Width", math.round(width))
    sync("Height", math.round(height))
  end
  function mini:SetSize(newSize)
    newSize = State.clampNumber(newSize, 28, 256, size)
    size = newSize
    local desiredWidth = panel and size * 3.5 or (pill and size * 3 or size)
    local desiredHeight = panel and size * 2 or size
    mini:SetDimensions(desiredWidth, desiredHeight)
  end
  function mini:SetScale(newScale)
    factor = State.clampNumber(newScale, 0.5, 2, factor)
    resize()
    sync("Scale", math.round(factor * 100))
  end
  function mini:SetTransparency(amount)
    transparency = State.clampNumber(amount, 0, 1, transparency)
    paint()
    sync("Transparency", math.round(transparency * 100))
  end
  function mini:SetSquare(enabled)
    square = enabled == true
    appearance()
    sync("Square", square)
  end
  -- Raio do canto explicito, em px: vence a forma. Sem numero, volta
  -- a ser a forma que decide.
  function mini:SetCornerRadius(radius)
    if typeof(radius) == "number" then
      cornerRadius = State.clampNumber(radius, 0, 999, cornerRadius)
      sync("CornerRadius", math.round(cornerRadius))
    else
      cornerRadius = nil
    end
    appearance()
  end
  -- Invisivel visualmente, clicavel: some tudo (fundo, texto, icone,
  -- contorno) mas a hitbox continua — da pra clicar e arrastar.
  function mini:SetInvisible(nextInvisible)
    invisible = nextInvisible == true
    paint()
    sync("Invisible", invisible)
  end
  function mini:IsInvisible() return invisible end

  local miniPress, miniRelease = Motion.press(motion, button, panel and .975 or .955)

  local function release()
    if not held then return end
    held = nil
    if pressLife then
      pressLife:destroy()
      pressLife = nil
    end
    miniRelease()
    if type(config.OnRelease) == "function" then pcall(config.OnRelease) end
  end
  function mini:Show()
    if life._destroyed or shown or ctx.window._closing then return end
    shown = true
    button.Interactable = enabled
    -- Entrada com fade + escala 0.96 -> 1 (Motion.Duration.Surface = 0.32).
    Motion.reveal(motion, root, true)
  end
  function mini:Hide(done)
    if life._destroyed or (not shown and not root.Visible) then
      if done then done() end
      return
    end
    shown = false
    button.Interactable = false
    if cancelDrag then cancelDrag() end
    release()
    Motion.reveal(motion, root, false, done)
  end
  function mini:Toggle()
    if shown then mini:Hide() else mini:Show() end
  end

  local input = game:GetService("UserInputService")
  local dragStart, initial
  local function canInteract()
    return shown and not Overlay.busy() and not life._destroyed and not ctx.window._closing
  end
  -- Arrastar: delta em pixels direto (nao ha UIScale acima da mini; o
  -- AutoScale so escala o painel da janela), travado na tela.
  cancelDrag = Controls.drag(life, header or button, function(event)
    moved = false
    if locked or config.Movable == false or not canInteract() then return false end
    dragStart, initial = event.Position, root.Position
    return true
  end, function(event)
    if not canInteract() then return end
    local dx, dy = event.Position.X - dragStart.X, event.Position.Y - dragStart.Y
    if not moved and dx * dx + dy * dy < 36 then return end
    moved = true
    dragging = true
    if not panel then release() end
    local viewport = ctx.auxiliary.AbsoluteSize
    local sizeOnScreen = root.AbsoluteSize
    local x = math.clamp(initial.X.Scale * viewport.X + initial.X.Offset + dx, 0, math.max(0, viewport.X - sizeOnScreen.X))
    local y = math.clamp(initial.Y.Scale * viewport.Y + initial.Y.Offset + dy, 0, math.max(0, viewport.Y - sizeOnScreen.Y))
    requestedPosition = UDim2.fromOffset(x, y)
    root.Position = requestedPosition
  end, function(cancelled)
    if not dragging then return end
    dragging = false
    if not cancelled and type(config.OnDragEnd) == "function" then pcall(config.OnDragEnd, root.Position) end
  end)
  function mini:IsDragging() return dragging end
  function mini:SetLocked(enabled)
    locked = enabled == true
    if locked then cancelDrag() end
    sync("Locked", locked)
  end
  function mini:IsLocked() return locked end

  life:connect(button.InputBegan, function(event)
    local kind = event.UserInputType
    if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch and event.KeyCode ~= Enum.KeyCode.ButtonA then return end
    if not canInteract() or not enabled or held then return end
    moved = false
    held = event
    pressLife = life:child()
    pressLife:connect(input.InputEnded, function(ended)
      if ended == held or (kind == Enum.UserInputType.MouseButton1 and ended.UserInputType == kind) then release() end
    end)
    pressLife:connect(input.WindowFocusReleased, release)
    miniPress()
    if type(config.OnPress) == "function" then pcall(config.OnPress, event) end
  end)
  life:connect(button.Activated, function()
    if not canInteract() or not enabled or moved then
      moved = false
      return
    end
    if stateful then
      if choices then
        mini:SetState(choices[(choiceIndex(value) or 0) % #choices + 1].Value)
      else
        mini:SetState(not value)
      end
    end
    if type(config.Callback) == "function" then pcall(config.Callback, value) end
  end)

  function mini:AddSettings(container, prefix)
    if settings then return settings end
    prefix = prefix or ("Mini." .. tostring(id))
    local keys = { "Square", "Scale", "Transparency", "Color", "Locked", "Invisible", "CornerRadius", "Width", "Height" }
    for _, key in ipairs(keys) do
      if ctx.lib.Options[prefix .. "." .. key] then
        warn("[ExodusUi] Configuração de mini duplicada: " .. prefix .. "." .. key)
        return nil
      end
    end
    settings = {}
    local function add(method, key, properties, setter)
      properties.Callback = function(setting)
        if not syncing then setter(mini, setting) end
      end
      local option = container[method](container, prefix .. "." .. key, properties)
      settings[key] = option
      if option then life:onDestroy(function() option:Destroy() end) end
    end
    add("AddToggle", "Square", { Title = "Cantos quadrados", Default = square }, mini.SetSquare)
    add("AddSlider", "Scale", { Title = "Tamanho", Default = math.round(factor * 100), Min = 50, Max = 200, Suffix = "%" },
      function(self, percent) self:SetScale(percent / 100) end)
    add("AddSlider", "Transparency", { Title = "Transparência", Default = math.round(transparency * 100), Min = 0, Max = 100, Suffix = "%" },
      function(self, percent) self:SetTransparency(percent / 100) end)
    add("AddColorpicker", "Color", { Title = "Cor", Default = color or theme.HeaderButton }, mini.SetColor)
    add("AddToggle", "Locked", { Title = "Travar posição", Default = locked }, mini.SetLocked)
    add("AddToggle", "Invisible", { Title = "Invisível (segue clicável)", Default = invisible }, mini.SetInvisible)
    local shapeRadiusPx = square and Spec.RADIUS.square
      or (panel and theme.RadiusTable.MiniPanel or math.floor(math.min(width, height) / 2))
    add("AddSlider", "CornerRadius", { Title = "Raio do canto", Default = cornerRadius ~= nil and math.round(cornerRadius) or shapeRadiusPx, Min = 0, Max = 48, Suffix = "px" },
      function(self, radius) self:SetCornerRadius(radius) end)
    add("AddSlider", "Width", { Title = "Largura", Default = math.round(width), Min = 28, Max = 512, Suffix = "px" },
      function(self, newWidth) self:SetDimensions(newWidth, height) end)
    add("AddSlider", "Height", { Title = "Altura", Default = math.round(height), Min = 28, Max = 384, Suffix = "px" },
      function(self, newHeight) self:SetDimensions(width, newHeight) end)
    return settings
  end

  if bound then
    life:add(bound:Subscribe(function(nextValue)
      if not choices or choiceIndex(nextValue) then
        value = nextValue
        paint()
      end
    end))
  end
  local visibility = option(config.VisibleWhen)
  if visibility then
    life:add(visibility:Subscribe(function(visible)
      if visible == true then mini:Show() else mini:Hide() end
    end))
  end
  scope.paints[1] = function()
    paint()
    appearance()
  end
  life:onDestroy(release)
  life:onDestroy(function() root:Destroy() end)
  function mini:Destroy() life:destroy() end
  if config.TextColor then mini:SetTextColor(config.TextColor) else paint() end
  if config.TitleColor then mini:SetTextColor(config.TitleColor, "DragHeader") end
  appearance()
  resize()
  if (visibility and visibility.Value == true) or (not visibility and config.Visible == true) then mini:Show() end
  if bound and bound._lifetime then
    local sourceRemoved = function()
      if not life._destroyed then mini:SetEnabled(false) end
    end
    bound._lifetime:onDestroy(sourceRemoved)
    life:onDestroy(function() bound._lifetime:remove(sourceRemoved) end)
  end
  return mini
end

return Mini
