--!optimize 2
local Controls = require(script.Parent.controls)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)

local Picker = {}

local function gradient(parent, rotation, color, transparency)
  local gradientObject = Instance.new("UIGradient")
  gradientObject.Rotation = rotation
  if color then gradientObject.Color = color end
  if transparency then gradientObject.Transparency = transparency end
  gradientObject.Parent = parent
  return gradientObject
end

local function layer(parent, name, color, z)
  local frame = Instance.new("Frame")
  frame.Name = name
  frame.BackgroundColor3 = color
  frame.BorderSizePixel = 0
  frame.Size = UDim2.fromScale(1, 1)
  frame.ZIndex = z
  frame.Parent = parent
  return frame
end

local function checker(parent, theme, columns, rows, radius)
  local board = Instance.new("CanvasGroup")
  board.Name = "Checkerboard"
  board.BackgroundColor3 = theme.CheckerDark
  board.BorderSizePixel = 0
  board.Size = UDim2.fromScale(1, 1)
  board.Parent = parent
  board.ClipsDescendants = true
  Controls.corner(board, radius)
  for y = 0, rows - 1 do
    for x = y % 2, columns - 1, 2 do
      local tile = layer(board, "Tile", theme.CheckerLight, 1)
      tile.Position = UDim2.fromScale(x / columns, y / rows)
      tile.Size = UDim2.fromScale(1 / columns, 1 / rows)
    end
  end
  return board
end

function Picker.open(ctx, handle, title)
  local theme = ctx.theme
  local draft, transparency = handle.Value, handle:GetTransparency()
  local hueValue, saturation, value = draft:ToHSV()
  local validate

  local function render(body, life)
    local motion = Motion.new(life, ctx.animations)
    local root = Instance.new("Frame")
    root.Name = "ColorFields"
    root.BackgroundTransparency = 1
    root.Size = UDim2.new(1, 0, 0, 282)
    root.Parent = body

    local function field(class, name, position, size)
      local frame = Instance.new(class)
      frame.Name = name
      frame.BorderSizePixel = 0
      frame.Position = position
      frame.Size = size
      frame.BackgroundColor3 = theme.Input
      frame.Parent = root
      return frame
    end

    local radius = theme.RadiusTable.Control
    local white = Color3.new(1, 1, 1)
    local sv = field("Frame", "SV", UDim2.fromOffset(9, 8), UDim2.new(.53, -15, 0, 150))
    Controls.corner(sv, radius)
    Motion.outline(sv, theme.Outline)
    local saturationLayer = layer(sv, "Saturation", white, 1)
    Controls.corner(saturationLayer, radius)
    gradient(saturationLayer, 0, nil, NumberSequence.new(0, 1))
    local valueLayer = layer(sv, "Value", Color3.new(0, 0, 0), 2)
    Controls.corner(valueLayer, radius)
    gradient(valueLayer, 90, nil, NumberSequence.new(1, 0))

    local cursor = layer(sv, "ColorCursor", theme.ColorCursor, 4)
    cursor.AnchorPoint = Vector2.new(.5, .5)
    cursor.Size = UDim2.fromOffset(12, 12)
    Controls.corner(cursor, theme.RadiusTable.Pill)
    Motion.outline(cursor, theme.Panel)

    local preview = field("Frame", "Preview", UDim2.new(.53, 4, 0, 8), UDim2.new(.47, -13, 0, 81))
    local previewBoard = checker(preview, theme, 8, 5, radius)
    local sample = layer(previewBoard, "Sample", draft, 2)
    Controls.corner(sample, radius)
    Controls.corner(preview, radius)
    Motion.outline(preview, theme.Outline)

    local hex = field("TextBox", "Hex", UDim2.new(.53, 4, 0, 102), UDim2.new(.47, -13, 0, Spec.HIT))
    Controls.field(hex, theme)
    local function caption(name, y, text)
      local label = field("TextLabel", name, UDim2.fromOffset(9, y), UDim2.new(1, -18, 0, 18))
      label.BackgroundTransparency = 1
      label.TextColor3 = theme.TextMuted
      label.TextTransparency = theme.TransparencyTable.SecondaryText
      label.TextSize = Spec.TEXT.body
      label.Text = text
      label.TextXAlignment = Enum.TextXAlignment.Left
      return label
    end
    caption("HueCaption", 170, "Matiz")
    local opacity = caption("Opacity", 226, "Opacidade")
    local function slider(name, y)
      return Controls.slider(root, life, motion, {
        Theme = theme, TrackOnly = true, Name = name,
        Position = UDim2.fromOffset(10, y), Size = UDim2.new(1, -20, 0, 12),
      })
    end
    local hue = slider("Hue", 199)
    local alpha = slider("Alpha", 253)
    local keys = {}
    for index = 0, 6 do keys[index + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1)) end
    hue.Rail.BackgroundColor3 = white
    gradient(hue.Rail, 0, ColorSequence.new(keys))
    local track = checker(alpha.Rail, theme, 20, 2, theme.RadiusTable.Pill)
    local opacityColor = layer(track, "OpacityColor", draft, 2)
    Controls.corner(opacityColor, theme.RadiusTable.Pill)
    gradient(opacityColor, 0, nil, NumberSequence.new(1, 0))

    local function refresh()
      sv.BackgroundColor3 = Color3.fromHSV(hueValue, 1, 1)
      cursor.Position = UDim2.fromScale(saturation, 1 - value)
      hue:SetValue(hueValue)
      alpha:SetValue(1 - transparency)
      sample.BackgroundColor3 = draft
      sample.BackgroundTransparency = transparency
      opacityColor.BackgroundColor3 = draft
      opacity.Text = "Opacidade " .. math.round((1 - transparency) * 100) .. "%"
      hex.Text = "#" .. draft:ToHex():upper()
      hex.TextColor3 = Spec.textColor(hex, theme.Text)
    end
    validate = function()
      local raw = hex.Text:match("^#?(%x%x%x%x%x%x)$")
      if not raw then
        hex.TextColor3 = theme.Error
        return false
      end
      if raw:upper() ~= draft:ToHex():upper() then
        draft = Color3.fromHex(raw)
        hueValue, saturation, value = draft:ToHSV()
      end
      refresh()
      return true
    end
    life:connect(hex.FocusLost, validate)
    local function update(event)
      local pos, size = sv.AbsolutePosition, sv.AbsoluteSize
      saturation = math.clamp((event.Position.X - pos.X) / math.max(1, size.X), 0, 1)
      value = 1 - math.clamp((event.Position.Y - pos.Y) / math.max(1, size.Y), 0, 1)
      draft = Color3.fromHSV(hueValue, saturation, value)
      refresh()
    end
    sv.Active = true
    Controls.drag(life, sv, update, update)
    hue:OnChanged(function(nextHue)
      hueValue = nextHue
      draft = Color3.fromHSV(hueValue, saturation, value)
      refresh()
    end)
    alpha:OnChanged(function(opacityValue)
      transparency = 1 - opacityValue
      refresh()
    end)
    refresh()
  end
  return ctx.overlay.dialog(ctx.lifetime, {
    Title = title, Height = 410, RenderBody = render, _ParentDialog = ctx.dialog, _Owner = ctx.window,
    Buttons = {
      { Title = "Aplicar", Validate = function() return handle._enabled and validate() end,
        Callback = function() handle:SetValue(draft, transparency) end },
      { Title = "Cancelar" },
    },
  }, ctx.currentFont(), ctx.animations)
end

return Picker
