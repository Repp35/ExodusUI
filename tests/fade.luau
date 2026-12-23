--!strict
--!optimize 2
-- [[ fade ]]

local Fade = require("../src/core/fade")
local listeners = 0
local root = {
  BackgroundTransparency = 0.25,
  IsA = function(_, class) return class == "GuiObject" end,
  GetChildren = function() return {} end,
  DescendantAdded = {
    Connect = function()
      listeners += 1
      return {
        Disconnect = function()
          listeners -= 1
        end,
      }
    end,
  },
}
for _, order in ipairs({ { 1, 2, 3 }, { 1, 3, 2 }, { 2, 1, 3 }, { 2, 3, 1 }, { 3, 1, 2 }, { 3, 2, 1 } }) do
  local layers = { Fade.new(root, 0.5), Fade.new(root, 0.5), Fade.new(root, 0.5) }
  assert(root.BackgroundTransparency == 1 - 0.75 / 8)
  layers[order[1]]:release()
  assert(root.BackgroundTransparency == 1 - 0.75 / 4)
  layers[order[2]]:release()
  local last = layers[order[3]]
  last:draw(0.25)
  assert(root.BackgroundTransparency == 1 - 0.75 / 4)
  root.BackgroundTransparency = 0.125
  last:draw(0.5)
  assert(root.BackgroundTransparency == 1 - 0.875 / 2)
  last:release()
  assert(root.BackgroundTransparency == 0.125 and listeners == 0)
  root.BackgroundTransparency = 0.25
end
print("Overlapping fade release and cleanup checks passed")
