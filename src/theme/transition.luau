--!strict
--!optimize 2
-- [[ transition ]]

local Pointer = require(script.Parent.Parent.core.pointer)
local Assets = require(script.Parent.assets)
local Motion = require(script.Parent.Parent.core.motion)
local Transition = {}

-- snapshot
local function snapshot(panel, objects)
  local excluded, saved = {}, {}
  for _, node in ipairs(objects) do
    if node:IsA("ScrollingFrame") and node.CanvasPosition then
      table.insert(saved, { node, node:GetAttribute("ExodusSnapshotOffset") })
      node:SetAttribute("ExodusSnapshotOffset", node.CanvasPosition)
    end
    if node.Archivable and (node:IsA("LuaSourceContainer") or node.ClassName == "UIBlur" or (node:IsA("GuiObject") and not node.Visible)) then
      node.Archivable = false
      table.insert(excluded, node)
    end
  end
  local ok, copy = pcall(function() return panel:Clone() end)
  for _, item in ipairs(saved) do
    item[1]:SetAttribute("ExodusSnapshotOffset", item[2])
  end
  for _, node in ipairs(excluded) do
    node.Archivable = true
  end
  if not ok or not copy then return nil end
  for _, child in ipairs(copy:GetChildren()) do
    if child:IsA("UIScale") or child.Name == "ExodusShadow" then child:Destroy() end
  end
  copy.AnchorPoint = Vector2.new(0, 0)
  copy.Position = UDim2.fromOffset(0, 0)
  copy.Interactable = false
  copy.Active = false
  return copy
end

-- transition / prepare
function Transition.prepare(objects, animate, panel, motion)
  local before = animate and snapshot(panel, objects)
  for _, object in ipairs(objects) do
    local asset = object:GetAttribute("ExodusAsset")
    -- The reveal already animates the palette. Its new snapshot needs final tints.
    if asset then Assets.applyRecolor(object, asset, animate and asset == "exodus.logo" and motion) end
  end
  return before
end

-- transition / play
function Transition.play(before, lifetime, panel)
  if not before then return end
  local size, origin = panel.AbsoluteSize, panel.AbsolutePosition
  local scale = panel:FindFirstChildOfClass("UIScale")
  local factor = math.max(0.001, scale and scale.Scale or 1)
  local w, h = size.X / factor, size.Y / factor
  local point = Pointer.recentPosition()
  local x = point and math.clamp((point.X - origin.X) / factor, 0, w) or w / 2
  local y = point and math.clamp((point.Y - origin.Y) / factor, 0, h) or h / 2
  local radius = math.sqrt(math.max(x, w - x) ^ 2 + math.max(y, h - y) ^ 2) + 1
  local after = snapshot(panel, panel:GetDescendants())
  if not after then
    before:Destroy()
    return
  end
  local layer = Instance.new("CanvasGroup")
  layer.Name = "ThemeReveal"
  layer.Interactable = false
  layer.BackgroundTransparency = 1
  layer.Size = UDim2.fromScale(1, 1)
  layer.ZIndex = 100
  before.Size = UDim2.fromScale(1, 1)
  before.Parent = layer
  local mask = Instance.new("CanvasGroup")
  mask.Name = "Circle"
  mask.AnchorPoint = Vector2.new(0.5, 0.5)
  mask.Position = UDim2.fromOffset(x, y)
  mask.BackgroundTransparency = 1
  mask.ZIndex = before.ZIndex + 1
  mask.Parent = layer
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0.5, 0)
  corner.Parent = mask
  after.Size = UDim2.fromOffset(w, h)
  after.Parent = mask
  -- Parenting and automatic canvas sizing can reset cloned scroll views.
  local offsets = {}
  for _, node in ipairs(layer:GetDescendants()) do
    if node:IsA("ScrollingFrame") then
      local offset = node:GetAttribute("ExodusSnapshotOffset")
      if offset then
        offsets[node] = offset
        node:SetAttribute("ExodusSnapshotOffset", nil)
      end
    end
  end
  local stop
  local function finish()
    if stop then
      stop()
      stop = nil
    end
    if layer then
      table.clear(offsets)
      layer:Destroy()
      layer = nil
    end
  end
  local function draw(progress)
    local r = radius * progress
    mask.Size = UDim2.fromOffset(2 * r, 2 * r)
    after.Position = UDim2.fromOffset(r - x, r - y)
    local ready = true
    for node, offset in pairs(offsets) do
      if node.CanvasPosition ~= offset then node.CanvasPosition = offset end
      if node.CanvasPosition ~= offset then ready = false end
    end
    layer.GroupTransparency = ready and progress ^ 5 or 1
  end
  layer.GroupTransparency = 1
  layer.Parent = panel
  draw(0)
  local function cubic(t) return t < 0.5 and 4 * t ^ 3 or 1 - 4 * (1 - t) ^ 3 end
  stop = Motion.frames(lifetime, Motion.Duration.Theme, draw, finish, cubic)
  if not stop then finish() end
  return finish
end

return Transition
