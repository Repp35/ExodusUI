--!optimize 2
-- Stroke geometry derived from Lucide. See assets/LUCIDE-LICENSE.txt.
local Shapes = require(script.Parent.icon_data)

local Icons = {}
local curves = {}
local GRID = 24

local function pointsFor(name)
  if curves[name] then return curves[name] end
  local result = {}
  for _, shape in ipairs(Shapes[name]) do
    local points = {}
    for index = 2, #shape do
      local position = shape[index]
      points[index - 1] = Path2DControlPoint.new(
        UDim2.fromScale(position[1] / GRID, position[2] / GRID),
        UDim2.fromScale(position[3] / GRID, position[4] / GRID),
        UDim2.fromScale(position[5] / GRID, position[6] / GRID))
    end
    result[#result + 1] = { Points = points, Closed = shape[1] }
  end
  curves[name] = result
  return result
end

function Icons.create(parent, name, tint)
  if not Shapes[name] then name = "image" end
  local surface = Instance.new("Frame")
  surface.Name = "Icon_" .. name
  surface.BackgroundTransparency = 1
  surface.AnchorPoint = Vector2.new(.5, .5)
  surface.Position = UDim2.fromScale(.5, .5)
  surface.Size = UDim2.fromScale(1, 1)
  local constraint = Instance.new("UIAspectRatioConstraint")
  constraint.AspectRatio = 1
  constraint.Parent = surface
  for _, curve in ipairs(pointsFor(name)) do
    local stroke = Instance.new("Path2D")
    stroke.Name = "Stroke"
    stroke.Color3 = tint
    stroke.Thickness = 1
    stroke.Closed = curve.Closed
    stroke:SetControlPoints(curve.Points)
    stroke.Parent = surface
  end
  surface.Parent = parent
  return surface
end

function Icons.names()
  local names = {}
  for name in pairs(Shapes) do names[#names + 1] = name end
  table.sort(names)
  return names
end

return Icons
