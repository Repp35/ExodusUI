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
      if active[object] == record then active[object] = nil end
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
  if show then container.Visible = true end
  motion:to(scale,{Scale=show and 1 or .94},.14,function() container.Visible = show end)
end

return Motion
