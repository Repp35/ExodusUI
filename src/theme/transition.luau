--!strict
--!optimize 2
-- [[ theme transition ]]

local Assets = require(script.Parent.assets)
local Motion = require(script.Parent.Parent.core.motion)
local Transition = {}

-- Store triples in one buffer instead of allocating a table per property.
local function remember(buffer, object, key)
  local color = object[key]
  if typeof(color) ~= "Color3" then return end
  local i = #buffer
  buffer[i + 1], buffer[i + 2], buffer[i + 3] = object, key, color
end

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

function Transition.play(buffer, motion)
  if not buffer then return end
  for i = 1, #buffer, 3 do
    local object, key, old = buffer[i], buffer[i + 1], buffer[i + 2]
    if object.Parent then
      local goal = object[key]
      if goal ~= old then
        object[key] = old
        motion:to(object, { [key] = goal }, Motion.Duration.Control)
      end
    end
  end
end

return Transition
