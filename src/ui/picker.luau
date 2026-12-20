--!optimize 2
local Overlay = require(script.Parent.overlay)
local Theme = require(script.Parent.Parent.theme.theme)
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
    local hue = field("Frame","Hue",194,46,20,160)
    local preview = field("Frame","Preview",230,46,112,72)
    local hex = field("TextBox","Hex",230,130,112,36)
    hex.ClearTextOnFocus = false
    hex.TextSize = 15
    local opacity = field("TextLabel","Opacity",222,180,128,26)
    opacity.TextColor3 = theme.Text
    opacity.BackgroundTransparency = 1
    local rail = field("Frame","Alpha",18,222,324,18)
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
      gradient(f,rotation,nil,true)
    end
    layer(white,0)
    layer(Color3.new(0,0,0),270)
    local keys = {}
    for i=0,6 do keys[i+1] = ColorSequenceKeypoint.new(i/6,Color3.fromHSV(i/6,1,1)) end
    gradient(hue,90,ColorSequence.new(keys))
    gradient(rail,180,nil,true)
    local function cursor(parent,w,height)
      local mark = Instance.new("Frame")
      mark.Size = UDim2.fromOffset(w,height)
      mark.AnchorPoint = Vector2.new(.5,.5)
      mark.BackgroundColor3 = theme.ColorCursor
      mark.BorderColor3 = theme.Panel
      mark.Parent = parent
      return mark
    end
    local point, tone, amount = cursor(sv,8,8), cursor(hue,24,3), cursor(rail,3,22)
    local function refresh()
      sv.BackgroundColor3 = Color3.fromHSV(h,1,1)
      point.Position = UDim2.fromScale(s,1-v)
      tone.Position = UDim2.fromScale(.5,h)
      amount.Position = UDim2.fromScale(1-alpha,.5)
      preview.BackgroundColor3 = draft
      preview.BackgroundTransparency = alpha
      rail.BackgroundColor3 = draft
      opacity.Text = "Opacidade "..math.round((1-alpha)*100).."%"
      hex.Text = "#"..draft:ToHex():upper()
      hex.TextColor3 = theme.Text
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
    local input = game:GetService("UserInputService")
    local pointer, area
    local function update(event)
      local pos,size = area.AbsolutePosition,area.AbsoluteSize
      local x = math.clamp((event.Position.X-pos.X)/math.max(1,size.X),0,1)
      local y = math.clamp((event.Position.Y-pos.Y)/math.max(1,size.Y),0,1)
      if area == rail then alpha = 1-x
      else
        if area == hue then h = y else s,v = x,1-y end
        draft = Color3.fromHSV(h,s,v)
      end
      refresh()
    end
    for _,target in ipairs({sv,hue,rail}) do
      target.Active = true
      life:connect(target.InputBegan,function(event)
        local kind = event.UserInputType
        if not pointer and (kind == Enum.UserInputType.Touch or kind == Enum.UserInputType.MouseButton1) then
          pointer,area = event,target
          update(event)
        end
      end)
    end
    life:connect(input.InputChanged,function(event)
      if pointer and (event == pointer or (pointer.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement)) then update(event) end
    end)
    life:connect(input.InputEnded,function(event) if pointer == event then pointer = nil end end)
    refresh()
  end
  return Overlay.dialog(ctx.lifetime,{
    Title = title, Height = 308, Render = render,
    Buttons = {
      {Title="Aplicar",Validate=function() return validate() end,Callback=function()
        handle:SetTransparency(alpha)
        handle:SetValue(draft)
      end},
      {Title="Cancelar"},
    },
  },ctx.lib._lifetime,ctx.currentFont(),ctx.animations)
end

return Picker
