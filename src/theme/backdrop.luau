--!strict
--!optimize 2
-- Camera-space fallback for clients without a native background modifier.
-- No Lighting modifications. Only our own camera children are released.
local Backdrop = {}
local function competing(parent)
  for _, child in ipairs(parent:GetChildren()) do
    if child:IsA("DepthOfFieldEffect") and child.Enabled then return true end
  end
  return false
end

local function createStrip(folder)
  local plane = Instance.new("Part")
  plane.Name = "Backdrop"
  plane.Anchored = true
  plane.CanCollide, plane.CanTouch, plane.CanQuery = false, false, false
  plane.CastShadow = false
  plane.Material = Enum.Material.Glass
  plane.Transparency = 0.98
  plane.Size = Vector3.new(1, 1, 1)
  plane.Parent = folder
  local mesh = Instance.new("BlockMesh")
  mesh.Parent = plane
  return { part = plane, mesh = mesh }
end

function Backdrop.bind(panel, lifetime)
  local world = game:GetService("Workspace")
  local run = game:GetService("RunService")
  if not world or not run or not run.PreRender then return function() end end
  local enabled, camera, folder, focus, frame
  local strips = {}
  local corner = panel:FindFirstChildOfClass("UICorner")
  local lastCamera, lastBounds, lastSize, lastViewport, lastFov, lastRadius, lastDistance
  local function clear()
    if frame then frame:Disconnect() end
    if focus then focus:Destroy() end
    if folder then folder:Destroy() end
    camera, folder, focus, frame = nil, nil, nil, nil
    lastCamera = nil
    table.clear(strips)
  end
  local function project()
    local bounds, size = panel.AbsolutePosition, panel.AbsoluteSize
    local viewport = camera.ViewportSize
    if size.X <= 0 or size.Y <= 0 or viewport.Y <= 0 then
      folder.Parent = nil
      if focus then focus.Enabled = false end
      return
    end
    local pose = camera.CFrame
    local distance = math.abs(camera.NearPlaneZ) + 0.015
    local radius = math.min(size.X / 2, size.Y / 2, corner.CornerRadius.Offset)
    local reshape = size ~= lastSize or viewport ~= lastViewport or camera.FieldOfView ~= lastFov
      or radius ~= lastRadius or distance ~= lastDistance or not lastCamera
    if not reshape and lastCamera == pose and lastBounds == bounds and folder.Parent then return end
    lastCamera, lastBounds, lastSize, lastViewport = pose, bounds, size, viewport
    lastFov, lastRadius, lastDistance = camera.FieldOfView, radius, distance
    local unit = 2 * distance * math.tan(math.rad(camera.FieldOfView) / 2) / viewport.Y
    local center = camera.CFrame * CFrame.new((bounds.X + (size.X - viewport.X) / 2) * unit,
      (viewport.Y / 2 - bounds.Y - size.Y / 2) * unit, -distance)
    if not reshape then
      for _, item in ipairs(strips) do item.part.CFrame = center * item.offset end
      folder.Parent = camera
      if focus then focus.Enabled = true end
      return
    end
    local function strip(i, y, w, h)
      local item = strips[i]
      item.mesh.Scale = Vector3.new(math.max(0.001, w * unit), math.max(0.001, h * unit), 0.001)
      item.offset = CFrame.new(0, y * unit, 0)
      item.part.CFrame = center * item.offset
    end
    strip(1, 0, size.X, size.Y - 2 * radius)
    for i = 1, 3 do
      local d = (i - 0.5) * radius / 3
      local width = size.X - 2 * (radius - math.sqrt(radius * radius - d * d))
      local y = size.Y / 2 - radius + d
      strip(2 * i, y, width, radius / 3)
      strip(2 * i + 1, -y, width, radius / 3)
    end
    if folder.Parent ~= camera then folder.Parent = camera end
    if focus then focus.Enabled = true end
  end
  local function update()
    local ok = pcall(project)
    if not ok then clear() end
  end
  local function sync()
    clear()
    if not enabled or not panel.Visible or not panel.Parent or lifetime._destroyed then return end
    camera = world.CurrentCamera
    if not camera then return end
    local ok = pcall(function()
      folder = Instance.new("Folder")
      folder.Name = "ExodusBackdrop"
      for i = 1, 7 do strips[i] = createStrip(folder) end
      -- Never override an experience's depth settings. Keep the far field sharp.
      if not competing(camera) and not competing(game:GetService("Lighting")) then
        pcall(function()
          focus = Instance.new("DepthOfFieldEffect")
          focus.Name = "ExodusNear"
          focus.FarIntensity = 0
          focus.InFocusRadius = 0
          focus.FocusDistance = math.abs(camera.NearPlaneZ) + 0.10
          focus.NearIntensity = 0.95
          focus.Parent = camera
        end)
      end
      project()
      frame = run.PreRender:Connect(update)
    end)
    if not ok then clear() end
  end
  lifetime:connect(panel:GetPropertyChangedSignal("Visible"), sync)
  lifetime:connect(world:GetPropertyChangedSignal("CurrentCamera"), sync)
  lifetime:onDestroy(clear)
  return function(value)
    if enabled == value then return end
    enabled = value
    sync()
  end
end
return Backdrop
