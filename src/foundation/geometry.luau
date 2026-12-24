--!strict
--!optimize 2
-- [[ geometry ]]

local Geometry = {}

-- geometry / fill
function Geometry.fill(viewport, margin, scale)
  local w, h = math.max(1, viewport.X - margin), math.max(1, viewport.Y - margin)
  return UDim2.fromOffset(w / scale, h / scale), scale
end

return Geometry
