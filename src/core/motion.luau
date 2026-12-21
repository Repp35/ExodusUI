--!optimize 2
local Theme = require(script.Parent.Parent.theme.theme)
local Spec = require(script.Parent.Parent.foundation.spec)

local Fade = require(script.Parent.fade)
local Pointer = require(script.Parent.pointer)

local Motion = {
  TextPulse = 0.12,
  Duration = {
    Intro = 0.4, Surface = 0.2, PanelExit = 0.26, FloatingIntro = 0.24, Expand = 0.2, MiniReveal = 0.18,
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
      layer.step = nil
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
    if options.frame and motion.Enabled and duration > 0 then
      -- A animação por quadro parte da opacidade atual, inclusive quando
      -- uma abertura é interrompida por um fechamento (ou vice-versa).
      local from = layer.alpha
      motion:to(layer.clock, {Value = from}, 0)
      layer.stop = Motion.frames(lifetime, duration, function(progress)
        local value = from + (target - from) * progress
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
function Motion.frames(lifetime, duration, draw, finish)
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
    elapsed = math.min(duration, elapsed + math.clamp(dt, 0, 1/15))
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

function Motion.reveal(motion, container, show, onComplete, easing, duration, opacity, size, frame)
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
  local goal = show and (size or 1) or Spec.REVEAL_SCALE
  local step
  if frame then
    local from, startAlpha = scale.Scale, nil
    local target = show and (opacity or 1) or 0
    motion:to(scale, {Scale=from}, 0)
    step = function(alpha)
      if startAlpha == nil then startAlpha = alpha end
      local progress = startAlpha == target and 1 or math.clamp((alpha - startAlpha) / (target - startAlpha), 0, 1)
      scale.Scale = from + (goal - from) * progress
    end
  else
    motion:to(scale, {Scale=goal}, duration, nil, style, direction)
  end
  motion:fade(container, show, duration, {
    done=onComplete, easing=style, direction=direction, opacity=opacity, frame=frame, step=step,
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

function Motion.outline(surface, exterior)
  local edge = surface:FindFirstChildOfClass("UIStroke")
  if not edge then
    edge = Instance.new("UIStroke")
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    edge.Parent = surface
    local function refresh()
      if edge.Parent ~= surface then return end
      local background = surface:GetAttribute("ExodusOutlineSource") or surface.BackgroundColor3 or Theme.current.Surface
      edge.Color = Theme.borderColor(background)
    end
    -- Segue inclusive mudanças de cor animadas e controles coloridos.
    -- O próprio GuiObject possui essas conexões e as libera ao destruir.
    surface:GetPropertyChangedSignal("BackgroundColor3"):Connect(refresh)
    surface:GetAttributeChangedSignal("ExodusOutlineSource"):Connect(refresh)
    refresh()
  end
  if exterior then edge:SetAttribute("ExodusOuterOutline", true) end
  edge.Thickness = edge:GetAttribute("ExodusOuterOutline") and Spec.OUTER_OUTLINE_THICKNESS or Spec.OUTLINE_THICKNESS
  edge.Transparency = Spec.OUTLINE_TRANSPARENCY
  return edge
end

-- Ações que trocam a superfície precisam mostrar o contorno antes de agir.
function Motion.barAction(motion, button, done)
  local edge = button:FindFirstChildOfClass("UIStroke")
  if not edge then done() return end
  button:SetAttribute("ExodusActionPending", true)
  motion:to(edge, { Transparency = Spec.OUTLINE_PRESS_TRANSPARENCY },
    Motion.Duration.BarAction, done, Motion.Curve.Enter)
end

function Motion.resetBarAction(motion, button)
  button:SetAttribute("ExodusActionPending", nil)
  local edge = button:FindFirstChildOfClass("UIStroke")
  if edge then
    motion:to(edge, {Transparency = Spec.OUTLINE_TRANSPARENCY},
      Motion.Duration.OutlineOut, nil, Motion.Curve.Smooth)
  end
end

function Motion.feedback(button, motion, theme)
  if button:IsA("ScrollingFrame") then Pointer.scroll(button) return end
  local textBox = button:IsA("TextBox")
  if not (button:IsA("GuiButton") or textBox) or button:GetAttribute("Feedback") then return end
  button:SetAttribute("Feedback", true)
  if not textBox then button.AutoButtonColor = false end
  -- Botao transparente (invisivel ou so texto) nunca ganha contorno
  -- sozinho: o contorno ficaria desenhado em volta do texto, nao em
  -- volta de um componente. Quem precisa clarear outra superficie usa
  -- FeedbackSurface ("Parent"/"Card"); quem nao precisa usa "None".
  if not button:GetAttribute("FeedbackSurface") and (button.BackgroundTransparency or 1) < 1 then
    Motion.outline(button)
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
    if ancestor.Parent and ancestor.Parent:IsA("BasePlayerGui") then ancestor = ancestor.Parent end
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
    local edge = surface:FindFirstChildOfClass("UIStroke") or Motion.outline(surface)
    if surface:GetAttribute("Blocked") and button.Name ~= "Expand" then return end
    local level = pressed and 2 or ((hovered or focused) and 1 or 0)
    local entering = level > feedbackLevel
    feedbackLevel = level
    motion:to(edge, {
      Transparency = level == 2 and Spec.OUTLINE_PRESS_TRANSPARENCY
        or (level == 1 and Spec.OUTLINE_HOVER_TRANSPARENCY or Spec.OUTLINE_TRANSPARENCY),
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
  Pointer.watch(button, function(input)
    pressed = input
    highlight()
  end, function()
    pressed = nil
    highlight()
  end)
  button.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.ButtonA then pressed = input highlight(input.Position) end
  end)
  button.InputEnded:Connect(function(input)
    if pressed == input and input.KeyCode == Enum.KeyCode.ButtonA then pressed = nil highlight() end
  end)
end

return Motion
