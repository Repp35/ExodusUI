--!strict
--!optimize 2
-- [[ components ]]

local Spec = require(script.Parent.Parent.foundation.spec)
local Pointer = require(script.Parent.Parent.core.pointer)
local Motion = require(script.Parent.Parent.core.motion)
local Components = {}

-- components / viewport
function Components.Viewport(api, config)
  local viewport = Instance.new("ViewportFrame")
  viewport.Size = UDim2.fromScale(1, 1)
  viewport.BackgroundTransparency = 1
  viewport.Parent = api.Body
  local camera = Instance.new("Camera")
  camera.Parent = viewport
  viewport.CurrentCamera = camera
  api.Handle.Viewport = viewport
  api.Handle.Camera = camera
  local current
  return function(model)
    if model == current then return end
    for _, child in ipairs(viewport:GetChildren()) do
      if child ~= camera then child:Destroy() end
    end
    current = model
    if typeof(model) ~= "Instance" then return end
    local copy = model:Clone()
    if not copy then return end
    copy.Parent = viewport
    if config.Camera then
      camera.CFrame = config.Camera
      return
    end
    local center, size
    if copy:IsA("Model") then
      center, size = copy:GetBoundingBox()
    elseif copy:IsA("BasePart") then
      center, size = copy.CFrame, copy.Size
    else
      return
    end
    local distance = size.Magnitude / (2 * math.sin(math.rad(camera.FieldOfView / 2)))
    camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(0, 0, distance), center.Position)
  end
end

-- components / video
function Components.Video(api, config)
  local video = Instance.new("VideoFrame")
  video.Size = UDim2.fromScale(1, 1)
  video.BackgroundTransparency = 1
  video.Looped = config.Looped == true
  video.Volume = math.clamp(tonumber(config.Volume) or 0.5, 0, 1)
  video.Parent = api.Body
  api.Handle.Video = video
  return function(value)
    if type(value) ~= "string" or value == video.Video then return end
    video.Video = value
    video.Playing = config.Playing == true
  end
end

-- components / chart
function Components.Chart(api, config)
  local limit = math.clamp(math.floor(tonumber(config.Samples) or 32), 2, 128)
  local bars = {}
  for index = 1, limit do
    local bar = Instance.new("Frame")
    bar.BorderSizePixel = 0
    bar.AnchorPoint = Vector2.new(0, 1)
    bar.Position = UDim2.fromScale((index - 1) / limit, 1)
    bar.Size = UDim2.fromScale(0.8 / limit, 0)
    bar.Parent = api.Body
    bars[index] = bar
  end
  function api.Handle:Push(number)
    if type(number) ~= "number" then return end
    local data = table.clone(self.Value)
    if #data >= limit then table.remove(data, 1) end
    table.insert(data, number)
    self:SetValue(data)
  end
  return function(data, theme)
    if type(data) ~= "table" then return false end
    local min, max = config.Min or 0, config.Max or 100
    for index, bar in ipairs(bars) do
      local value = data[#data - limit + index]
      if type(value) ~= "number" then
        bar.Visible = false
        continue
      end
      bar.Visible = true
      bar.BackgroundColor3 = config.Color or theme.Accent
      local ratio = math.clamp((value - min) / math.max(max - min, 0.0001), 0, 1)
      api.Motion:to(bar, { Size = UDim2.fromScale(0.8 / limit, ratio) }, Motion.Duration.Feedback)
    end
  end
end

-- components / radio
function Components.Radio(api, config)
  local buttons = {}
  for i, value in ipairs(config.Values or {}) do
    local btn = Instance.new("TextButton")
    btn.Name = "Choice"
    btn.Text = tostring(value)
    btn.TextSize = Spec.TEXT.body
    btn.Size = UDim2.new(1, 0, 0, Spec.CONTROL_H)
    btn.Position = UDim2.fromOffset(0, (i - 1) * (Spec.CONTROL_H + Spec.CARD_GAP))
    btn.BorderSizePixel = 0
    btn.Parent = api.Body
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, Spec.RADIUS.control)
    corner.Parent = btn
    Pointer.activate(api.Lifetime, btn, function()
      if api.Handle._enabled then api.Handle:SetValue(value) end
    end)
    buttons[i] = btn
  end
  return function(value, theme)
    if not table.find(config.Values, value) then return false end
    for i, btn in ipairs(buttons) do
      btn.TextColor3 = theme.Text
      api.Motion:to(btn, { BackgroundColor3 = config.Values[i] == value and theme.DropdownSelected or theme.HeaderButton })
    end
  end
end

-- components / passthrough
function Components.Passthrough(api, config)
  local node = config.Instance
  if typeof(node) ~= "Instance" or not node:IsA("GuiObject") then error("Instance precisa ser GuiObject") end
  local copy = node:Clone()
  copy.Parent = api.Body
  api.Handle.Content = copy
end

return Components
