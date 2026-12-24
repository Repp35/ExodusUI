--!strict
--!optimize 2
-- [[ viewport ]]

local Geometry = require(script.Parent.Parent.foundation.geometry)
local Pointer = require(script.Parent.Parent.core.pointer)
local Layout = require(script.Parent.Parent.foundation.layout)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Overlay = require(script.Parent.overlay)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.controls)
local Viewport = {}

-- viewport / attach
function Viewport.attach(ctx, config, view)
  local window, gui, lifetime, motion = ctx.window, ctx.gui, ctx.lifetime, ctx.motion
  local inputService = game:GetService("UserInputService")
  local panel = view.panel
  local nav = view.nav
  local pages = view.pages
  local rail = view.rail
  local pageLimit = view.pageLimit
  local footer = view.footer
  local launcher = view.launcher
  local launcherW = view.launcherW
  local launcherH = view.launcherH
  local metrics = view.metrics
  local size = view.size
  local tabWidth = view.tabWidth
  local contentTop = view.contentTop
  local titleBar = view.titleBar
  local actionsBar = view.actionsBar
  local maximize = view.maximize
  local restoreMark = view.restoreMark
  local square = view.square
  local scale = Instance.new("UIScale")
  scale.Parent = panel
  local targetScale, manualFit = 1, nil
  local touchLayout = inputService.TouchEnabled and (not inputService.MouseEnabled or inputService.PreferredInput == Enum.PreferredInput.Touch)
  local mobileFactor = touchLayout and Spec.MOBILE_CONTENT_SCALE or 1
  local manualSize, restore, mode = nil, nil, "Window"
  local logicalWidth, logicalHeight

  -- window sizing and positioning
  local function fit(duration, position)
    if window._closing then return end
    local viewport = gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local base, forcedScale = manualSize or size, nil
    if mode ~= "Window" then
      base, forcedScale = Geometry.fill(viewport, mode == "Full" and 0 or metrics.WINDOW_EDGE_MARGIN, restore.scale / mobileFactor)
      position = UDim2.fromScale(0.5, 0.5)
    end
    local width = math.max(1, base.X.Scale * viewport.X + base.X.Offset)
    local height = math.max(1, base.Y.Scale * viewport.Y + base.Y.Offset)
    logicalWidth, logicalHeight = width / mobileFactor, height / mobileFactor
    local fittedSize = UDim2.new(base.X.Scale / mobileFactor, base.X.Offset / mobileFactor, base.Y.Scale / mobileFactor, base.Y.Offset / mobileFactor)
    local maxWidth = Spec.CONTENT_MAX_W + 2 * Spec.PAD
    local restoring = position and mode == "Window" and duration and duration > 0
    if not restoring then pageLimit.MaxSize = Vector2.new(restore and restore.pageWidth or maxWidth, math.huge) end
    local function releaseWidth() pageLimit.MaxSize = Vector2.new(maxWidth, math.huge) end
    motion:to(panel, { Size = fittedSize }, duration or 0, restoring and releaseWidth or nil, Motion.Curve.Smooth)
    if position then motion:to(panel, { Position = position }, duration or 0, nil, Motion.Curve.Smooth) end
    local widthForNav = math.max(Spec.TAB_WIDTH_MIN, math.min(restore and restore.navWidth or tabWidth, math.floor(logicalWidth * 0.34)))
    nav.Size = UDim2.new(0, widthForNav, 1, -contentTop - Spec.FOOTER_H)
    rail.Size = UDim2.new(0, widthForNav - 2 * Spec.RAIL_INSET, 1, -contentTop - Spec.FOOTER_H - 2 * Spec.RAIL_INSET)
    pages.Position = UDim2.new(0.5, widthForNav / 2, 0, contentTop)
    pages.Size = UDim2.new(1, -widthForNav, 1, -contentTop - Spec.FOOTER_H)
    local margin = manualSize and 0 or metrics.WINDOW_EDGE_MARGIN
    local limit = math.max(0.1, math.min((viewport.X - margin) / width, (viewport.Y - margin) / height))
    local baseFit = forcedScale or (config.AutoScale == false and 1 or math.min(manualFit or 1, limit))
    if mobileFactor > 1 and not forcedScale and not manualSize and not config.Size and config.AutoScale ~= false then
      baseFit = math.min(baseFit, Spec.MOBILE_VIEWPORT_FRACTION * math.min(viewport.X / width, viewport.Y / height))
    end
    targetScale = baseFit * mobileFactor
    motion:to(scale, { Scale = targetScale }, 0)
  end
  fit()
  local function clampPanelPosition(settle)
    if mode ~= "Window" or config.AllowOffscreen == true or window._closing then return end
    local viewport = gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local w, h = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
    if settle and config.AllowOffscreen ~= "partial" then
      w = (panel.Size.X.Scale * viewport.X + panel.Size.X.Offset) * targetScale
      h = (panel.Size.Y.Scale * viewport.Y + panel.Size.Y.Offset) * targetScale
    end
    if w <= 0 or h <= 0 then return end
    local centerX = panel.Position.X.Scale * viewport.X + panel.Position.X.Offset
    local centerY = panel.Position.Y.Scale * viewport.Y + panel.Position.Y.Offset
    if settle and config.AllowOffscreen ~= "partial" then
      if w <= viewport.X and h <= viewport.Y then
        local bounded = Layout.bounds(panel.Position, viewport, w, h, panel.AnchorPoint) or panel.Position
        centerX = bounded.X.Scale * viewport.X + bounded.X.Offset
        centerY = bounded.Y.Scale * viewport.Y + bounded.Y.Offset
      else
        local halfW, halfH = math.min(w, viewport.X) / 2, math.min(h, viewport.Y) / 2
        centerX = math.clamp(centerX, halfW, viewport.X - halfW)
        centerY = math.clamp(centerY, halfH, viewport.Y - halfH)
      end
    else
      local minCenterX = math.min(Spec.DRAG_MIN_VISIBLE_X, w, viewport.X) - w / 2
      centerX = math.clamp(centerX, math.min(minCenterX, viewport.X / 2), math.max(viewport.X - minCenterX, viewport.X / 2))
      centerY = math.clamp(centerY, h / 2, math.max(h / 2, viewport.Y - math.min(Spec.DRAG_MIN_VISIBLE_Y, h) + h / 2))
    end
    local goal = UDim2.new(0.5, centerX - viewport.X * 0.5, 0.5, centerY - viewport.Y * 0.5)
    if settle then
      Motion.returnToBounds(motion, panel, goal)
    else
      motion:to(panel, { Position = goal }, 0)
    end
  end
  function window:GetAllowOffscreen() return config.AllowOffscreen end
  local function fitLauncher()
    if config.AllowOffscreen == true then return end
    local visible = config.AllowOffscreen == "partial" and Spec.MINI_DRAG_VISIBLE or nil
    local position = Layout.bounds(launcher.Position, gui.AbsoluteSize, launcherW, launcherH, launcher.AnchorPoint, visible)
    if position then Motion.returnToBounds(motion, launcher, position) end
  end
  function window:Fit()
    fitLauncher()
    fit()
    clampPanelPosition(true)
    for _, mini in pairs(window.Minis) do
      mini:Fit()
    end
  end
  local function setMode(nextMode)
    if window._closing or nextMode == mode then return end
    Pointer.cancelInside(panel)
    view.stopTransition()
    if mode == "Window" then
      local available = (logicalWidth or metrics.PANEL_W) - nav.Size.X.Offset
      restore = {
        size = manualSize,
        position = panel.Position,
        scale = targetScale,
        navWidth = nav.Size.X.Offset,
        pageWidth = math.clamp(available, 1, Spec.CONTENT_MAX_W + 2 * Spec.PAD),
      }
    end
    local position
    mode = nextMode
    if mode == "Window" then
      manualSize = restore.size
      position = restore.position
      restore = nil
    end
    if restoreMark then
      restoreMark.Visible = mode ~= "Window"
      square.Visible = not restoreMark.Visible
    end
    local duration = panel.Visible and not window._intro and Motion.Duration.PageIn or 0
    fit(duration, position)
  end
  function window:Maximize() setMode(mode == "Window" and "Maximized" or "Window") end
  function window:Restore() setMode("Window") end
  function window:IsMaximized() return mode == "Maximized" end
  function window:IsFullscreen() return mode == "Full" end
  function window:SetFullscreen(value)
    if value then
      setMode("Full")
    elseif mode == "Full" then
      setMode("Window")
    end
  end
  window.SetViewportMode = window.SetFullscreen
  function window:Center() motion:to(panel, { Position = UDim2.fromScale(0.5, 0.5) }, 0) end
  function window:ResetSize(fraction)
    window:Restore()
    manualSize, manualFit = nil, nil
    if type(fraction) == "number" and fraction > 0 and fraction < 1 then
      fit()
      if logicalWidth then
        manualFit = targetScale / mobileFactor
        manualSize = UDim2.fromOffset(
          math.max(Spec.WINDOW_MIN_W, logicalWidth * fraction) * mobileFactor,
          math.max(Spec.WINDOW_MIN_H, logicalHeight * fraction) * mobileFactor
        )
      end
    end
    window:Center()
    window:Fit()
  end
  function window:SetAllowOffscreen(value)
    config.AllowOffscreen = value
    window:Fit()
  end
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
    Pointer.cancelInside(panel)
    fitLauncher()
    fit()
    clampPanelPosition(true)
  end)
  function window:SetSize(size)
    if typeof(size) ~= "UDim2" then
      warn("[ExodusUi] SetSize precisa de um UDim2.")
      return
    end
    window:Restore()
    manualSize, manualFit = size, nil
    window:Fit()
  end
  local dragStart, startPosition, target, lastClick, moved
  Controls.drag(lifetime, titleBar, function(input)
    if Overlay.busy() then return false end
    local overAction = false
    local okObjects, objects = pcall(function() return gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y) end)
    if okObjects and type(objects) == "table" then
      for _, object in ipairs(objects) do
        local node = object
        while node do
          if node == actionsBar then
            overAction = true
            break
          end
          node = node.Parent
        end
        if overAction then break end
      end
    end
    if overAction then return false end
    moved, target = false, nil
    dragStart = input.Position
    startPosition = panel.Position
    motion:to(panel, { Position = startPosition }, 0)
  end, function(input)
    local delta = input.Position - dragStart
    moved, lastClick = true, nil
    if mode ~= "Window" then return end
    target = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
    motion:to(panel, { Position = target }, config.SmoothDrag == false and 0 or 0.075, nil, Motion.Curve.Enter)
  end, function(tap)
    if target then
      motion:to(panel, { Position = target }, 0)
      clampPanelPosition()
      clampPanelPosition(true)
    elseif tap and not moved and maximize.Visible then
      local now = os.clock()
      if lastClick and now - lastClick < 0.32 then
        lastClick = nil
        window:Maximize()
      else
        lastClick = now
      end
    end
  end)
  local function panelCenter()
    local viewport = gui.AbsoluteSize
    return Vector2.new(panel.Position.X.Scale * viewport.X + panel.Position.X.Offset, panel.Position.Y.Scale * viewport.Y + panel.Position.Y.Offset)
  end
  local function setPanelCenter(center)
    local viewport = gui.AbsoluteSize
    panel.Position = UDim2.new(0.5, center.X - viewport.X * 0.5, 0.5, center.Y - viewport.Y * 0.5)
  end
  local function resizeCorner(handle)
    local startCursor, startCenter, startWidth, startHeight, startFit
    Pointer.drag(lifetime, handle, function(event)
      if mode ~= "Window" or Overlay.busy() or not logicalWidth then return false end
      startCursor, startCenter, startFit = event.Position, panelCenter(), targetScale / mobileFactor
      startWidth, startHeight = logicalWidth * targetScale, logicalHeight * targetScale
      local page = window._selectedTab and window._selectedTab.Instance
      if page and page.ClearInertialScrolling then page:ClearInertialScrolling() end
      motion:to(panel, { Position = panel.Position }, 0)
    end, function(event)
      local view = gui.AbsoluteSize
      local bounded = config.AllowOffscreen ~= true and config.AllowOffscreen ~= "partial"
      local right = bounded and view.X - startCenter.X + startWidth / 2 or view.X
      local bottom = bounded and view.Y - startCenter.Y + startHeight / 2 or view.Y
      local function dimension(start, delta, minimum, available)
        local low = math.min(start, minimum * targetScale)
        return math.clamp(start + delta, low, math.max(low, available))
      end
      local width = dimension(startWidth, event.Position.X - startCursor.X, Spec.WINDOW_MIN_W, right)
      local height = dimension(startHeight, event.Position.Y - startCursor.Y, Spec.WINDOW_MIN_H, bottom)
      manualSize = UDim2.fromOffset(width / startFit, height / startFit)
      manualFit = startFit
      fit()
      setPanelCenter(Vector2.new(startCenter.X + (width - startWidth) / 2, startCenter.Y + (height - startHeight) / 2))
    end, function() clampPanelPosition(true) end)
  end
  local function edgeMove(handle)
    local startCursor, startCenter
    Controls.drag(lifetime, handle, function(event)
      if mode ~= "Window" or Overlay.busy() then return false end
      startCursor = event.Position
      startCenter = panelCenter()
      motion:to(panel, { Position = panel.Position }, 0)
    end, function(event)
      local dx = event.Position.X - startCursor.X
      local dy = event.Position.Y - startCursor.Y
      setPanelCenter(Vector2.new(startCenter.X + dx, startCenter.Y + dy))
      clampPanelPosition()
    end, function() clampPanelPosition(true) end)
  end
  if config.Resizable ~= false then
    local grip = Instance.new("Frame")
    grip.Name = "ResizeGrip"
    grip.Active = true
    grip.BackgroundTransparency = 1
    grip.BorderSizePixel = 0
    grip.AnchorPoint = Vector2.new(1, 1)
    grip.Position = UDim2.new(1, -Spec.RESIZE_GRIP_OFFSET, 1, -Spec.RESIZE_GRIP_OFFSET)
    local gripSize = mobileFactor > 1 and Spec.MOBILE_RESIZE_GRIP or Spec.RESIZE_GRIP
    grip.Size = UDim2.fromOffset(gripSize, gripSize)
    grip.ZIndex = Spec.LAYER.ResizeGrip + 1
    grip.Parent = panel
    Assets.createIcon(grip, "exodus.resize", { ImageTransparency = 0.32 })
    footer.Size = UDim2.new(1, -gripSize - Spec.RESIZE_GRIP_OFFSET, 0, Spec.FOOTER_H)
    resizeCorner(grip)
    window._resizeGrip = grip
  end
  local function moveBand(name, anchor, position, size)
    local handle = Instance.new("Frame")
    handle.Name = name
    handle.Active = true
    handle.BackgroundTransparency = 1
    handle.BorderSizePixel = 0
    handle.AnchorPoint = anchor
    handle.Position = position
    handle.Size = size
    handle.ZIndex = Spec.LAYER.EdgeMove
    handle.Parent = panel
    edgeMove(handle)
    return handle
  end
  if config.MoveBands == true then
    moveBand("MoveLeft", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(0, Spec.EDGE_MOVE, 1, 0))
    moveBand("MoveRight", Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), UDim2.new(0, Spec.EDGE_MOVE, 1, 0))
    moveBand("MoveBottom", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, Spec.EDGE_MOVE))
  end
  return fit, fitLauncher
end

return Viewport
