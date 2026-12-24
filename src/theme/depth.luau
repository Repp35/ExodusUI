--!strict
--!optimize 2
-- [[ depth ]]

local Depth = {}
local supported = true

-- depth / shadow
function Depth.shadow(surface, radius, offset, transparency)
  if not supported or surface:FindFirstChild("ExodusShadow") then return end
  local shadow
  local ok = pcall(function()
    shadow = Instance.new("UIShadow")
    shadow.Name = "ExodusShadow"
    shadow.Color = Color3.fromRGB(7, 3, 23)
    shadow.Offset = UDim2.fromOffset(0, offset)
    shadow.BlurRadius = UDim.new(0, radius)
    shadow.Transparency = transparency
    if surface:IsA("ImageLabel") then
      shadow.Spread = UDim2.fromScale(-0.22, -0.22)
      shadow.BlurRadius = UDim.new(0, 5)
      shadow.Transparency = 0.87
    end
    shadow.Parent = surface
  end)
  if not ok then
    if shadow then shadow:Destroy() end
    supported = false
  end
end

-- depth / edge
function Depth.edge(surface, edge, outer)
  local gradient = Instance.new("UIGradient")
  gradient.Name = "EdgeLight"
  gradient.Rotation = 64
  gradient.Transparency = NumberSequence.new(0, 0.55)
  gradient.Parent = edge
  local card = surface.Name == "Card" or surface.Name == "Branch" or surface.Name == "Pair" or surface.Name == "Group"
  if card or surface.Name == "TitleBar" or surface.Name == "NavButton" or surface.Name == "Track" then
    local wash = Instance.new("UIGradient")
    wash.Name = "GlassWash"
    -- CSS 145deg starts at the top. UIGradient measures from the right.
    wash.Rotation = 55
    wash.Transparency = NumberSequence.new(0, 0.10)
    wash.Parent = surface
  end
  if outer then
    Depth.shadow(surface, 24, 8, 0.68)
  elseif surface:GetAttribute("NestedCard") then
    Depth.shadow(surface, 4, 1, 0.86)
  elseif card or surface.Name == "TitleBar" then
    Depth.shadow(surface, 9, 3, 0.84)
  elseif surface.Name == "Thumb" or surface.Name == "Track" then
    Depth.shadow(surface, 4, 1, 0.8)
  elseif surface:IsA("GuiButton") then
    Depth.shadow(surface, 3, 1, 0.91)
  end
end

return Depth
