--!strict
--!optimize 2
-- [[ picker ]]

local Overlay = require(script.Parent.overlay)
local Theme = require(script.Parent.Parent.theme.theme)
local Pointer = require(script.Parent.Parent.core.pointer)
local Controls = require(script.Parent.controls)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Picker = {}

-- picker / open
function Picker.open(ctx, handle, title)
  local theme = Theme.current
  local draft, alpha = handle.Value, handle:GetTransparency()
  local h, s, v = draft:ToHSV()
  local validate
  local function render(box, life)
    local function field(kind, name, x, y, width, height)
      local frame = Instance.new(kind)
      frame.Name = name
      frame.BorderSizePixel = 0
      frame.Position = UDim2.fromOffset(x, y)
      frame.Size = UDim2.fromOffset(width, height)
      frame.BackgroundColor3 = theme.Input
      frame.Parent = box
      return frame
    end

    -- color fields
    local sv = field("Frame", "SV", Spec.PICKER_PAD, Spec.PICKER_SV_Y, Spec.PICKER_SV_SIZE, Spec.PICKER_SV_SIZE)
    local motion = Motion.new(life, ctx.animations)
    local preview =
      field("Frame", "Preview", Spec.PICKER_PAD + Spec.PICKER_SV_SIZE + Spec.PICKER_GAP, Spec.PICKER_SV_Y, Spec.PICKER_SIDE_W, Spec.PICKER_PREVIEW_H)
    Controls.corner(preview, theme.RadiusTable.Control)
    Motion.outline(preview)
    local hex = field(
      "TextBox",
      "Hex",
      Spec.PICKER_PAD + Spec.PICKER_SV_SIZE + Spec.PICKER_GAP,
      Spec.PICKER_SV_Y + Spec.PICKER_PREVIEW_H + Spec.CARD_GAP,
      Spec.PICKER_SIDE_W,
      Spec.PICKER_HEX_H
    )
    Controls.field(hex, ctx)
    local function caption(name, x, y, width)
      local label = field("TextLabel", name, x, y, width, Spec.PICKER_CAPTION_H)
      label.BackgroundTransparency = 1
      label.TextColor3 = Spec.textColor(label, theme.TextMuted)
      label.TextTransparency = theme.TransparencyTable.SecondaryText
      label.TextSize = Spec.TEXT.body
      label.TextXAlignment = Enum.TextXAlignment.Left
      return label
    end
    local opacity = caption("Opacity", Spec.PICKER_PAD, Spec.PICKER_OPACITY_Y, Spec.PICKER_SLIDER_W)
    caption("HueCaption", Spec.PICKER_PAD, Spec.PICKER_HUE_CAPTION_Y, Spec.PICKER_SLIDER_W).Text = "Matiz"

    -- hue and opacity sliders
    local hue = Controls.slider(box, life, motion, {
      Name = "Hue",
      Position = UDim2.fromOffset(Spec.PICKER_PAD, Spec.PICKER_HUE_Y),
      Size = UDim2.fromOffset(Spec.PICKER_SLIDER_W, Spec.SLIDER_RAIL_H),
    })
    local alphaSlider = Controls.slider(box, life, motion, {
      Name = "Alpha",
      Position = UDim2.fromOffset(Spec.PICKER_PAD, Spec.PICKER_ALPHA_Y),
      Size = UDim2.fromOffset(Spec.PICKER_SLIDER_W, Spec.SLIDER_RAIL_H),
    })
    alphaSlider.Fill.BackgroundTransparency = 1
    local fillEdge = alphaSlider.Fill:FindFirstChildOfClass("UIStroke")
    if fillEdge then fillEdge.Transparency = 1 end
    local function stripeSequence()
      local light = Color3.new(0.62, 0.62, 0.62)
      local dark = Color3.new(0.32, 0.32, 0.32)
      local keys = {}
      local stripes = 8
      for i = 0, stripes - 1 do
        local color = i % 2 == 0 and light or dark
        keys[#keys + 1] = ColorSequenceKeypoint.new(i / stripes, color)
        keys[#keys + 1] = ColorSequenceKeypoint.new((i + 1) / stripes, color)
      end
      return ColorSequence.new(keys)
    end
    Controls.corner(sv, theme.RadiusTable.Control)
    Motion.outline(sv)
    local function gradient(parent, rotation, colors, fade)
      local g = Instance.new("UIGradient")
      g.Rotation = rotation
      if colors then g.Color = colors end
      if fade then g.Transparency = NumberSequence.new(0, 1) end
      g.Parent = parent
    end
    local white = Color3.new(1, 1, 1)
    local function layer(color, rotation)
      local f = Instance.new("Frame")
      f.BackgroundColor3 = color
      f.BorderSizePixel = 0
      f.Size = UDim2.fromScale(1, 1)
      f.Parent = sv
      Controls.corner(f, theme.RadiusTable.Control)
      gradient(f, rotation, nil, true)
    end
    layer(white, 0)
    layer(Color3.new(0, 0, 0), 270)

    -- opacity preview
    local keys = {}
    for i = 0, 6 do
      keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
    end
    hue.Rail.BackgroundColor3 = white
    hue.Fill.BackgroundTransparency = 1
    gradient(hue.Rail, 0, ColorSequence.new(keys))
    local checker = Instance.new("Frame")
    checker.Name = "Checker"
    checker.BackgroundColor3 = Color3.new(1, 1, 1)
    checker.BorderSizePixel = 0
    checker.Size = UDim2.fromScale(1, 1)
    checker.ZIndex = 0
    checker.Parent = alphaSlider.Rail
    Controls.corner(checker, theme.RadiusTable.Pill)
    gradient(checker, 0, stripeSequence())
    local alphaGradient = Instance.new("Frame")
    alphaGradient.Name = "AlphaGradient"
    alphaGradient.BackgroundColor3 = draft
    alphaGradient.BorderSizePixel = 0
    alphaGradient.Size = UDim2.fromScale(1, 1)
    alphaGradient.ZIndex = 0
    alphaGradient.Parent = alphaSlider.Rail
    Controls.corner(alphaGradient, theme.RadiusTable.Pill)
    local alphaFade = Instance.new("UIGradient")
    alphaFade.Rotation = 0
    alphaFade.Transparency = NumberSequence.new(1, 0)
    alphaFade.Parent = alphaGradient
    local function cursor(parent, w, height)
      local mark = Instance.new("Frame")
      mark.Size = UDim2.fromOffset(w, height)
      mark.AnchorPoint = Vector2.new(0.5, 0.5)
      mark.BackgroundColor3 = theme.ColorCursor
      mark.BorderSizePixel = 0
      mark.Parent = parent
      return mark
    end

    -- color selection
    local point = cursor(sv, Spec.PICKER_CURSOR, Spec.PICKER_CURSOR)
    Controls.corner(point, theme.RadiusTable.Pill)
    local function refresh()
      sv.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
      point.Position = UDim2.fromScale(s, 1 - v)
      hue:SetValue(h)
      alphaSlider:SetValue(1 - alpha)
      preview.BackgroundColor3 = draft
      preview.BackgroundTransparency = alpha
      alphaGradient.BackgroundColor3 = draft
      opacity.Text = "Opacidade " .. math.round((1 - alpha) * 100) .. "%"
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
        h, s, v = draft:ToHSV()
      end
      refresh()
      return true
    end
    life:connect(hex.FocusLost, validate)
    local function update(event)
      local pos, size = sv.AbsolutePosition, sv.AbsoluteSize
      s = math.clamp((event.Position.X - pos.X) / math.max(1, size.X), 0, 1)
      v = 1 - math.clamp((event.Position.Y - pos.Y) / math.max(1, size.Y), 0, 1)
      draft = Color3.fromHSV(h, s, v)
      refresh()
    end
    sv.Active = true
    Pointer.drag(life, sv, update, update, nil, { stopOutside = true })
    hue:OnChanged(function(value)
      h = value
      draft = Color3.fromHSV(h, s, v)
      refresh()
    end)
    alphaSlider:OnChanged(function(value)
      alpha = 1 - value
      refresh()
    end)
    refresh()
  end
  return Overlay.dialog(ctx.lifetime, {
    Title = title,
    Height = Spec.PICKER_DIALOG_H,
    Render = render,
    _ParentDialog = ctx.dialog,
    Buttons = {
      {
        Title = "Aplicar",
        Validate = function() return handle._enabled and validate() end,
        Callback = function()
          handle:SetTransparency(alpha)
          handle:SetValue(draft)
        end,
      },
      {
        Title = "Padrão",
        Validate = function() return handle._enabled end,
        Callback = function() handle:Reset() end,
      },
      { Title = "Cancelar" },
    },
  }, ctx.lib._lifetime, ctx.currentFont(), ctx.animations)
end

return Picker
