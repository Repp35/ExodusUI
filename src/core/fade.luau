--!strict
--!optimize 2
-- [[ fade ]]

local Fade = {}
local masked = setmetatable({}, { __mode = "k" })
local channels = setmetatable({}, { __mode = "k" })

-- render
local function render(channel)
  local node, key = channel.node, channel.key
  local value = node[key]
  if math.abs(value - channel.last) > 1e-6 then channel.base = value end
  local opacity = if channel.primary then channel.primary.alpha else 1
  if channel.extra then
    for layer in pairs(channel.extra) do
      opacity *= layer.alpha
    end
  end
  local nextValue = opacity == 1 and channel.base or 1 - (1 - channel.base) * opacity
  if masked[node] then
    masked[node] = channel.base
    nextValue = 1
  end
  if value ~= nextValue then node[key] = nextValue end
  channel.last = nextValue
end

-- Keep state changes underneath any active opacity layers.
function Fade.setBase(node, key, value)
  local channel = channels[node] and channels[node][key]
  if channel then
    channel.base = value
    render(channel)
  elseif masked[node] then
    masked[node] = value
  else
    node[key] = value
  end
end

function Fade.maskShadow(node, hide)
  local channel = channels[node] and channels[node].Transparency
  if hide then
    if masked[node] then return end
    masked[node] = channel and channel.base or node.Transparency
    node.Transparency = 1
    if channel then channel.last = 1 end
  elseif masked[node] then
    local base = masked[node]
    masked[node] = nil
    if channel then render(channel) else node.Transparency = base end
  end
end

-- attach
local function attach(layer, node, key)
  local value = node[key]
  local properties = channels[node]
  local channel = properties and properties[key]
  if not channel then
    if not value or (value >= 1 and node.ClassName ~= "UIShadow") then return end
    properties = properties or {}
    channels[node] = properties
    channel = { node = node, key = key, base = masked[node] or value, last = value, primary = layer }
    properties[key] = channel
  else
    if channel.primary == layer then return end
    local extra = channel.extra or {}
    if extra[layer] then return end
    extra[layer] = true
    channel.extra = extra
  end
  table.insert(layer.items, channel)
  render(channel)
end

-- capture
local function capture(layer, node, single)
  if node:IsA("UIStroke") or node.ClassName == "UIBlur" or node.ClassName == "UIShadow" then
    attach(layer, node, "Transparency")
    return
  end
  if not node:IsA("GuiObject") or (node ~= layer.root and not node.Visible) then return end
  attach(layer, node, "BackgroundTransparency")
  if node:IsA("TextLabel") or node:IsA("TextButton") or node:IsA("TextBox") then
    attach(layer, node, "TextTransparency")
    attach(layer, node, "TextStrokeTransparency")
  elseif node:IsA("ImageLabel") or node:IsA("ImageButton") or node:IsA("ViewportFrame") then
    attach(layer, node, "ImageTransparency")
  elseif node:IsA("ScrollingFrame") then
    attach(layer, node, "ScrollBarImageTransparency")
  end
  if single then return end
  for _, child in ipairs(node:GetChildren()) do
    capture(layer, child)
  end
end

-- fade / new
function Fade.new(root, alpha)
  local layer = { root = root, alpha = alpha, items = {} }
  capture(layer, root)
  local added = root.DescendantAdded:Connect(function(node) capture(layer, node, true) end)
  function layer:draw(value)
    if self.alpha == value then return end
    self.alpha = value
    for _, channel in ipairs(self.items) do
      render(channel)
    end
  end
  function layer:release()
    added:Disconnect()
    for _, channel in ipairs(self.items) do
      local extra = channel.extra
      if channel.primary == self then
        local replacement = if extra then next(extra) else nil
        channel.primary = replacement
        if replacement then extra[replacement] = nil end
      elseif extra then
        extra[self] = nil
      end
      if extra and not next(extra) then channel.extra = nil end
      if self.alpha ~= 1 then render(channel) end
      if not channel.primary then
        local properties = channels[channel.node]
        properties[channel.key] = nil
        if not next(properties) then channels[channel.node] = nil end
      end
    end
    table.clear(self.items)
  end
  return layer
end

return Fade
