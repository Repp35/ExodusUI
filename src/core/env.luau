--!optimize 2
local Env = {}

function Env.parentGui()
  local player = game:GetService("Players").LocalPlayer
  if not player then return nil end
  return player:WaitForChild("PlayerGui")
end

return Env
