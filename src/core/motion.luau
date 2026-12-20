--!optimize 2
local Theme = require(script.Parent.Parent.theme.theme)

local Motion = {
  Duration = { Feedback = 0.12, Control = 0.19, Surface = 0.28 },
}

-- Shared property ownership also arbitrates motion from different scopes.
local targets = setmetatable({}, { __mode = "k" })

function Motion.new(lifetime, enabled)
  local records = {}
  local motion = { Enabled = enabled ~= false }
  local guiService = game:GetService("GuiService")
  local tweens = game:GetService("TweenService")
  local function forget(record, cancel)
    records[record] = nil
    local slots = targets[record.object]
    for property in pairs(record.properties) do
      if slots and slots[property] == record then slots[property] = nil end
    end
    if slots and not next(slots) then targets[record.object] = nil end
    record.connection:Disconnect()
    if record.destroying then record.destroying:Disconnect() end
    if cancel then record.tween:Cancel() end
    record.tween:Destroy()
  end

  local function play(object, properties, duration, done, easing)
    local ok, tween = pcall(function()
      return tweens:Create(object, TweenInfo.new(duration, easing, Enum.EasingDirection.Out), properties)
    end)
    if not ok then
      for key, value in pairs(properties) do object[key] = value end
      if done then done() end
      return
    end
    local record = {
      object = object, properties = properties, tween = tween,
      started = os.clock(), duration = duration, easing = easing, forget = forget, replay = play,
    }
    record.connection = tween.Completed:Connect(function(state)
      if not records[record] then return end
      forget(record, false)
      if done and not lifetime._destroyed and state == Enum.PlaybackState.Completed then done() end
    end)
    record.destroying = object.Destroying:Connect(function()
      if records[record] then forget(record, true) end
    end)
    records[record] = true
    local slots = targets[object] or {}
    targets[object] = slots
    for property in pairs(properties) do slots[property] = record end
    tween:Play()
  end

  function motion:to(object, properties, duration, done, easing)
    if lifetime._destroyed then return end
    local conflicts = {}
    local slots = targets[object]
    if slots then
      for property in pairs(properties) do
        local record = slots[property]
        if record then conflicts[record] = true end
      end
    end
    for record in pairs(conflicts) do
      record.forget(record, true)
      local remaining = {}
      for property, goal in pairs(record.properties) do
        if properties[property] == nil then remaining[property] = goal end
      end
      if next(remaining) then
        record.replay(object, remaining, math.max(0, record.duration - (os.clock() - record.started)), nil, record.easing)
      end
    end
    local changed = {}
    for property, goal in pairs(properties) do
      if object[property] ~= goal then changed[property] = goal end
    end
    if not next(changed) or not motion.Enabled or guiService.ReducedMotionEnabled or duration == 0 then
      for property, goal in pairs(changed) do object[property] = goal end
      if done then done() end
      return
    end
    play(object, changed, duration or Motion.Duration.Control, done, easing or Enum.EasingStyle.Quart)
  end
  lifetime:onDestroy(function()
    for record in pairs(records) do forget(record, true) end
  end)
  return motion
end

local revealGeneration = setmetatable({}, { __mode = "k" })

function Motion.reveal(motion, container, show, done, immediate)
  local scale = container:FindFirstChild("Reveal")
  if not scale then
    scale = Instance.new("UIScale")
    scale.Name = "Reveal"
    scale.Scale = container.Visible and 1 or .96
    scale.Parent = container
  end
  local generation = (revealGeneration[container] or 0) + 1
  revealGeneration[container] = generation
  local wasVisible = container.Visible
  local faded = container:IsA("CanvasGroup")
  local remaining = faded and 2 or 1
  local function complete()
    if revealGeneration[container] ~= generation then return end
    remaining -= 1
    if remaining == 0 then
      container.Visible = show
      if done then done() end
    end
  end
  if show then container.Visible = true end
  container.Interactable = show
  local duration = immediate and 0 or Motion.Duration.Surface
  if faded then
    if show and not wasVisible then container.GroupTransparency = 1 end
    motion:to(container, { GroupTransparency = show and 0 or 1 }, duration, complete)
  end
  motion:to(scale, { Scale = show and 1 or .96 }, duration, complete)
end

function Motion.press(motion, target, scale)
  local visual = target:FindFirstChild("PressScale")
  if not visual then
    visual = Instance.new("UIScale")
    visual.Name = "PressScale"
    visual.Parent = target
  end
  return function()
    motion:to(visual, { Scale = scale or 0.97 }, Motion.Duration.Feedback)
  end, function()
    motion:to(visual, { Scale = 1 }, Motion.Duration.Feedback)
  end
end

function Motion.text(motion, label, value, restingTransparency)
  if label.Text == value then return end
  label.Text = value
  if restingTransparency == nil then restingTransparency = label.TextTransparency end
  restingTransparency = restingTransparency or 0
  if not motion.Enabled or game:GetService("GuiService").ReducedMotionEnabled then
    label.TextTransparency = restingTransparency
    return
  end
  label.TextTransparency = math.min(1, restingTransparency + 0.25)
  motion:to(label, { TextTransparency = restingTransparency })
end

function Motion.outline(surface, color)
  local edge = surface:FindFirstChildOfClass("UIStroke")
  if not edge then
    edge = Instance.new("UIStroke")
    edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    edge.Thickness = 1
    edge.Parent = surface
  end
  edge.Color = color or Theme.current.Outline
  edge.Transparency = 0.46
  return edge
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
  local inputService = game:GetService("UserInputService")
  local function topmostAt(position)
    if not position then return true end
    local ancestor = button:FindFirstAncestorOfClass("PlayerGui")
    if not ancestor then return true end
    local inset = game:GetService("GuiService"):GetGuiInset()
    for _, object in ipairs(ancestor:GetGuiObjectsAtPosition(position.X - inset.X, position.Y - inset.Y)) do
      if object:IsA("GuiButton") and object.Interactable then return object == button end
    end
    return true
  end
  local function highlight(position)
    if (hovered or pressed) and not topmostAt(position) then return end
    -- A escala de clique vale para todo botao, antes de qualquer
    -- retorno: e a animacao de clicar/segurar.
    if pressScale then
      motion:to(pressScale, { Scale = pressed and 0.97 or 1 }, Motion.Duration.Feedback)
    end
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
    local strength = pressed and 0.30 or ((hovered or focused) and 0.17 or 0)
    local outline = theme.Outline
    local background = surface.BackgroundColor3 or outline
    local base = Color3.new(
      outline.R * 0.85 + background.R * 0.15,
      outline.G * 0.85 + background.G * 0.15,
      outline.B * 0.85 + background.B * 0.15
    )
    local function lift(channel)
      return channel + (1 - channel) * strength
    end
    motion:to(edge, {
      Color = focused and theme.FocusRing or Color3.new(lift(base.R), lift(base.G), lift(base.B)),
      Transparency = pressed and 0.13 or ((hovered or focused) and 0.28 or 0.46),
    }, Motion.Duration.Feedback)
  end
  if textBox then
    button.Focused:Connect(function()
      focused = true
      highlight()
    end)
    button.FocusLost:Connect(function()
      focused = false
      highlight()
    end)
  end
  button.SelectionGained:Connect(function()
      focused = true
      highlight()
    end)
  button.SelectionLost:Connect(function()
    focused, pressed = false, nil
    highlight()
  end)
  button.MouseEnter:Connect(function()
    hovered = true
    highlight(inputService:GetMouseLocation())
  end)
  button.MouseLeave:Connect(function()
    hovered, pressed = false, nil
    highlight()
  end)
  button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
      or input.KeyCode == Enum.KeyCode.ButtonA then
      pressed = input
      highlight(input.Position)
    end
  end)
  button.InputEnded:Connect(function(input)
    if pressed == input then
      pressed = nil
      highlight()
    end
  end)
end

return Motion
