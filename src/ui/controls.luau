--!strict
--!optimize 2
-- [[ controls ]]

local Spec = require(script.Parent.Parent.foundation.spec)
local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)
local Theme = require(script.Parent.Parent.theme.theme)
local Pointer = require(script.Parent.Parent.core.pointer)
local Controls = {}

-- controls / corner
function Controls.corner(surface, radius)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, radius or Spec.RADIUS.control)
  corner.Parent = surface
  return corner
end

-- controls / field
function Controls.field(box, ctx)
  local theme = Theme.current
  box.BorderSizePixel = 0
  box.BackgroundColor3 = theme.Input
  box.BackgroundTransparency = theme.TransparencyTable.Input or 0.26
  if game:GetService("UserInputService").TouchEnabled then
    local guard = Instance.new("TextButton")
    guard.Name = "TapToEdit"
    guard.BackgroundTransparency = 1
    guard.Text = ""
    guard.Selectable = false
    guard.Size = UDim2.fromScale(1, 1)
    guard.ZIndex = box.ZIndex + 1
    guard.Parent = box
    Pointer.activate(nil, guard, function()
      if box.TextEditable ~= false then box:CaptureFocus() end
    end)
    box.Focused:Connect(function() guard.Visible = false end)
    box.FocusLost:Connect(function() guard.Visible = true end)
  end
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.TextMuted
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.control
  box.TextXAlignment = Enum.TextXAlignment.Center
  box.TextTruncate = Enum.TextTruncate.AtEnd
  box.ClearTextOnFocus = false
  local corner = Controls.corner(box, theme.RadiusTable.Control)
  Motion.outline(box)
  if ctx then
    local scoped = Scope.attach(ctx, box)
    scoped.paints[1] = function()
      box.BackgroundColor3 = theme.Input
      box.BackgroundTransparency = theme.TransparencyTable.Input or 0.26
      box.TextColor3 = Spec.textColor(box, theme.InputText)
      box.PlaceholderColor3 = theme.TextMuted
      corner.CornerRadius = UDim.new(0, theme.RadiusTable.Control)
    end
  end
end

-- pointer drag
function Controls.drag(life, area, start, changed, finish) return Pointer.drag(life, area, start, changed, finish, { threshold = true }) end

-- controls / slider
function Controls.slider(parent, life, motion, spec)
  local theme = Theme.current
  local rail = Instance.new("Frame")
  rail.Name = spec.Name or "Rail"
  rail.BorderSizePixel = 0
  rail.Position = spec.Position
  rail.Size = spec.Size
  rail.BackgroundColor3 = theme.SliderRail
  Controls.corner(rail, theme.RadiusTable.Pill)
  Motion.outline(rail)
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
  Pointer.drag(life, hit, function(event)
    if not update(event) then return false end
    dragging = true
  end, update, function() dragging = false end, { horizontal = true, stopOutside = true })
  life:connect(hit.InputBegan, function(event)
    if spec.Enabled and not spec.Enabled() then return end
    local key = event.KeyCode
    local direction = (key == Enum.KeyCode.Left or key == Enum.KeyCode.DPadLeft) and -1
      or ((key == Enum.KeyCode.Right or key == Enum.KeyCode.DPadRight) and 1 or 0)
    if onChange and direction ~= 0 then onChange(math.clamp(fraction + direction * (spec.Step and spec.Step() or 0.01), 0, 1)) end
  end)
  local slider = { Rail = rail, Fill = fill }
  function slider:SetValue(value)
    fraction = value
    local duration = dragging and 0 or Motion.Duration.Control
    motion:to(fill, { Size = UDim2.fromScale(value, 1) }, duration)
    motion:to(thumb, { Position = UDim2.fromScale(value, 0.5) }, duration)
  end
  function slider:OnChanged(callback) onChange = callback end
  function slider:Paint(accent)
    rail.BackgroundColor3 = theme.SliderRail
    fill.BackgroundColor3 = accent or theme.SliderFill
    thumb.BackgroundColor3 = accent or theme.SliderThumb
  end
  return slider
end

return Controls
