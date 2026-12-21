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

function Controls.field(box)
  local theme = Theme.current
  box.BackgroundColor3 = theme.Input
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.TextMuted
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.control
  box.TextXAlignment = Enum.TextXAlignment.Center
  box.TextTruncate = Enum.TextTruncate.AtEnd
  box.ClearTextOnFocus = false
  Controls.corner(box, theme.RadiusTable.Control)
  Motion.outline(box)
end

function Controls.drag(life, area, start, changed, finish)
  local input = game:GetService("UserInputService")
  local pointer
  local function release(event)
    if pointer and (not event or event == pointer) then
      pointer = nil
      if finish then finish() end
    end
  end
  life:connect(area.InputBegan, function(event)
    local kind = event.UserInputType
    if pointer or (kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch) then return end
    if start(event) ~= false then pointer = event end
  end)
  life:connect(input.InputChanged, function(event)
    if pointer and (event == pointer or (pointer.UserInputType == Enum.UserInputType.MouseButton1
      and event.UserInputType == Enum.UserInputType.MouseMovement)) then
      changed(event)
    end
  end)
  life:connect(input.InputEnded, release)
  life:connect(input.WindowFocusReleased, function() release() end)
  return function() release() end
end

function Controls.slider(parent, life, motion, spec)
  local theme = Theme.current
  local rail = Instance.new("Frame")
  rail.Name = spec.Name or "Rail"
  rail.BorderSizePixel = 0
  rail.Position = spec.Position
  rail.Size = spec.Size
  rail.BackgroundColor3 = theme.SliderRail
  Controls.corner(rail, theme.RadiusTable.Pill)
  local outline = Motion.outline(rail)
  rail.Parent = parent

  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BorderSizePixel = 0
  fill.Size = UDim2.fromScale(0, 1)
  fill.BackgroundColor3 = theme.SliderFill
  fill.Parent = rail
  Controls.corner(fill, theme.RadiusTable.Pill)
  Motion.outline(fill)

  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BorderSizePixel = 0
  thumb.BackgroundColor3 = theme.SliderThumb
  thumb.AnchorPoint = Vector2.new(0.5, 0.5)
  thumb.Position = UDim2.fromScale(0, 0.5)
  thumb.Size = UDim2.fromOffset(Spec.SLIDER_THUMB, Spec.SLIDER_THUMB)
  thumb.Parent = rail
  Controls.corner(thumb, theme.RadiusTable.Pill)
  Motion.outline(thumb)

  local hit = Instance.new("TextButton")
  hit.Name = "SliderHit"
  hit.Text = ""
  hit.AutoButtonColor = false
  hit.BackgroundTransparency = 1
  hit.Size = UDim2.new(1, 0, 1, Spec.SLIDER_HIT_H)
  hit.Position = UDim2.fromOffset(0, -Spec.SLIDER_HIT_H / 2)
  hit.ZIndex = Spec.LAYER.HitArea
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
    if not update(event) then return false end
    dragging = true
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

  local slider = { Rail = rail, Fill = fill }
  function slider:SetValue(value)
    fraction = value
    -- Keep pointer tracking direct. Clicks and programmatic changes use a tween.
    local duration = dragging and 0 or Motion.Duration.Control
    motion:to(fill, { Size = UDim2.fromScale(value, 1) }, duration)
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
