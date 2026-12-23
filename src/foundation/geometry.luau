--!strict
--!optimize 2
local Spec = require(script.Parent.spec)
local Geometry = {}

-- Work in screen pixels. Keep the opposite edge fixed throughout the gesture.
local function dimension(start, center, axis, delta, limit, minimum)
  if axis == 0 then return start, center end
  local fixed = center - axis * start / 2
  local available = math.max(1, axis > 0 and limit - fixed or fixed)
  local value = math.clamp(start + axis * delta, math.min(minimum, available), available)
  return value, fixed + axis * value / 2
end

function Geometry.resize(viewport, center, width, height, dx, dy, axisX, axisY, scale)
  local w, x = dimension(width, center.X, axisX, dx, viewport.X, Spec.WINDOW_MIN_W * scale)
  local h, y = dimension(height, center.Y, axisY, dy, viewport.Y, Spec.WINDOW_MIN_H * scale)
  return UDim2.fromOffset(w, h), Vector2.new(x, y)
end

function Geometry.atEdge(viewport, cursor, start, axisX, axisY)
  local function reached(axis, value, original, limit)
    return (axis == 1 and value > original and value >= limit - 2)
      or (axis == -1 and value < original and value <= 2)
  end
  return reached(axisX, cursor.X, start.X, viewport.X) or reached(axisY, cursor.Y, start.Y, viewport.Y)
end

function Geometry.fill(viewport, margin)
  local w, h = math.max(1, viewport.X - margin), math.max(1, viewport.Y - margin)
  local scale = math.min(1, w / Spec.WINDOW_MIN_W, h / Spec.WINDOW_MIN_H)
  return UDim2.fromOffset(w / scale, h / scale), scale
end

return Geometry
