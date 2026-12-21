--!optimize 2
local Theme = require(script.Parent.Parent.theme.theme)
local Spec = require(script.Parent.Parent.foundation.spec)

local Fade = require(script.Parent.fade)

local Motion = {
  TextPulse = 0.12,
  Duration = {
    Intro = 0.4, Surface = 0.2, Expand = 0.2, MiniReveal = 0.18,
    Control = 0.14, Feedback = 0.1, Press = 0.09, Release = 0.14,
    OutlineIn = 0.20, OutlineOut = 0.32, LauncherOpen = 0.055, EdgeReturn = 0.32, BarAction = 0.12,
  },
  Curve = {
    Responsive = { Style = Enum.EasingStyle.Cubic, Direction = Enum.EasingDirection.Out },
    Enter = { Style = Enum.EasingStyle.Sine, Direction = Enum.EasingDirection.Out },
    Smooth = { Style = Enum.EasingStyle.Sine, Direction = Enum.EasingDirection.InOut },
    Linear = { Style = Enum.EasingStyle.Linear, Direction = Enum.EasingDirection.Out },
    Spring = { Style = Enum.EasingStyle.Back, Direction = Enum.EasingDirection.Out },
  },
}

-- Aceita também o Enum anterior para componentes personalizados.
local function resolveCurve(easing, direction, fallback)
  if type(easing) == "table" and easing.Style and easing.Direction then
    return easing.Style, direction or easing.Direction
  end
  return easing or fallback.Style, direction or fallback.Direction
end

function Motion.new(lifetime, enabled)
  local active, byObject = {}, {}
  local motion = { Enabled = enabled ~= false }
  local function remove(record)
    active[record] = nil
    local group = byObject[record.object]
    group[record] = nil
    if not next(group) then byObject[record.object] = nil end
    record.connection:Disconnect()
    record.tween:Destroy()
  end
  local function cancel(record)
    record.connection:Disconnect()
    record.tween:Cancel()
    remove(record)
  end
  function motion:to(object, properties, duration, done, easing, direction)
    if lifetime._destroyed then return end
    -- Apenas propriedades em conflito interrompem uma animação.
    local group = byObject[object]
    if group then
      -- Repinturas com o mesmo destino não reiniciam um tween em andamento.
      if motion.Enabled and duration ~= 0 and not done then
        for record in pairs(group) do
          local same = true
          for key, value in pairs(properties) do
            if record.properties[key] ~= value then same = false break end
          end
          if same then
            for key in pairs(record.properties) do
              if properties[key] == nil then same = false break end
            end
          end
          if same then return end
        end
      end
      for record in pairs(group) do
        for key in pairs(properties) do
          if record.properties[key] ~= nil then cancel(record) break end
        end
      end
    end
    if not motion.Enabled or duration == 0 then
      for key, value in pairs(properties) do object[key] = value end
      if done then done() end
      return
    end
    easing, direction = resolveCurve(easing, direction, Motion.Curve.Responsive)
    local ok, tween = pcall(function()
      return game:GetService("TweenService"):Create(object,
        TweenInfo.new(duration or Motion.Duration.Control, easing, direction), properties)
    end)
    if not ok then
      for key, value in pairs(properties) do object[key] = value end
      if done then done() end
      return
    end
    local record = { tween = tween, object = object, properties = properties }
    record.connection = tween.Completed:Connect(function(state)
      if not active[record] then return end
      remove(record)
      if state ~= Enum.PlaybackState.Cancelled and done and not lifetime._destroyed then done() end
    end)
    active[record] = true
    local group = byObject[object] or {}
    byObject[object] = group
    group[record] = true
    tween:Play()
  end
  local fades = {}
  local function release(root, layer)
    fades[root] = nil
    if layer.stop then layer.stop() end
    layer.clock:Destroy()
    layer:release()
  end

  function motion:fade(root, show, duration, options)
    if lifetime._destroyed then return end
    options = options or {}
    local layer = fades[root]
    local target = show and (options.opacity or 1) or 0
    local start = options.start or (root.Visible and 1 or 0)
    if show then root.Visible = true end
    root:SetAttribute("ExodusHiding", not show)
    if not layer and (target == 1 or target == 0) and (not motion.Enabled or duration == 0 or start == target) then
      if options.step then options.step(target) end
      root.Visible = show
      if options.done then options.done() end
      return
    end
    if not layer then
      layer = Fade.new(root, start)
      fades[root] = layer
      layer.clock = Instance.new("NumberValue")
      layer.clock.Name = "Opacity"
      layer.clock.Value = start
      layer.clock:GetPropertyChangedSignal("Value"):Connect(function()
        if fades[root] == layer then
          layer:draw(layer.clock.Value)
          if layer.step then layer.step(layer.alpha) end
        end
      end)
    elseif layer.stop then
      layer.stop()
      layer.stop = nil
      layer.clock.Value = layer.alpha
    end
    layer.step = options.step
    if layer.step then layer.step(layer.alpha) end
    local function finish()
      if fades[root] ~= layer then return end
      if layer.step then layer.step(target) end
      if not show then root.Visible = false end
      if target > 0 and target < 1 then
        layer:draw(target)
      else
        release(root, layer)
      end
      if options.done then options.done() end
    end
    if options.intro then
      layer.stop = Motion.intro(lifetime, duration, function(value)
        layer:draw(value)
        if layer.step then layer.step(value) end
      end, finish)
      if layer.stop then return end
    end
    local easing, direction = resolveCurve(options.easing, options.direction, Motion.Curve.Smooth)
    motion:to(layer.clock, {Value=target}, duration, finish, easing, direction)
  end
  lifetime:onDestroy(function()
    for object in pairs(active) do cancel(object) end
    for root, layer in pairs(fades) do release(root, layer) end
  end)
  return motion
end

-- Um quadro transparente antes da entrada. Uma pausa longa no carregamento
-- não pode consumir todo o fade antes que a primeira imagem seja exibida.
function Motion.intro(lifetime, duration, draw, finish)
  local ok, run = pcall(function() return game:GetService("RunService") end)
  if not ok or not run then return end
  local elapsed, first, connection = 0, true, nil
  local function stop()
    if not connection then return end
    connection:Disconnect()
    lifetime:remove(connection)
    connection = nil
  end
  connection = lifetime:connect(run.RenderStepped, function(dt)
    if first then first = false return end
    elapsed = math.min(duration, elapsed + math.clamp(dt, 0, 1/24))
    draw(0.5 - 0.5 * math.cos(math.pi * elapsed / duration))
    if elapsed >= duration then
      stop()
      finish()
    end
  end)
  if connection then return stop end
end

function Motion.returnToBounds(motion, object, position)
  motion:to(object, {Position = position}, Motion.Duration.EdgeReturn, nil, Motion.Curve.Spring)
end

function Motion.reveal(motion, container, show, onComplete, easing, duration, opacity, size)
  -- Escala e opacidade usam a mesma curva em ambas as direções.
  local style, direction = resolveCurve(easing, nil, show and Motion.Curve.Enter or Motion.Curve.Smooth)
  local scale = container:FindFirstChild("Reveal")
  if not scale then
    scale = Instance.new("UIScale")
    scale.Name = "Reveal"
    scale.Scale = container.Visible and 1 or Spec.REVEAL_SCALE
    scale.Parent = container
  end
  duration = duration or Motion.Duration.Surface
  container.Interactable = show
  motion:to(scale, {Scale = show and (size or 1) or Spec.REVEAL_SCALE}, duration, nil, style, direction)
  motion:fade(container, show, duration, {
    done=onComplete, easing=style, direction=direction, opacity=opacity,
  })
end

-- Animacao de pressao so de escala (6.2): ao clicar, o objeto diminui
-- para `scale` e volta ao soltar, SEM mexer na transparencia. O press
-- antigo (transparencia + 0.9) deixava a mini transparente no clique;
-- a mini fica opaca e so encolhe. Devolve start/finish para o chamador
-- ligar nos proprios handlers de input.
function Motion.setPressScale(motion, scale, pressed, target)
  motion:to(scale, { Scale = pressed and target or 1 },
    pressed and Motion.Duration.Press or Motion.Duration.Release, nil,
    pressed and Motion.Curve.Enter or Motion.Curve.Responsive)
end

function Motion.pressScale(motion, root, scale)
  local pressScale = root:FindFirstChild("PressScale")
  if not pressScale then
    pressScale = Instance.new("UIScale")
    pressScale.Name = "PressScale"
    pressScale.Scale = 1
    pressScale.Parent = root
  end
  local target = scale or Spec.PRESS_SCALE
  local function start()
    Motion.setPressScale(motion, pressScale, true, target)
  end
  local function finish()
    Motion.setPressScale(motion, pressScale, false, target)
  end
  return start, finish
end

function Motion.text(motion, label, value, restingTransparency)
  if label.Text == value then return end
  label.Text = value
  if restingTransparency == nil then restingTransparency = label.TextTransparency end
  if not motion.Enabled then return end
  restingTransparency = restingTransparency or 0
  label.TextTransparency = math.max(label.TextTransparency, math.min(1, restingTransparency + Motion.TextPulse))
  motion:to(label, { TextTransparency = restingTransparency }, Motion.Duration.Control, nil, Motion.Curve.Enter)
end

function Motion.outline(surface, color, exterior)
  local edge = surface:FindFirstChildOfClass("UIStroke")
  if not edge then
    edge = Instance.new("UIStroke")
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    edge.Thickness = 1
    edge.Parent = surface
  end
  if exterior then
    edge.Thickness = Spec.OUTER_OUTLINE_THICKNESS
    edge:SetAttribute("ExodusOuterOutline", true)
  end
  local rest = edge:GetAttribute("ExodusOuterOutline") and Spec.OUTER_OUTLINE_TRANSPARENCY or Spec.OUTLINE_TRANSPARENCY
  edge:SetAttribute("ExodusOutlineRest", rest)
  edge.Color = color or Theme.current.Outline
  edge.Transparency = rest
  return edge
end

-- Contraste pela luminância perceptual (sRGB), não pelo valor HSV:
-- amarelo e azul igualmente saturados têm luminosidades muito diferentes.
local function linear(channel)
  return channel <= 0.04045 and channel / 12.92 or ((channel + 0.055) / 1.055)^2.4
end

local function luminance(color)
  return 0.2126 * linear(color.R) + 0.7152 * linear(color.G) + 0.0722 * linear(color.B)
end

local function contrastColor(background, ratio, boost)
  local hue, saturation = background:ToHSV()
  saturation += math.min(saturation * boost, (1 - saturation) * 0.3)
  local light = luminance(background)
  -- Escolhe o lado com maior espaço de contraste e mantém o matiz.
  local target = light <= 0.179
    and math.min(1, (light + 0.05) * ratio - 0.05)
    or math.max(0, (light + 0.05) / ratio - 0.05)
  local brightest = Color3.fromHSV(hue, saturation, 1)
  local capacity = luminance(brightest)
  if capacity < target then
    if (capacity + 0.05) / (light + 0.05) >= math.max(1.35, ratio * 0.72) then
      return brightest
    end
    -- Uma cor já no máximo de brilho pode precisar de menos saturação
    -- para que o contorno realmente fique mais claro.
    local low, high = 0, saturation
    for _ = 1, 10 do
      local mid = (low + high) / 2
      if luminance(Color3.fromHSV(hue, mid, 1)) >= target then low = mid else high = mid end
    end
    return Color3.fromHSV(hue, low, 1)
  end
  local low, high = 0, 1
  for _ = 1, 10 do
    local mid = (low + high) / 2
    if luminance(Color3.fromHSV(hue, saturation, mid)) < target then low = mid else high = mid end
  end
  return Color3.fromHSV(hue, saturation, (low + high) / 2)
end

function Motion.outerColor(background)
  return contrastColor(background, 3.7, 0.12)
end

local function feedbackColor(background, pressed, outer)
  local ratio = outer and (pressed and 4.5 or 4.1) or (pressed and 2.3 or 1.85)
  return contrastColor(background, ratio, pressed and 0.18 or 0.12)
end

-- Ações que trocam a superfície precisam mostrar o contorno antes de agir.
function Motion.barAction(motion, button, done)
  local edge = button:FindFirstChildOfClass("UIStroke")
  if not edge then done() return end
  button:SetAttribute("ExodusActionPending", true)
  motion:to(edge, { Color = feedbackColor(button.BackgroundColor3, true, false), Transparency = 0.17 },
    Motion.Duration.BarAction, done, Motion.Curve.Enter)
end

function Motion.resetBarAction(motion, button)
  button:SetAttribute("ExodusActionPending", nil)
  local edge = button:FindFirstChildOfClass("UIStroke")
  if edge then
    motion:to(edge, {Color = Theme.current.Outline,
      Transparency = edge:GetAttribute("ExodusOutlineRest") or Spec.OUTLINE_TRANSPARENCY},
      Motion.Duration.OutlineOut, nil, Motion.Curve.Smooth)
  end
end

function Motion.feedback(button, motion, theme)
  local textBox = button:IsA("TextBox")
  if not (button:IsA("GuiButton") or textBox) or button:GetAttribute("Feedback") then return end
  button:SetAttribute("Feedback", true)
  if not textBox then button.AutoButtonColor = false end
  -- Botao transparente (invisivel ou so texto) nunca ganha contorno
  -- sozinho: o contorno ficaria desenhado em volta do texto, nao em
  -- volta de um componente. Quem precisa clarear outra superficie usa
  -- FeedbackSurface ("Parent"/"Card"); quem nao precisa usa "None".
  if not button:GetAttribute("FeedbackSurface") and (button.BackgroundTransparency or 1) < 1 then
    Motion.outline(button, theme.Outline)
  end
  local hovered, focused, pressed = false, false, nil
  local feedbackLevel = 0
  -- Todo botao tem animacao de clique (escala 0.97 ao pressionar):
  -- os sem contorno ("None": estrela, seta, "x") ganham so a escala,
  -- sem contorno; os transparentes com superficie (area de clique do
  -- toggle, trilho do slider) nao ganham escala — o feedback deles e
  -- o clareamento da superficie, e escalar a area de arrastar do
  -- slider mudaria a matematica do arrastar.
  local pressScale
  if not textBox and (button:GetAttribute("FeedbackSurface") == "None"
    or ((button.BackgroundTransparency or 1) < 1 and not button:GetAttribute("FeedbackSurface"))) then
    pressScale = Instance.new("UIScale")
    pressScale.Name = "PressScale"
    pressScale.Parent = button
  end
  -- Posicao atual do mouse (Roblox). Sem mouse (stub/CLI), devolve nil
  -- e o highlight usa o comportamento antigo.
  local function mousePosition()
    local ok, players = pcall(function() return game:GetService("Players") end)
    if not ok or not players then return nil end
    local okPlayer, player = pcall(function() return players.LocalPlayer end)
    if not okPlayer or not player then return nil end
    local okMouse, mouse = pcall(function() return player:GetMouse() end)
    if not okMouse or not mouse then return nil end
    return { X = mouse.X, Y = mouse.Y }
  end
  -- So o botao do TOPO naquela posicao clareia: o input do Roblox chega
  -- em TODOS os GuiButtons sobrepostos, entao sem isso clicar no switch
  -- do toggle clareava tambem o botao de fundo do card inteiro.
  -- Sem posicao (hover por teclado/selecao, ou ambiente sem a API),
  -- cai no comportamento antigo.
  local function topmostAt(position)
    if not position or type(position.X) ~= "number" or type(position.Y) ~= "number" then return true end
    local ancestor = button
    while ancestor and ancestor.ClassName ~= "ScreenGui" do ancestor = ancestor.Parent end
    if not ancestor then return true end
    local ok, objects = pcall(function() return ancestor:GetGuiObjectsAtPosition(position.X, position.Y) end)
    if not ok or type(objects) ~= "table" then return true end
    for _, object in ipairs(objects) do
      if object:IsA("GuiButton") then return object == button end
    end
    return true
  end
  local function highlight(position)
    local ancestor = button
    while ancestor do
      if ancestor:GetAttribute("ExodusHiding") then return end
      ancestor = ancestor.Parent
    end
    if not topmostAt(position) then return end
    -- A escala de clique vale para todo botao, antes de qualquer
    -- retorno: e a animacao de clicar/segurar.
    if pressScale then
      Motion.setPressScale(motion, pressScale, pressed ~= nil, Spec.FEEDBACK_PRESS_SCALE)
    end
    if button:GetAttribute("ExodusActionPending") then return end
    local surface = button
    local target = button:GetAttribute("FeedbackSurface")
    if target == "None" then return end
    if target == "Parent" then surface = button.Parent end
    if target == "Card" then
      surface = button.Parent
      while surface and not (surface.Name == "Card" or surface.Name == "Group") do
        surface = surface.Parent
      end
    end
    if surface and surface:GetAttribute("CombinedCard") then surface = surface.Parent end
    if not surface or button.Interactable == false then return end
    -- Superficie sem contorno (filho de Group colapsavel ou de outro
    -- container sem outline): nao criar contorno no hover/clique.
    if surface:GetAttribute("NoOutline") then return end
    -- Botao transparente sem superficie de feedback: nao criar contorno
    -- em volta dele no hover/clique (o contorno ficaria em volta do
    -- texto, nao de um componente).
    if not target and (button.BackgroundTransparency or 1) == 1 then return end
    local edge = surface:FindFirstChildOfClass("UIStroke") or Motion.outline(surface, theme.Outline)
    if surface:GetAttribute("Blocked") and button.Name ~= "Expand" then return end
    local level = pressed and 2 or ((hovered or focused) and 1 or 0)
    local entering = level > feedbackLevel
    feedbackLevel = level
    local background = surface:GetAttribute("ExodusOutlineSource") or surface.BackgroundColor3 or theme.Outline
    local rest = edge:GetAttribute("ExodusOutlineRest") or Spec.OUTLINE_TRANSPARENCY
    local outer = edge:GetAttribute("ExodusOuterOutline") == true
    local base = outer and Motion.outerColor(background) or theme.Outline
    motion:to(edge, {
      Color = level > 0 and feedbackColor(background, level == 2, outer) or base,
      Transparency = level == 2 and (outer and 0.08 or 0.17) or (level == 1 and (outer and 0.12 or 0.28) or rest),
    }, entering and Motion.Duration.OutlineIn or Motion.Duration.OutlineOut, nil,
      entering and Motion.Curve.Enter or Motion.Curve.Smooth)
  end
  if textBox then
    button.Focused:Connect(function() focused = true highlight() end)
    button.FocusLost:Connect(function() focused = false highlight() end)
  end
  button.SelectionGained:Connect(function() focused = true highlight() end)
  button.SelectionLost:Connect(function() focused = false pressed = nil highlight() end)
  button.MouseEnter:Connect(function() hovered = true highlight(mousePosition()) end)
  button.MouseLeave:Connect(function() hovered = false pressed = nil highlight() end)
  button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
      or input.KeyCode == Enum.KeyCode.ButtonA then
      pressed = input
      highlight(input.Position)
    end
  end)
  button.InputEnded:Connect(function(input)
    if pressed == input then pressed = nil highlight() end
  end)
end

return Motion
