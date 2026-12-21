--!optimize 2
-- Mantém texto e imagem na resolução nativa. Cada transição controla um
-- fator de opacidade. Fatores de pais e filhos se multiplicam.
local Fade = {}
local channels = setmetatable({}, {__mode = "k"})

local function render(channel)
  local node, key = channel.node, channel.key
  local value = node[key]
  -- Mudanças de tema ou estado durante a transição atualizam a cor base.
  if math.abs(value - channel.last) > 1e-6 then channel.base = value end
  local opacity = 1
  for layer in pairs(channel.layers) do opacity *= layer.alpha end
  local nextValue = opacity == 1 and channel.base or 1 - (1 - channel.base)*opacity
  if value ~= nextValue then node[key] = nextValue end
  channel.last = nextValue
end

local function attach(layer, node, key)
  local value = node[key]
  local properties = channels[node]
  local channel = properties and properties[key]
  if not channel then
    if not value or value >= 1 then return end
    properties = properties or {}
    channels[node] = properties
    channel = { node=node, key=key, base=value, last=value, layers={} }
    properties[key] = channel
  end
  if channel.layers[layer] then return end
  channel.layers[layer] = true
  table.insert(layer.items, channel)
  render(channel)
end

local function capture(layer, node)
  if node:IsA("UIStroke") then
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
  for _, child in ipairs(node:GetChildren()) do capture(layer, child) end
end

function Fade.new(root, alpha)
  local layer = {root=root, alpha=alpha, items={}}
  capture(layer, root)
  local added = root.DescendantAdded:Connect(function(node) capture(layer, node) end)
  function layer:draw(value)
    self.alpha = value
    for _, channel in ipairs(self.items) do render(channel) end
  end
  function layer:release()
    added:Disconnect()
    for _, channel in ipairs(self.items) do
      channel.layers[self] = nil
      -- Remover um fator já neutro não requer outra passagem de pintura.
      if self.alpha ~= 1 then render(channel) end
      if not next(channel.layers) then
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
