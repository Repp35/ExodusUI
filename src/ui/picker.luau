--!optimize 2
local Overlay = require(script.Parent.overlay)
local Theme = require(script.Parent.Parent.theme.theme)
local Controls = require(script.Parent.controls)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Picker = {}

function Picker.open(ctx, handle, title)
  local theme = Theme.current
  local draft, alpha = handle.Value, handle:GetTransparency()
  local h,s,v = draft:ToHSV()
  local validate
  local function render(box, life)
    local function field(kind,name,x,y,width,height)
      local frame = Instance.new(kind)
      frame.Name = name
      frame.BorderSizePixel = 0
      frame.Position = UDim2.fromOffset(x,y)
      frame.Size = UDim2.fromOffset(width,height)
      frame.BackgroundColor3 = theme.Input
      frame.Parent = box
      return frame
    end
    local sv = field("Frame","SV",18,46,160,160)
    local motion = Motion.new(life, ctx.animations)
    local preview = field("Frame","Preview",194,46,148,72)
    Controls.corner(preview, theme.RadiusTable.Control)
    Motion.outline(preview, theme.Outline)
    local hex = field("TextBox","Hex",194,130,148,36)
    Controls.field(hex)
    local function caption(name, x, y, width)
      local label = field("TextLabel", name, x, y, width, 17)
      label.BackgroundTransparency = 1
      label.TextColor3 = Spec.textColor(label, theme.TextMuted)
      label.TextTransparency = theme.TransparencyTable.SecondaryText
      label.TextSize = 12
      label.TextXAlignment = Enum.TextXAlignment.Left
      return label
    end
    local opacity = caption("Opacity", 18, 261, 324)
    caption("HueCaption", 18, 214, 324).Text = "Matiz"
    local hue = Controls.slider(box, life, motion, {
      Name = "Hue", Position = UDim2.fromOffset(18, 239), Size = UDim2.fromOffset(324, 9),
    })
    local alphaSlider = Controls.slider(box, life, motion, {
      Name = "Alpha", Position = UDim2.fromOffset(18, 286), Size = UDim2.fromOffset(324, 9),
    })
    Controls.corner(sv, theme.RadiusTable.Control)
    Motion.outline(sv, theme.Outline)
    local function gradient(parent,rotation,colors,fade)
      local g = Instance.new("UIGradient")
      g.Rotation = rotation
      if colors then g.Color = colors end
      if fade then g.Transparency = NumberSequence.new(0,1) end
      g.Parent = parent
    end
    local white = Color3.new(1,1,1)
    local function layer(color,rotation)
      local f = Instance.new("Frame")
      f.BackgroundColor3 = color
      f.BorderSizePixel = 0
      f.Size = UDim2.fromScale(1,1)
      f.Parent = sv
      Controls.corner(f, theme.RadiusTable.Control)
      gradient(f,rotation,nil,true)
    end
    layer(white,0)
    layer(Color3.new(0,0,0),270)
    local keys = {}
    for i=0,6 do keys[i+1] = ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end
    hue.Rail.BackgroundColor3 = white
    hue.Fill.BackgroundTransparency = 1
    gradient(hue.Rail, 0, ColorSequence.new(keys))
    local function cursor(parent,w,height)
      local mark = Instance.new("Frame")
      mark.Size = UDim2.fromOffset(w,height)
      mark.AnchorPoint = Vector2.new(.5,.5)
      mark.BackgroundColor3 = theme.ColorCursor
      mark.BorderColor3 = theme.Panel
      mark.Parent = parent
      return mark
    end
    local point = cursor(sv, 10, 10)
    Controls.corner(point, theme.RadiusTable.Pill)
    local function refresh()
      sv.BackgroundColor3 = Color3.fromHSV(h,1,1)
      point.Position = UDim2.fromScale(s,1-v)
      hue:SetValue(h)
      alphaSlider:SetValue(1 - alpha)
      preview.BackgroundColor3 = draft
      preview.BackgroundTransparency = alpha
      alphaSlider.Fill.BackgroundColor3 = draft
      opacity.Text = "Opacidade "..math.round((1-alpha)*100).."%"
      hex.Text = "#"..draft:ToHex():upper()
      hex.TextColor3 = Spec.textColor(hex, theme.Text)
    end
    validate = function()
      local raw = hex.Text:match("^#?(%x%x%x%x%x%x)$")
      if not raw then hex.TextColor3 = theme.Error return false end
      if raw:upper() ~= draft:ToHex():upper() then
        draft = Color3.fromHex(raw)
        h,s,v = draft:ToHSV()
      end
      refresh()
      return true
    end
    life:connect(hex.FocusLost,validate)
    local function update(event)
      local pos, size = sv.AbsolutePosition, sv.AbsoluteSize
      s = math.clamp((event.Position.X - pos.X) / math.max(1, size.X), 0, 1)
      v = 1 - math.clamp((event.Position.Y - pos.Y) / math.max(1, size.Y), 0, 1)
      draft = Color3.fromHSV(h, s, v)
      refresh()
    end
    sv.Active = true
    Controls.drag(life, sv, update, update)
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
  return Overlay.dialog(ctx.lifetime,{
    Title = title, Height = 356, Render = render, _ParentDialog = ctx.dialog,
    Buttons = {
      {Title="Aplicar",Validate=function() return handle._enabled and validate() end,Callback=function()
        handle:SetTransparency(alpha)
        handle:SetValue(draft)
      end},
      {Title="Cancelar"},
    },
  },ctx.lib._lifetime,ctx.currentFont(),ctx.animations)
end

return Picker
