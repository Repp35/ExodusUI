--!optimize 2
local Motion = require(script.Parent.Parent.core.motion)
local Pointer = require(script.Parent.Parent.core.pointer)
local Scope = require(script.Parent.Parent.core.scope)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Layout = require(script.Parent.Parent.foundation.layout)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Controls = require(script.Parent.controls)
local Overlay = require(script.Parent.overlay)

local Mini = {}

function Mini.create(ctx, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local panel = config.Shape == "panel" or (config.Shape == nil and config.Action == true)
  local bound = ctx.lib.Options[config.Bind]
  local choices = config.States
  if type(choices) ~= "table" or #choices == 0 then choices = nil end
  local function choiceIndex(value)
    if choices then
      for index, choice in ipairs(choices) do
        if choice.Value == value then return index end
      end
    end
  end
  if bound and ((choices and not choiceIndex(bound.Value)) or (not choices and type(bound.Value) ~= "boolean")) then
    bound = nil
  end
  local action = config.Action == true
  local stateful = not action
  -- Forma (6.1): quadrado por padrao, 48x48. Pilula so sob demanda
  -- (Shape = "pill" ou SetShape("Pill")). Antes, mini com estado sem
  -- Shape virava pilula (144x48); agora vira quadrado.
  local shape = config.Shape
  if shape ~= "pill" and shape ~= "circle" and shape ~= "panel" then shape = "square" end
  if config.Square == true and shape ~= "panel" then shape = "square" end
  local pill = shape == "pill"
  local square = shape == "square"
  local size = State.clampNumber(config.Size, Spec.MINI_MIN, Spec.MINI_MAX, Spec.MINI_SIZE)
  local width = panel and size * Spec.MINI_PANEL_W_FACTOR or (pill and size * Spec.MINI_PILL_W_FACTOR or size)
  local height = panel and size * Spec.MINI_PANEL_H_FACTOR or size
  width = State.clampNumber(config.Width, Spec.MINI_MIN, Spec.MINI_MAX_W, width)
  height = State.clampNumber(config.Height, Spec.MINI_MIN, Spec.MINI_MAX_H, height)
  local factor = State.clampNumber(config.Scale, 0.5, 2, 1)
  local transparency = State.clampNumber(config.Transparency, 0, 1, 0)
  local cornerRadius = typeof(config.CornerRadius) == "number" and State.clampNumber(config.CornerRadius, 0, Spec.RADIUS.pill, 0) or nil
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

  local root = Instance.new("Frame")
  root.Name = "Mini_" .. tostring(id)
  root.BackgroundColor3 = theme.MiniPanel
  root.BorderSizePixel = 0
  root.Size = UDim2.fromOffset(width * factor, height * factor)
  root.Position = typeof(config.Position) == "UDim2" and config.Position or UDim2.fromOffset(Spec.MINI_DEFAULT_X, Spec.MINI_DEFAULT_Y)
  root.Visible = false
  root.ZIndex = Spec.LAYER.Mini
  local corner = Controls.corner(root, theme.RadiusTable.MiniPanel)
  Motion.outline(root, true)
  root.Parent = ctx.gui
  local scope = Scope.attach(ctx, root)
  local life = scope.lifetime
  local motion = Motion.new(life, ctx.animations)
  if config.Acrylic ~= false and not invisible then Theme.blur(root, life) end

  local header, headerGradient
  if panel then
    -- A faixa superior pertence ao próprio fundo arredondado. UICorner
    -- não recorta os filhos, então o título não pode desenhar outro fundo.
    headerGradient = Instance.new("UIGradient")
    headerGradient.Rotation = 90
    headerGradient.Parent = root
    header = Instance.new("TextLabel")
    header.Name = "DragHeader"
    header.BackgroundTransparency = 1
    header.BorderSizePixel = 0
    header.Size = UDim2.new(1, 0, Spec.MINI_HEADER_H, 0)
    header.Text = config.Title or tostring(id)
    header.Font = Enum.Font.GothamBold
    header.TextTruncate = Enum.TextTruncate.AtEnd
    header.TextSize = Spec.TEXT.control
    header.Active = true
    header.Parent = root
  end

  local button = Instance.new("TextButton")
  button.Name = "ActionButton"
  button.BorderSizePixel = 0
  button.Font = Enum.Font.GothamBold
  button.TextTruncate = Enum.TextTruncate.AtEnd
  button.TextScaled = true
  button.Size = panel and UDim2.new(1, -2 * Spec.MINI_BUTTON_SIDE_PAD, 1 - Spec.MINI_HEADER_H, -Spec.MINI_BUTTON_BOTTOM_PAD) or UDim2.fromScale(1, 1)
  button.Position = panel and UDim2.new(0, Spec.MINI_BUTTON_SIDE_PAD, Spec.MINI_HEADER_H, Spec.MINI_BUTTON_TOP_PAD) or UDim2.fromOffset(0, 0)
  local buttonCorner = Controls.corner(button, theme.RadiusTable.Control)
  if panel then
    Motion.outline(button)
  else
    -- A raiz já cobre toda a superfície do botão.
    button:SetAttribute("FeedbackSurface", "Parent")
  end
  button.Parent = root
  if not panel then
    life:connect(button:GetPropertyChangedSignal("BackgroundColor3"), function()
      root:SetAttribute("ExodusOutlineSource", button.BackgroundColor3)
    end)
  end
  local textSize = Instance.new("UITextSizeConstraint")
  textSize.MaxTextSize = panel and Spec.MINI_TEXT_MAX_PANEL or Spec.MINI_TEXT_MAX
  textSize.MinTextSize = Spec.MINI_TEXT_MIN
  textSize.Parent = button
  local icon
  if config.Icon and not panel then
    icon = Instance.new("Frame")
    icon.BackgroundTransparency = 1
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.fromOffset(Spec.ICON_LG, Spec.ICON_LG)
    icon.Parent = button
    Assets.createIcon(icon, config.Icon)
  end

  local mini = { Id = id, Instance = root, Button = button, Header = header }
  local shown, held, moved = false, nil, false
  local cancelDrag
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
    if oldText ~= button.Text and motion.Enabled and not invisible then
      button.TextTransparency = math.max(button.TextTransparency, Motion.TextPulse)
    end
    local tint = stateColors[value] or color or (selected and selected.Color)
    if typeof(tint) ~= "Color3" then
      tint = stateful and (value == true and theme.MiniButtonOn or theme.MiniButtonOff) or theme.HeaderButton
    end
    if header then
      headerGradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, theme.MiniHeader),
        ColorSequenceKeypoint.new(Spec.MINI_HEADER_H, theme.MiniHeader),
        ColorSequenceKeypoint.new(Spec.MINI_HEADER_H + 0.001, theme.MiniPanel),
        ColorSequenceKeypoint.new(1, theme.MiniPanel),
      })
      header.TextColor3 = Spec.textColor(header, theme.TextMuted)
      header.TextTransparency = invisible and 1 or theme.TransparencyTable.SecondaryText
    end
    root.BackgroundColor3 = panel and Color3.new(1, 1, 1) or theme.MiniPanel
    root.BackgroundTransparency = panel and (invisible and 1 or transparency) or 1
    -- Invisivel: some visualmente, mas a hitbox continua — o botao
    -- segue clicavel e arrastavel. O contorno some junto (o reveal
    -- respeita NoOutline e nao o reexibe).
    root:SetAttribute("NoOutline", invisible)
    button:SetAttribute("NoOutline", invisible)
    local edgeTransparency = invisible and 1 or Spec.OUTLINE_TRANSPARENCY
    local rootEdge = root:FindFirstChildOfClass("UIStroke")
    if panel then root:SetAttribute("ExodusOutlineSource", theme.MiniPanel) end
    if rootEdge then
      rootEdge.Enabled = not invisible
      rootEdge.Transparency = invisible and 1 or Spec.OUTLINE_TRANSPARENCY
    end
    local buttonEdge = button:FindFirstChildOfClass("UIStroke")
    if buttonEdge then
      buttonEdge.Enabled = not invisible
      buttonEdge.Transparency = edgeTransparency
    end
    if icon then icon.Visible = not invisible end
    button.Interactable = enabled and shown
    motion:to(button, {
      BackgroundColor3 = tint,
      BackgroundTransparency = invisible and 1 or transparency,
      TextColor3 = Spec.textColor(button, theme.MiniText),
      TextTransparency = invisible and 1 or (enabled and 0 or (theme.TransparencyTable.Disabled or 0.6)),
    }, (invisible or not root.Visible) and 0 or nil)
  end
  function mini:Fit(w,h)
    if config.AllowOffscreen == true or dragging then return end
    local viewport = ctx.gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local visible = config.AllowOffscreen == "partial" and Spec.MINI_DRAG_VISIBLE or nil
    local position = Layout.bounds(root.Position, viewport, w or root.Size.X.Offset, h or root.Size.Y.Offset, nil, visible)
    if position then Motion.returnToBounds(motion, root, position) end
    return position
  end
  local function resize()
    local viewport = ctx.gui.AbsoluteSize
    local newWidth = math.min(width * factor, math.max(Spec.MINI_MIN, viewport.X - Spec.MINI_EDGE_MARGIN))
    local newHeight = math.min(height * factor, math.max(Spec.MINI_MIN, viewport.Y - Spec.MINI_EDGE_MARGIN))
    motion:to(root, { Size = UDim2.fromOffset(newWidth, newHeight) })
    mini:Fit(newWidth,newHeight)
  end
  life:connect(ctx.gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
  local function appearance()
    -- Raio explicito vence a forma; sem ele, a forma decide: quadrado
    -- usa o raio da mini quadrada (12, mais arredondado que o quadrado
    -- comum de 5), painel o raio do painel, resto e redondo (0.5 =
    -- pilula/circulo).
    local radius = cornerRadius ~= nil and UDim.new(0, cornerRadius)
      or (square and UDim.new(0, Spec.RADIUS.miniSquare)
      or (panel and UDim.new(0, theme.RadiusTable.MiniPanel) or UDim.new(0.5, 0)))
    motion:to(corner, { CornerRadius = radius })
    motion:to(buttonCorner, { CornerRadius = panel and UDim.new(0, theme.RadiusTable.Control) or radius })
  end
  -- Troca a forma em runtime (6.1): "square", "pill" ou "circle".
  -- Painel nao muda por aqui (o header so existe na criacao). Recalcula
  -- largura/altura da forma e o raio do canto.
  local function applyShape(newShape)
    if newShape ~= "square" and newShape ~= "pill" and newShape ~= "circle" then return false end
    if panel then return false end
    shape = newShape
    pill = shape == "pill"
    square = shape == "square"
    width = pill and size * Spec.MINI_PILL_W_FACTOR or size
    height = size
    appearance()
    resize()
    return true
  end
  function mini:SetShape(newShape)
    if type(newShape) == "string" then newShape = string.lower(newShape) end
    applyShape(newShape)
  end
  function mini:GetShape() return shape end

  function mini:SetTextColor(textColor, role)
    Spec.setTextColor(root, textColor, role)
    paint()
  end
  -- Troca o titulo em runtime (a mini pill mostra titulo + estado).
  function mini:SetText(text)
    config.Title = text or ""
    if header then header.Text = config.Title end
    paint()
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
      if not choiceIndex(nextValue) then return end
    else
      nextValue = nextValue == true
    end
    if bound then
      bound:SetValue(nextValue)
    elseif value ~= nextValue then
      value = nextValue
      paint()
    end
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
    if typeof(position) == "UDim2" then motion:to(root, {Position=position}, 0) mini:Fit() end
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
    if panel then
      -- Painel nao muda de forma; SetSquare so muda o raio do canto
      -- (comportamento antigo), agora para o raio da mini quadrada.
      square = enabled == true
      appearance()
    elseif enabled == true then
      mini:SetShape("square")
    elseif shape == "square" then
      mini:SetShape("pill")
    end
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
    local nextValue = nextInvisible == true
    if invisible ~= nextValue then
      -- Finaliza o fade corrente antes de trocar as opacidades base.
      -- Assim nenhuma animação antiga restaura um fundo ou contorno.
      if root.Visible then Motion.reveal(motion, root, shown, nil, nil, 0) end
      invisible = nextValue
      local blur = root:FindFirstChild("ExodusBlur")
      if invisible and blur then blur:Destroy()
      elseif not invisible and config.Acrylic ~= false then Theme.blur(root, life) end
      paint()
    end
    sync("Invisible", invisible)
  end
  function mini:IsInvisible() return invisible end

  -- Pressao da mini (6.2): so a escala (0.96), sem transparencia — a
  -- mini permanece opaca no clique. A entrada/saida com fade e escala
  -- vem do Motion.reveal em Show()/Hide().
  local miniPress, miniRelease = Motion.pressScale(motion, root, Spec.PRESS_SCALE)

  local function release()
    if not held then return end
    held = nil
    miniRelease()
    if type(config.OnRelease) == "function" then pcall(config.OnRelease) end
  end
  function mini:_present(startup)
    if not shown or life._destroyed then return end
    button.Interactable = enabled
    local duration = startup and Motion.Duration.FloatingIntro or Motion.Duration.MiniReveal
    Motion.reveal(motion, root, true, nil, nil, invisible and 0 or duration, nil, nil, startup and not invisible)
  end
  local function syncVisibility()
    if mini.ConfigToggle and mini.ConfigToggle.Value ~= shown then mini.ConfigToggle:SetValue(shown) end
    local source = ctx.lib.Options[config.VisibleWhen]
    if source and type(source.Value) == "boolean" and source.Value ~= shown then source:SetValue(shown) end
  end
  function mini:Show()
    if life._destroyed or ctx.window._closing or shown then return end
    shown = true
    syncVisibility()
    if not ctx.window._mountPending and not ctx.window._introMount then mini:_present() end
  end
  function mini:Hide()
    if not shown then return end
    shown = false
    if not ctx.window._closing then syncVisibility() end
    if cancelDrag then cancelDrag() end
    button.Interactable = false
    release()
    if root.Visible then Motion.reveal(motion, root, false, nil, nil, invisible and 0 or Motion.Duration.MiniReveal) end
  end
  function mini:SetVisible(visible)
    if visible then self:Show() else self:Hide() end
  end
  function mini:Toggle()
    if shown then mini:Hide() else mini:Show() end
  end

  local input = game:GetService("UserInputService")
  local dragStart, initial
  local function canInteract()
    return shown and not Overlay.busy() and not life._destroyed
  end
  -- O arraste permite cruzar a borda. Fit aplica o retorno ao soltar.
  cancelDrag = Controls.drag(life, header or button, function(event)
    moved = false
    if locked or config.Movable == false or not canInteract() then return false end
    dragStart, initial = event.Position, root.Position
    motion:to(root, {Position=initial}, 0)
  end, function(event)
    if not canInteract() then return end
    local dx, dy = event.Position.X - dragStart.X, event.Position.Y - dragStart.Y
    if not moved and dx * dx + dy * dy < Spec.DRAG_START_SQ then return end
    moved = true
    dragging = true
    if not panel then release() end
    local position = initial + UDim2.fromOffset(dx, dy)
    if config.AllowOffscreen ~= true then
      local viewport = ctx.gui.AbsoluteSize
      position = UDim2.fromOffset(position.X.Scale * viewport.X + position.X.Offset,
        position.Y.Scale * viewport.Y + position.Y.Offset)
      position = Layout.bounds(position, viewport, root.Size.X.Offset, root.Size.Y.Offset, nil,
        Spec.MINI_DRAG_VISIBLE) or position
    end
    motion:to(root, {Position=position}, 0)
  end, function()
    local wasDragging = dragging
    dragging = false
    local position = mini:Fit() or root.Position
    if wasDragging and type(config.OnDragEnd) == "function" then pcall(config.OnDragEnd, position) end
  end)
  function mini:IsDragging() return dragging end
  function mini:SetLocked(enabled)
    locked = enabled == true
    if locked then cancelDrag() end
    sync("Locked", locked)
  end
  function mini:IsLocked() return locked end

  local function press(event)
    moved = false
    if not enabled or not canInteract() or held then return end
    held = event
    miniPress()
    if type(config.OnPress) == "function" then pcall(config.OnPress, event) end
  end
  Pointer.watch(button, press, release)
  life:connect(button.InputBegan, function(event)
    if event.KeyCode == Enum.KeyCode.ButtonA then press(event) end
  end)
  life:connect(input.InputEnded, function(event) if event == held then release() end end)
  life:connect(input.WindowFocusReleased, release)
  Pointer.activate(life, button, function()
    if not enabled or not canInteract() or moved then moved = false return end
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
      if option then
        life:onDestroy(function() option:Destroy() end)
        if option.Value ~= properties.Default then setter(mini, option.Value) end
      end
    end
    add("AddToggle", "Square", { Title = "Cantos quadrados", Default = square }, mini.SetSquare)
    add("AddSlider", "Scale", { Title = "Tamanho", Default = math.round(factor * 100), Min = 50, Max = 200, Suffix = "%" },
      function(self, percent) self:SetScale(percent / 100) end)
    add("AddSlider", "Transparency", { Title = "Transparência", Default = math.round(transparency * 100), Min = 0, Max = 100, Suffix = "%" },
      function(self, percent) self:SetTransparency(percent / 100) end)
    add("AddColorpicker", "Color", { Title = "Cor", Default = color or theme.HeaderButton }, mini.SetColor)
    add("AddToggle", "Locked", { Title = "Travar posição", Default = locked }, mini.SetLocked)
    add("AddToggle", "Invisible", { Title = "Invisível (segue clicável)", Default = invisible }, mini.SetInvisible)
    local shapeRadiusPx = square and Spec.RADIUS.miniSquare
      or (panel and theme.RadiusTable.MiniPanel or math.floor(math.min(width, height) / 2))
    add("AddSlider", "CornerRadius", { Title = "Raio do canto", Default = cornerRadius ~= nil and math.round(cornerRadius) or shapeRadiusPx, Min = 0, Max = Spec.MINI_CORNER_MAX, Suffix = "px" },
      function(self, radius) self:SetCornerRadius(radius) end)
    add("AddSlider", "Width", { Title = "Largura", Default = math.round(width), Min = Spec.MINI_MIN, Max = Spec.MINI_MAX_W, Suffix = "px" },
      function(self, newWidth) self:SetDimensions(newWidth, height) end)
    add("AddSlider", "Height", { Title = "Altura", Default = math.round(height), Min = Spec.MINI_MIN, Max = Spec.MINI_MAX_H, Suffix = "px" },
      function(self, newHeight) self:SetDimensions(width, newHeight) end)
    return settings
  end

  mini.Title = config.Title or tostring(id)
  function mini:AttachConfig(container)
    if self.ConfigToggle then return self.ConfigToggle end
    local toggle = container:AddToggle("Mini."..id..".Visible", {
      Title = self.Title, Default = shown, Callback = function(show)
        if show then self:Show() else self:Hide() end
      end,
    })
    if not toggle then return nil end
    self.ConfigToggle = toggle
    self:SetVisible(toggle.Value)
    if config.ConfigSettings ~= false or type(config.BuildSettings) == "function" then
      self.ConfigChildren = toggle:AddChildren({AlwaysVisible = config.AlwaysVisible == true})
      if config.ConfigSettings ~= false then self:AddSettings(self.ConfigChildren) end
      if type(config.BuildSettings) == "function" then config.BuildSettings(self.ConfigChildren, self) end
    end
    life:onDestroy(function() toggle:Destroy() end)
    return toggle
  end
  function mini:IsVisible() return shown end
  life:onDestroy(function() ctx.window.Minis[id] = nil end)
  if bound then
    life:add(bound:Subscribe(function(nextValue)
      if not choices or choiceIndex(nextValue) then value = nextValue paint() end
    end))
  end
  scope.paints[1] = function() paint() appearance() end
  life:onDestroy(release)
  life:onDestroy(function() root:Destroy() end)
  function mini:Destroy() life:destroy() end
  if config.TextColor then mini:SetTextColor(config.TextColor) else paint() end
  if config.TitleColor then mini:SetTextColor(config.TitleColor, "DragHeader") end
  appearance()
  resize()
  if config.Visible and not ctx.lib.Options[config.VisibleWhen] then mini:Show() end
  if type(config.VisibleWhen) == "string" then
    State.watch(config.VisibleWhen, root, function(visible)
      if type(visible) == "boolean" then mini:SetVisible(visible) end
    end)
  end
  return mini
end

return Mini
