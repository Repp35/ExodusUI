--!optimize 2
-- One replaceable tween per object; no RenderStepped work.
local Motion = {}

function Motion.new(lifetime, enabled)
  local active = {}
  local motion = { Enabled = enabled ~= false }
  function motion:to(object, properties, duration, done)
    if lifetime._destroyed then return end
    local previous = active[object]
    if previous then
      previous.connection:Disconnect()
      previous.tween:Cancel()
      previous.tween:Destroy()
      active[object] = nil
    end
    if not motion.Enabled then
      for key, value in pairs(properties) do object[key] = value end
      if done then done() end
      return
    end
    local ok, tween = pcall(function()
      return game:GetService("TweenService"):Create(object,
        TweenInfo.new(duration or 0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
    end)
    if not ok then
      for key, value in pairs(properties) do object[key] = value end
      if done then done() end
      return
    end
    local record = { tween = tween }
    record.connection = tween.Completed:Connect(function()
      record.connection:Disconnect()
      if active[object] ~= record then return end
      active[object] = nil
      tween:Destroy()
      if done and not lifetime._destroyed then done() end
    end)
    active[object] = record
    tween:Play()
  end
  lifetime:onDestroy(function()
    for _, record in pairs(active) do
      record.connection:Disconnect()
      record.tween:Cancel()
      record.tween:Destroy()
    end
    table.clear(active)
  end)
  return motion
end

function Motion.reveal(motion, container, show)
  local scale = container:FindFirstChild("Reveal")
  if not scale then
    scale = Instance.new("UIScale")
    scale.Name = "Reveal"
    scale.Scale = container.Visible and 1 or .94
    scale.Parent = container
  end
  if container:IsA("CanvasGroup") then
    if not container.Visible then container.GroupTransparency = 1 end
    motion:to(container,{GroupTransparency=show and 0 or 1},.13)
  end
  if show then container.Visible = true end
  motion:to(scale,{Scale=show and 1 or .94},.14,function() container.Visible = show end)
end

-- Button signals belong to the instance. No global pointer polling.
function Motion.feedback(button,motion,theme)
  if not (button:IsA("GuiButton") or button:IsA("TextBox")) or button:GetAttribute("Feedback") then return end
  button:SetAttribute("Feedback",true)
  if button:IsA("GuiButton") then button.AutoButtonColor = false end
  local edge
  local function highlight(strength)
    if not edge then
      edge = Instance.new("UIStroke")
      edge.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
      edge.Transparency = 1
      edge.Parent = button
    end
    motion:to(edge,{Color=strength == 2 and theme.ActiveIndicator or theme.FocusRing,
      Transparency=strength == 2 and .06 or (strength == 1 and .38 or 1)},.09)
  end
  if button:IsA("TextBox") then
    button.Focused:Connect(function() highlight(2) end)
    button.FocusLost:Connect(function() highlight(0) end)
  end
  button.MouseEnter:Connect(function() highlight(1) end)
  button.MouseLeave:Connect(function() highlight(0) end)
  button.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch or input.KeyCode == Enum.KeyCode.ButtonA then highlight(2) end
  end)
  button.InputEnded:Connect(function() highlight(0) end)
end

return Motion
