--!optimize 2
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)
local Theme = require(script.Parent.Parent.theme.theme)

local Controls = {}

function Controls.corner(surface, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, radius)
  corner.Parent = surface
  return corner
end

function Controls.field(box, theme)
  theme = theme or Theme.current
  box.BackgroundColor3 = theme.Input
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.TextMuted
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.control
  box.TextXAlignment = Enum.TextXAlignment.Center
  box.TextTruncate = Enum.TextTruncate.AtEnd
  box.ClearTextOnFocus = false
  Controls.corner(box, theme.RadiusTable.Control)
  Motion.outline(box, theme.Outline)
end

function Controls.drag(life, area, start, changed, finish)
  local input = game:GetService("UserInputService")
  local pointer, gesture
  local function release(cancelled)
    if not pointer then return end
    pointer = nil
    gesture:destroy()
    gesture = nil
    if finish then finish(cancelled) end
  end
  life:connect(area.InputBegan, function(event)
    local kind = event.UserInputType
    if pointer or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then return end
    if start(event) == false or life._destroyed then return end
    pointer = event
    gesture = life:child()
    gesture:connect(input.InputChanged, function(movement)
      if movement == pointer or (kind == Enum.UserInputType.MouseButton1
        and movement.UserInputType == Enum.UserInputType.MouseMovement) then
        changed(movement)
      end
    end)
    gesture:connect(input.InputEnded, function(ended)
      if ended == pointer or (kind == Enum.UserInputType.MouseButton1 and ended.UserInputType == kind) then
        release(false)
      end
    end)
    gesture:connect(input.WindowFocusReleased, function() release(true) end)
    gesture:connect(event.Changed, function()
      if event.UserInputState == Enum.UserInputState.Cancel then release(true) end
    end)
  end)
  life:onDestroy(function() release(true) end)
  return function() release(true) end
end

function Controls.slider(parent, life, motion, spec)
  local theme = spec.Theme or Theme.current
  local rail = Instance.new("Frame")
  rail.Name = spec.Name or "Rail"
  rail.BorderSizePixel = 0
  rail.Position = spec.Position
  rail.Size = spec.Size
  rail.BackgroundColor3 = theme.SliderRail
  Controls.corner(rail, theme.RadiusTable.Pill)
  local outline = Motion.outline(rail, theme.Outline)
  rail.Parent = parent

  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BorderSizePixel = 0
  fill.Size = UDim2.fromScale(0, 1)
  fill.BackgroundColor3 = theme.SliderFill
  fill.Parent = rail
  Controls.corner(fill, theme.RadiusTable.Pill)
  if not spec.TrackOnly then Motion.outline(fill, theme.Outline) end
  fill.Visible = not spec.TrackOnly

  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.ZIndex = 4
  thumb.BorderSizePixel = 0
  thumb.BackgroundColor3 = theme.SliderThumb
  thumb.AnchorPoint = Vector2.new(0.5, 0.5)
  thumb.Position = UDim2.fromScale(0, 0.5)
  thumb.Size = UDim2.fromOffset(14, 14)
  thumb.Parent = rail
  Controls.corner(thumb, theme.RadiusTable.Pill)
  Motion.outline(thumb, theme.Outline)

  local hit = Instance.new("TextButton")
  hit.Name = "SliderHit"
  hit.Text = ""
  hit.AutoButtonColor = false
  hit.BackgroundTransparency = 1
  hit.AnchorPoint = Vector2.new(0, .5)
  hit.Size = UDim2.new(1, 0, 0, spec.HitHeight or Spec.HIT)
  hit.Position = UDim2.fromScale(0, .5)
  hit.ZIndex = 5
  hit:SetAttribute("FeedbackSurface", "Parent")
  hit.Parent = rail
  Motion.feedback(hit, motion, theme)

  local fraction = 0
  local dragging = false
  local onChange
  local function update(event)
    if spec.Enabled and not spec.Enabled() then return false end
    local x = (event.Position.X - hit.AbsolutePosition.X) / math.max(1, hit.AbsoluteSize.X)
    if onChange then onChange(math.clamp(x, 0, 1)) end
    return true
  end
  Controls.drag(life, hit, function(event)
    dragging = true
    if update(event) then return true end
    dragging = false
    return false
  end, update, function() dragging = false end)
  life:connect(hit.InputBegan, function(event)
    if spec.Enabled and not spec.Enabled() then return end
    local key = event.KeyCode
    local direction = (key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft) and -1
      or ((key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight) and 1 or 0)
    if onChange and direction ~= 0 then
      onChange(math.clamp(fraction + direction * (spec.Step and spec.Step() or 0.01), 0, 1))
    end
  end)

  local slider = { Rail = rail, Fill = fill, Thumb = thumb }
  function slider:SetValue(value)
    fraction = value
    -- Keep pointer tracking direct. Clicks and programmatic changes use a tween.
    local duration = dragging and 0 or Motion.Duration.Control
    if not spec.TrackOnly then motion:to(fill, { Size = UDim2.fromScale(value, 1) }, duration) end
    motion:to(thumb, { Position = UDim2.fromScale(value, 0.5) }, duration)
  end
  function slider:OnChanged(callback)
    onChange = callback
  end
  function slider:Paint()
    rail.BackgroundColor3 = theme.SliderRail
    fill.BackgroundColor3 = theme.SliderFill
    thumb.BackgroundColor3 = theme.SliderThumb
    outline.Color = theme.Outline
  end
  return slider
end

return Controls
