--!strict
--!optimize 2
-- [[ transition ]]

local Pointer = require(script.Parent.Parent.core.pointer)
local Assets = require(script.Parent.assets)
local Motion = require(script.Parent.Parent.core.motion)
local Transition = {}

-- remember
local function remember(buffer, object, key)
  local color = object[key]
  if typeof(color) ~= "Color3" then return end
  local i = #buffer
  buffer[i + 1], buffer[i + 2], buffer[i + 3] = object, key, color
end

-- transition / prepare
function Transition.prepare(objects, animate)
  local buffer = if animate then {} else nil
  for _, object in ipairs(objects) do
    if buffer and object:IsA("GuiObject") then
      remember(buffer, object, "BackgroundColor3")
      if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
        remember(buffer, object, "TextColor3")
      elseif object:IsA("ImageLabel") or object:IsA("ImageButton") then
        remember(buffer, object, "ImageColor3")
      end
    end
    local asset = object:GetAttribute("ExodusAsset")
    if asset then Assets.applyRecolor(object, asset) end
  end
  return buffer
end
-- Stagger native color tweens by distance from the most recent press.
function Transition.play(buffer, motion, panel)
  if not buffer then return end
  local p, s = panel.AbsolutePosition, panel.AbsoluteSize
  local point = Pointer.recentPosition()
  local x = p.X + (point and math.clamp(point.X - p.X, 0, s.X) or s.X / 2)
  local y = p.Y + (point and math.clamp(point.Y - p.Y, 0, s.Y) or s.Y / 2)
  local farX = math.max(x - p.X, p.X + s.X - x)
  local farY = math.max(y - p.Y, p.Y + s.Y - y)
  local extent = math.max(1, math.sqrt(farX * farX + farY * farY))
  local previous, delay = nil, 0
  local pending = {}
  for i = 1, #buffer, 3 do
    local object, key, old = buffer[i], buffer[i + 1], buffer[i + 2]
    if object.Parent then
      local goal = object[key]
      if goal ~= old then
        if object ~= previous then
          previous = object
          local position, size = object.AbsolutePosition, object.AbsoluteSize
          local dx = position.X + size.X / 2 - x
          local dy = position.Y + size.Y / 2 - y
          delay = math.min(1, math.sqrt(dx * dx + dy * dy) / extent) * (Motion.Duration.Theme - 0.21)
        end
        object[key] = old
        local properties = { [key] = goal }
        pending[properties] = object
        motion:to(object, properties, 0.21, function() pending[properties] = nil end, Motion.Curve.Smooth, nil, delay)
      end
    end
  end
  return function()
    for properties, object in pairs(pending) do
      if object.Parent then motion:to(object, properties, 0) end
    end
    table.clear(pending)
  end
end

return Transition
