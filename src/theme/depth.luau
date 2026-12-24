--!strict
--!optimize 2
-- [[ depth ]]

local Fade = require(script.Parent.Parent.core.fade)
local Depth = {}
local edgeMargin = 16

-- depth / bind screen
function Depth.bindScreen(root, gui, lifetime)
  local listener
  local masked = setmetatable({}, { __mode = "k" })
  local function hide(node)
    if node.ClassName ~= "UIShadow" or masked[node] then return end
    masked[node] = true
    Fade.maskShadow(node, true)
  end
  local function restore()
    if listener then listener:Disconnect() end
    listener = nil
    for shadow in pairs(masked) do
      Fade.maskShadow(shadow, false)
    end
    table.clear(masked)
  end
  local function update()
    local pos, size, view = root.AbsolutePosition, root.AbsoluteSize, gui.AbsoluteSize
    if size.X <= 0 or size.Y <= 0 or view.X <= 0 or view.Y <= 0 then return end
    local distance = math.min(pos.X, pos.Y, view.X - pos.X - size.X, view.Y - pos.Y - size.Y)
    if distance <= edgeMargin then
      if listener then return end
      listener = root.DescendantAdded:Connect(hide)
      for _, node in ipairs(root:GetDescendants()) do
        hide(node)
      end
    elseif listener then
      restore()
    end
  end
  lifetime:connect(root:GetPropertyChangedSignal("AbsolutePosition"), update)
  lifetime:connect(root:GetPropertyChangedSignal("AbsoluteSize"), update)
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), update)
  lifetime:onDestroy(restore)
  update()
end
local supported, iconTransparency = true, 0.87
function Depth.iconActive(icon, active)
  local shadow = icon and icon:FindFirstChild("ExodusShadow")
  if shadow then Fade.setBase(shadow, "Transparency", active and 1 or iconTransparency) end
end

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
      shadow.Transparency = iconTransparency
    end
    shadow.Parent = surface
  end)
  if not ok then
    if shadow then shadow:Destroy() end
    supported = false
  end
end

-- depth / edge
function Depth.edge(surface, outer)
  local card = surface.Name == "Card" or surface.Name == "Branch" or surface.Name == "Pair" or surface.Name == "Group"
  if card or surface.Name == "TitleBar" or surface.Name == "NavButton" or surface.Name == "Track" then
    local wash = Instance.new("UIGradient")
    wash.Name = "GlassWash"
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
