--!strict
--!optimize 2
-- [[ geometry ]]

local Spec = require(script.Parent.spec)
local Geometry = {}

-- geometry / fill
function Geometry.fill(viewport, margin)
  local w, h = math.max(1, viewport.X - margin), math.max(1, viewport.Y - margin)
  local scale = math.min(1, w / Spec.WINDOW_MIN_W, h / Spec.WINDOW_MIN_H)
  return UDim2.fromOffset(w / scale, h / scale), scale
end

return Geometry
