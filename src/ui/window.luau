--!strict
--!optimize 2
-- [[ window ]]

local Backdrop = require(script.Parent.Parent.theme.backdrop)
local Geometry = require(script.Parent.Parent.foundation.geometry)
local Pointer = require(script.Parent.Parent.core.pointer)
local Shortcuts = require(script.Parent.Parent.core.shortcuts)
local Navigation = require(script.Parent.navigation)
local Profiles = require(script.Parent.Parent.core.profiles)
local Layout = require(script.Parent.Parent.foundation.layout)
local Transition = require(script.Parent.Parent.theme.transition)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Config = require(script.Parent.Parent.core.config)
local Env = require(script.Parent.Parent.core.env)
local Lifetime = require(script.Parent.Parent.core.lifetime)
local TabModule = require(script.Parent.tab)
local MiniModule = require(script.Parent.mini)
local Overlay = require(script.Parent.overlay)
local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.controls)
local WindowModule = {}

-- corner
local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end
local function stroke(parent) return Motion.outline(parent) end

-- window module / create
function WindowModule.create(lib, config)
  if type(config) == "string" then config = { Title = config } end
  if config ~= nil and type(config) ~= "table" then
    warn("[ExodusUi] CreateWindow aceita título ou tabela.")
    return nil
  end
  config = table.clone(config or {})
  if config.AllowOffscreen == nil then config.AllowOffscreen = true end
  if type(config.Title) ~= "string" or config.Title == "" then config.Title = "Exodus" end
  if config.OnRestart ~= nil and type(config.OnRestart) ~= "function" then
    warn("[ExodusUi] CreateWindow: OnRestart precisa ser uma função.")
    config.OnRestart = nil
  end

  -- window defaults
  local theme = Theme.current
  if type(config.Theme) == "string" and config.Theme ~= "" and lib.SetTheme then
    pcall(lib.SetTheme, lib, config.Theme)
    theme = Theme.current
  end
  local parentGui = Env.parentGui()
  if not parentGui then
    warn("[ExodusUi] Nao foi possivel encontrar um Gui pai (CoreGui/PlayerGui).")
    return nil
  end
  local lifetime = Lifetime.new()
  local motion = Motion.new(lifetime, config.Animations)
  local inputService = game:GetService("UserInputService")
  local metrics = Spec.windowMetrics(inputService)
  local selectedFont = config.Font or lib._defaultFont
  local function applyFont(object) Spec.applyTextRole(object, selectedFont) end
  local size = config.Size or UDim2.fromOffset(metrics.PANEL_W, metrics.PANEL_H)
  if typeof(size) ~= "UDim2" then size = UDim2.fromOffset(metrics.PANEL_W, metrics.PANEL_H) end
  local tabWidth = State.clampNumber(config.TabWidth, Spec.TAB_WIDTH_MIN, Spec.TAB_WIDTH_MAX, metrics.TAB_WIDTH)
  local navLimit = math.floor(State.clampNumber(config.NavLimit, 1, 100, 8))
  local footerLimit = math.floor(State.clampNumber(config.FooterLimit, 1, 20, 4))
  local font = Spec.resolveFont(config.Font or lib._defaultFont or Enum.Font.Gotham)
  local logo = config.Logo or lib._defaultLogo or "exodus.logo"
  if config.Folder then lib:SetConfigFolder(config.Folder) end
  local folder = lib._configFolder
  local minimizeKey = config.MinimizeKey or Enum.KeyCode.LeftControl
  if not Shortcuts.valid(minimizeKey) then
    warn("[ExodusUi] CreateWindow: MinimizeKey precisa ser um Enum.KeyCode.")
    minimizeKey = Enum.KeyCode.LeftControl
  end

  -- screen gui
  local gui = Instance.new("ScreenGui")
  gui.Name = "ExodusUi"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 10
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  local mounted = pcall(function() gui.Parent = parentGui end)
  if not mounted then
    local player = game:GetService("Players").LocalPlayer
    if not player then
      gui:Destroy()
      lifetime:destroy()
      return nil
    end
    gui.Parent = player:WaitForChild("PlayerGui")
  end
  lifetime:connect(gui.DescendantAdded, function(object)
    applyFont(object)
    Spec.refreshTextColor(object)
    Motion.feedback(object, motion, theme)
  end)

  -- window panel
  local panel = Instance.new("Frame")
  panel.Name = "Panel"
  panel.BackgroundColor3 = theme.Panel
  panel.BackgroundTransparency = theme.TransparencyTable.Panel or 0.03
  panel.BorderSizePixel = 0
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.fromScale(0.5, 0.5)
  panel.Size = size
  panel.Visible = false
  panel.Interactable = false
  panel.Active = true
  panel.ClipsDescendants = true
  panel.ZIndex = Spec.LAYER.Panel
  panel.Parent = gui
  corner(panel, theme.RadiusTable.Panel or Spec.RADIUS.panel)
  Motion.outline(panel, true)
  local shadow = panel:FindFirstChild("ExodusShadow")
  if shadow then
    local resting = shadow.Transparency
    local function edgeShadow()
      local p, size, view = panel.AbsolutePosition, panel.AbsoluteSize, gui.AbsoluteSize
      local distance = math.min(p.X, p.Y, view.X - p.X - size.X, view.Y - p.Y - size.Y)
      shadow.Transparency = 1 - (1 - resting) * math.clamp((distance - 8) / 24, 0, 1)
    end
    lifetime:connect(panel:GetPropertyChangedSignal("AbsolutePosition"), edgeShadow)
    lifetime:connect(panel:GetPropertyChangedSignal("AbsoluteSize"), edgeShadow)
    lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), edgeShadow)
    edgeShadow()
  end
  local backdrop = Backdrop.bind(panel, lifetime)
  local updateArtwork = Assets.artwork(panel, motion)
  local reflection = Instance.new("Frame")
  reflection.Name = "Reflection"
  reflection.Size = UDim2.fromScale(1, 1)
  reflection.BackgroundTransparency = 0.95
  reflection.BorderSizePixel = 0
  reflection.ZIndex = 0
  reflection.Parent = panel
  local reflectionCorner = corner(reflection, theme.RadiusTable.Panel)
  local light = Instance.new("UIGradient")
  light.Rotation = 42
  light.Transparency = NumberSequence.new(0, 1)
  light.Parent = reflection
  local sheen = Instance.new("UIGradient")
  sheen.Name = "Glass"
  sheen.Rotation = 42
  sheen.Transparency = NumberSequence.new(0, 0.11)
  sheen.Parent = panel

  -- title bar
  local titleBar = Instance.new("Frame")
  titleBar.Active = true
  titleBar.Name = "TitleBar"
  titleBar.BackgroundColor3 = theme.TitleBar
  titleBar.BorderSizePixel = 0
  local topBarInset = Spec.TITLEBAR_INSET
  local contentTop = topBarInset + metrics.TITLE_H + Spec.TITLEBAR_CONTENT_GAP
  titleBar.Position = UDim2.fromOffset(topBarInset, topBarInset)
  titleBar.Size = UDim2.new(1, -2 * topBarInset, 0, metrics.TITLE_H)
  titleBar.Parent = panel
  corner(titleBar, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  stroke(titleBar)
  local logoHolder = Instance.new("Frame")
  logoHolder.Name = "LogoHolder"
  logoHolder.BackgroundTransparency = 1
  logoHolder.AnchorPoint = Vector2.new(0, 0.5)
  logoHolder.Position = UDim2.new(0, Spec.INSET, 0.5, 0)
  logoHolder.Size = UDim2.fromOffset(metrics.LOGO_SIZE, metrics.LOGO_SIZE)
  logoHolder.Parent = titleBar
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = config.Title
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  titleLabel.TextColor3 = Spec.textColor(titleLabel, theme.Text)
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = Spec.TITLE_TEXT_SIZE
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.Position =
    UDim2.fromOffset(Spec.INSET + metrics.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, config.SubTitle and metrics.TITLEBAR_TITLE_Y_SUB or metrics.TITLEBAR_TITLE_Y)
  titleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_TITLE_H)
  titleLabel.Parent = titleBar
  local heart = Instance.new("Frame")
  heart.Name = "KawaiiHeart"
  heart.BackgroundTransparency = 1
  heart.Visible = false
  heart.Size = UDim2.fromOffset(14, Spec.TITLEBAR_TITLE_H)
  heart.Parent = titleBar
  local function alignHeart()
    if not heart.Visible then return end
    local bounds = titleLabel.TextBounds
    local used = math.min(bounds and bounds.X or 0, math.max(0, titleLabel.AbsoluteSize.X))
    heart.Position = UDim2.fromOffset(titleLabel.Position.X.Offset + used + 3, titleLabel.Position.Y.Offset)
  end
  lifetime:connect(titleLabel:GetPropertyChangedSignal("TextBounds"), alignHeart)
  lifetime:connect(titleLabel:GetPropertyChangedSignal("AbsoluteSize"), alignHeart)
  local subtitleLabel
  if config.SubTitle then
    subtitleLabel = Instance.new("TextLabel")
    subtitleLabel.Name = "SubTitle"
    subtitleLabel.BackgroundTransparency = 1
    subtitleLabel.Text = config.SubTitle
    subtitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    subtitleLabel.TextColor3 = Spec.textColor(subtitleLabel, theme.TextMuted)
    subtitleLabel.TextTransparency = theme.TransparencyTable.SecondaryText or 0.4
    subtitleLabel.Font = Enum.Font.Gotham
    subtitleLabel.TextSize = Spec.TEXT.small
    subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    subtitleLabel.Position = UDim2.fromOffset(Spec.INSET + metrics.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, metrics.TITLEBAR_TITLE_Y_SUB + Spec.TITLEBAR_TITLE_H)
    subtitleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_SUB_H)
    subtitleLabel.Parent = titleBar
  end

  -- navigation rail and pages
  local nav = Instance.new("ScrollingFrame")
  nav.Name = "Nav"
  nav.BackgroundTransparency = 1
  nav.BorderSizePixel = 0
  nav.Position = UDim2.fromOffset(0, contentTop)
  nav.Size = UDim2.new(0, tabWidth, 1, -contentTop - Spec.FOOTER_H)
  nav.ScrollBarThickness = Spec.SCROLLBAR
  nav.ScrollBarImageColor3 = theme.Scrollbar
  nav.AutomaticCanvasSize = Enum.AutomaticSize.Y
  nav.CanvasSize = UDim2.new(0, 0, 0, 0)
  nav.ScrollingDirection = Enum.ScrollingDirection.Y
  nav.Parent = panel
  local navLayout = Instance.new("UIListLayout")
  navLayout.SortOrder = Enum.SortOrder.LayoutOrder
  navLayout.Padding = UDim.new(0, Spec.CARD_GAP)
  navLayout.Parent = nav
  local navPadding = Instance.new("UIPadding")
  navPadding.PaddingTop = UDim.new(0, Spec.GAP)
  navPadding.PaddingBottom = UDim.new(0, Spec.GAP)
  navPadding.PaddingLeft = UDim.new(0, Spec.GAP)
  navPadding.PaddingRight = UDim.new(0, Spec.GAP)
  navPadding.Parent = nav
  Layout.scrollList(lifetime, nav, navLayout, 2 * Spec.GAP)
  local pages = Instance.new("Frame")
  pages.Name = "Pages"
  pages.ClipsDescendants = true
  pages.BackgroundTransparency = 1
  pages.Position = UDim2.new(0.5, tabWidth / 2, 0, contentTop)
  pages.Size = UDim2.new(1, -tabWidth, 1, -contentTop - Spec.FOOTER_H)
  pages.AnchorPoint = Vector2.new(0.5, 0)
  local pageLimit = Instance.new("UISizeConstraint")
  pageLimit.MaxSize = Vector2.new(Spec.CONTENT_MAX_W + 2 * Spec.PAD, math.huge)
  pageLimit.Parent = pages
  pages.Parent = panel

  -- footer layout
  local footer = Instance.new("ScrollingFrame")
  footer.Name = "Footer"
  footer.BackgroundTransparency = 1
  footer.BorderSizePixel = 0
  footer.AnchorPoint = Vector2.new(0, 1)
  footer.Position = UDim2.new(0, 0, 1, 0)
  footer.Size = UDim2.new(1, 0, 0, Spec.FOOTER_H)
  footer.ScrollingDirection = Enum.ScrollingDirection.X
  footer.ScrollBarThickness = 0
  footer.AutomaticCanvasSize = Enum.AutomaticSize.None
  footer.CanvasSize = UDim2.new(0, 0, 0, 0)
  footer.Parent = panel
  local footerLayout = Instance.new("UIListLayout")
  footerLayout.FillDirection = Enum.FillDirection.Horizontal
  footerLayout.SortOrder = Enum.SortOrder.LayoutOrder
  footerLayout.Padding = UDim.new(0, Spec.CARD_GAP)
  footerLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
  footerLayout.VerticalAlignment = Enum.VerticalAlignment.Center
  footerLayout.Parent = footer
  local footerPadding = Instance.new("UIPadding")
  footerPadding.PaddingLeft = UDim.new(0, Spec.INSET)
  footerPadding.PaddingRight = UDim.new(0, Spec.INSET)
  footerPadding.Parent = footer
  Layout.scrollList(lifetime, footer, footerLayout, 2 * Spec.INSET, true)

  -- window launcher
  local launcherShape = config.LauncherShape
  if launcherShape ~= "square" and launcherShape ~= "pill" and launcherShape ~= "circle" then launcherShape = "square" end
  local launcherW = launcherShape == "pill" and Spec.LAUNCHER_PILL_W or Spec.LAUNCHER_SIZE
  local launcherH = Spec.LAUNCHER_SIZE
  local launcher = Instance.new("Frame")
  launcher.Name = "Launcher"
  launcher.BackgroundTransparency = 1
  launcher.BorderSizePixel = 0
  launcher.AnchorPoint = Vector2.new(0, 1)
  launcher.Position = UDim2.new(0, Spec.LAUNCHER_MARGIN, 1, -Spec.LAUNCHER_MARGIN)
  launcher.Size = UDim2.fromOffset(launcherW, launcherH)
  launcher.Visible = false
  launcher.ZIndex = Spec.LAYER.Launcher
  launcher.Parent = gui
  local reopen = Instance.new("TextButton")
  reopen.Name = "Reopen"
  reopen.BackgroundColor3 = theme.FloatingButton
  reopen.BackgroundTransparency = theme.TransparencyTable.FloatingButton or 0.1
  reopen.BorderSizePixel = 0
  reopen.Text = ""
  reopen.TextColor3 = Spec.textColor(reopen, theme.Text)
  reopen.Font = Enum.Font.GothamMedium
  reopen.TextSize = Spec.TEXT.control
  reopen.Position = UDim2.fromOffset(Spec.LAUNCHER_INSET, Spec.LAUNCHER_INSET)
  reopen.Size = UDim2.new(1, -2 * Spec.LAUNCHER_INSET, 1, -2 * Spec.LAUNCHER_INSET)
  reopen.Parent = launcher
  local reopenLogo = Instance.new("Frame")
  reopenLogo.AnchorPoint = Vector2.new(0.5, 0.5)
  reopenLogo.Position = UDim2.fromScale(0.5, 0.5)
  reopenLogo.Size = UDim2.fromOffset(Spec.LAUNCHER_LOGO, Spec.LAUNCHER_LOGO)
  reopenLogo.BackgroundTransparency = 1
  reopenLogo.Parent = reopen
  local reopenLetter = Instance.new("TextLabel")
  reopenLetter.Name = "Letter"
  reopenLetter.BackgroundTransparency = 1
  reopenLetter.Size = UDim2.fromScale(1, 1)
  reopenLetter.Font = Enum.Font.GothamBold
  reopenLetter.TextSize = Spec.TEXT.glyph
  reopenLetter.TextColor3 = Spec.textColor(reopenLetter, theme.Text)
  reopenLetter.TextXAlignment = Enum.TextXAlignment.Center
  reopenLetter.TextYAlignment = Enum.TextYAlignment.Center
  reopenLetter.Parent = reopen
  local launcherLetter = config.LauncherContent == "letter"
  local function applyLauncherContent()
    if launcherLetter then
      local title = config.Title or ""
      reopenLetter.Text = title ~= "" and title:sub(1, 1):upper() or "E"
      reopenLogo.Visible = false
      reopenLetter.Visible = true
    else
      reopenLetter.Visible = false
      reopenLogo.Visible = true
    end
  end
  applyLauncherContent()
  corner(reopen, launcherShape == "square" and (Spec.RADIUS.miniSquare or 12) or (theme.RadiusTable.Pill or 999))
  Motion.outline(reopen, true)
  local launcherPress, launcherRelease = Motion.pressScale(motion, launcher, Spec.LAUNCHER_PRESS_SCALE)
  Pointer.watch(reopen, launcherPress, launcherRelease)
  lifetime:connect(reopen.InputBegan, function(input)
    if input.KeyCode == Enum.KeyCode.ButtonA then launcherPress() end
  end)
  lifetime:connect(reopen.InputEnded, function(input)
    if input.KeyCode == Enum.KeyCode.ButtonA then launcherRelease() end
  end)
  Pointer.activate(lifetime, reopen, function() launcherRelease() end)

  -- window state and lifecycle
  local window = {}
  window.Title = config.Title
  window.Folder = folder
  window.Instance = panel
  window.Gui = gui
  window._lifetime = lifetime
  window._paints = {}
  window._tabs = {}
  window._footerButtons = {}
  window._footerButtonsById = {}
  window._selectedTab = nil
  window._navLimit = navLimit
  window._footerLimit = footerLimit
  window.Minis = {}
  window._destroyed = false
  window._minimized = config.Visible ~= true
  local function destroyNow(external)
    if window._destroyed then return end
    window._destroyed = true
    window._mountPending = false
    if lib._windows then
      for index, other in ipairs(lib._windows) do
        if other == window then
          table.remove(lib._windows, index)
          break
        end
      end
    end
    lifetime:destroy()
    if lib._finishDestroy then lib._finishDestroy() end
    table.clear(window._paints)
    table.clear(window._tabs)
    table.clear(window._footerButtons)
    table.clear(window._footerButtonsById)
    if not external then gui:Destroy() end
    if window._restartPending and type(config.OnRestart) == "function" then
      window._restartPending = false
      pcall(config.OnRestart)
    end
  end
  window._destroyNow = destroyNow
  function window:Destroy() window:Close() end
  lifetime:connect(gui.Destroying, function() destroyNow(true) end)

  -- component context
  local ctx = {
    desktop = metrics ~= Spec,
    lib = lib,
    window = window,
    lifetime = lifetime,
    paints = window._paints,
    motion = motion,
    font = font,
    currentFont = function() return selectedFont end,
    animations = config.Animations ~= false,
    gui = gui,
  }
  Navigation.attach(window, ctx)
  Shortcuts.attach(window, lifetime, Overlay.busy)
  local function applyLogo()
    for _, child in ipairs(logoHolder:GetChildren()) do
      child:Destroy()
    end
    if logo then Assets.createIcon(logoHolder, logo, { Size = UDim2.fromScale(1, 1) }) end
    if not launcherLetter then
      for _, child in ipairs(reopenLogo:GetChildren()) do
        child:Destroy()
      end
      Assets.createIcon(reopenLogo, logo, { Size = UDim2.fromScale(1, 1) })
    end
  end
  applyLogo()
  local pendingBarAction
  local function cancelBarAction()
    local pending = pendingBarAction
    if not pending then return end
    pendingBarAction = nil
    if pending.button.Parent then Motion.resetBarAction(pending.motion, pending.button) end
  end
  local function activateBar(button, actionMotion, callback)
    if pendingBarAction or window._closing or window._minimized or Overlay.busy() or button.Interactable == false then return end
    local pending = { button = button, motion = actionMotion }
    pendingBarAction = pending
    Motion.barAction(actionMotion, button, function()
      if pendingBarAction ~= pending then return end
      pendingBarAction = nil
      if not button.Parent then return end
      Motion.resetBarAction(actionMotion, button)
      if not window._closing and not window._minimized and not Overlay.busy() and button.Interactable ~= false and button.Visible then callback() end
    end)
  end

  -- theme updates
  local finishTransition
  local function applyTheme(animate, objects)
    cancelBarAction()
    if finishTransition then finishTransition() end
    local animated = animate and motion.Enabled and panel.Visible and not window._intro and not window._minimized and not window._closing
    local changes = Transition.prepare(objects or gui:GetDescendants(), animated, panel, motion)
    updateArtwork(animated)
    local t = Theme.current
    panel.BackgroundColor3 = t.Panel
    panel.BackgroundTransparency = t.TransparencyTable.Panel
    sheen.Enabled = config.Acrylic ~= false and t.Palette ~= "Claro" and t.Palette ~= "Escuro"
    reflection.Visible = sheen.Enabled
    reflection.BackgroundColor3 = t.Text
    reflectionCorner.CornerRadius = UDim.new(0, t.RadiusTable.Panel)
    titleBar.BackgroundTransparency = t.TransparencyTable.TitleBar
    local blur = panel:FindFirstChild("ExodusBlur")
    if config.Acrylic ~= false and t.Blur.Enabled then
      local native = Theme.blur(panel, lifetime)
      backdrop(not native and config.CameraGlass ~= false)
    else
      backdrop(false)
      if blur then blur:Destroy() end
    end
    panel:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Panel)
    titleBar:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.TitleBar)
    reopen.BackgroundTransparency = t.TransparencyTable.FloatingButton
    titleBar.BackgroundColor3 = t.TitleBar
    heart.Visible = t.Palette == "Kawaii"
    if heart.Visible and not heart:FindFirstChild("Icon") then Assets.createIcon(heart, "exodus.catalog.heart", { Size = UDim2.fromOffset(11, 11) }) end
    if window._headers then window:_headers() end
    alignHeart()
    titleLabel.TextColor3 = Spec.textColor(titleLabel, t.Text)
    if subtitleLabel then
      subtitleLabel.TextColor3 = Spec.textColor(subtitleLabel, t.TextMuted)
      subtitleLabel.TextTransparency = t.TransparencyTable.SecondaryText
    end
    nav.ScrollBarImageColor3 = t.Scrollbar
    reopen.BackgroundColor3 = t.FloatingButton
    reopen.TextColor3 = Spec.textColor(reopen, t.Text)
    for _, paint in pairs(window._paints) do
      pcall(paint)
    end
    finishTransition = Transition.play(changes, lifetime, panel)
  end
  window._applyTheme = applyTheme
  function window:SetTextColor(color, role) Spec.setTextColor(gui, color, role) end
  if config.TextColor then window:SetTextColor(config.TextColor) end
  if config.TitleColor then Spec.setTextColor(titleLabel, config.TitleColor) end
  if config.DescriptionColor and subtitleLabel then Spec.setTextColor(subtitleLabel, config.DescriptionColor) end
  local divider = Instance.new("Frame")
  divider.Name = "FooterLine"
  divider.Position = UDim2.new(0, Spec.INSET, 1, -Spec.FOOTER_H)
  divider.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.LINE_H)
  divider.BackgroundColor3 = theme.Divider
  divider.BorderSizePixel = 0
  divider.Parent = panel
  corner(divider, 1)
  local rail = Instance.new("Frame")
  rail.Name = "NavSurface"
  rail.BackgroundColor3 = theme.Surface
  rail.BackgroundTransparency = theme.TransparencyTable.Navigation
  rail.BorderSizePixel = 0
  rail.Position = UDim2.fromOffset(Spec.RAIL_INSET, contentTop + Spec.RAIL_INSET)
  rail.Size = UDim2.new(0, tabWidth - 2 * Spec.RAIL_INSET, 1, -contentTop - Spec.FOOTER_H - 2 * Spec.RAIL_INSET)
  rail.ZIndex = Spec.LAYER.Rail
  rail.ClipsDescendants = true
  rail.Parent = panel
  nav.ZIndex = Spec.LAYER.Nav
  local navCorner = corner(nav, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  local railCorner = corner(rail, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  window._paints[#window._paints + 1] = function()
    local radius = Theme.current.RadiusTable.TitleBar or Spec.RADIUS.titleBar
    navCorner.CornerRadius = UDim.new(0, radius)
    railCorner.CornerRadius = UDim.new(0, radius)
  end
  local actionsBar = Instance.new("ScrollingFrame")
  actionsBar.Name = "HeaderActions"
  actionsBar.BackgroundTransparency = 1
  actionsBar.BorderSizePixel = 0
  actionsBar.AnchorPoint = Vector2.new(1, 0)
  actionsBar.Position = UDim2.new(1, -Spec.HEADER_ACTIONS_RIGHT, 0, metrics.HEADER_ACTIONS_TOP)
  actionsBar.Size = UDim2.fromOffset(
    Layout.span(Spec.HEADER_ACTIONS_MAX, metrics.HEADER_ACTION, Spec.HEADER_ACTIONS_GAP, Spec.HEADER_ACTIONS_PAD),
    metrics.HEADER_ACTION + 2 * Spec.HEADER_ACTIONS_PAD
  )
  actionsBar.ScrollingDirection = Enum.ScrollingDirection.X
  actionsBar.ScrollBarThickness = 0
  actionsBar.ScrollingEnabled = false
  actionsBar.AutomaticCanvasSize = Enum.AutomaticSize.None
  actionsBar.CanvasSize = UDim2.new(0, 0, 0, 0)
  actionsBar.Parent = titleBar
  local actionsLayout = Instance.new("UIListLayout")
  actionsLayout.FillDirection = Enum.FillDirection.Horizontal
  actionsLayout.SortOrder = Enum.SortOrder.LayoutOrder
  actionsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
  actionsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
  actionsLayout.Padding = UDim.new(0, Spec.HEADER_ACTIONS_GAP)
  actionsLayout.Parent = actionsBar
  local actionsPadding = Instance.new("UIPadding")
  actionsPadding.PaddingTop = UDim.new(0, Spec.HEADER_ACTIONS_PAD)
  actionsPadding.PaddingBottom = UDim.new(0, Spec.HEADER_ACTIONS_PAD)
  actionsPadding.PaddingLeft = UDim.new(0, Spec.HEADER_ACTIONS_PAD)
  actionsPadding.PaddingRight = UDim.new(0, Spec.HEADER_ACTIONS_PAD)
  actionsPadding.Parent = actionsBar

  -- header actions
  local function headerAction(name, image, order, callback)
    local action = Instance.new("TextButton")
    action.Name = name
    action.Text = ""
    action.BackgroundColor3 = theme.HeaderButton
    action.BackgroundTransparency = theme.TransparencyTable.HeaderButton
    action.BorderSizePixel = 0
    action.LayoutOrder = order
    action.Size = UDim2.fromOffset(metrics.HEADER_ACTION, metrics.HEADER_ACTION)
    action.Parent = actionsBar
    stroke(action)
    corner(action, theme.RadiusTable.HeaderButton)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Position = UDim2.fromOffset((metrics.HEADER_ACTION - Spec.ICON) / 2, (metrics.HEADER_ACTION - Spec.ICON) / 2)
    holder.Parent = action
    if image then Assets.createIcon(holder, image) end
    Pointer.activate(lifetime, action, function() activateBar(action, motion, callback) end)
    window._paints[#window._paints + 1] = function()
      action.BackgroundColor3 = theme.HeaderButton
      action.BackgroundTransparency = theme.TransparencyTable.HeaderButton
      action.TextColor3 = theme.Text
    end
    return action
  end
  local function askClose()
    if Overlay.busy() then return end
    Overlay.confirm(lifetime, {
      Title = "Fechar",
      Content = "Fechar a janela? Ela será destruída.",
      ConfirmTitle = "Fechar",
      ConfirmStyle = "danger",
      OnConfirm = function() window:Close() end,
    }, lib._lifetime, selectedFont, config.Animations)
  end
  local minimize = headerAction("Minimize", "exodus.minimize", 3, function() window:Hide() end)
  local maximize = headerAction("Maximize", nil, 4, function() window:Maximize() end)
  local square = Instance.new("Frame")
  square.Name = "WindowGlyph"
  square.AnchorPoint = Vector2.new(0.5, 0.5)
  square.Position = UDim2.fromScale(0.5, 0.5)
  square.Size = UDim2.fromOffset(10, 10)
  square.BackgroundTransparency = 1
  square.Parent = maximize
  local border = Instance.new("UIStroke")
  border.Thickness = 1.5
  border.Parent = square
  corner(square, 2)
  local restoreMark = Assets.createIcon(maximize, "exodus.catalog.copy", { Size = UDim2.fromOffset(15, 15) })
  if restoreMark then restoreMark.Visible = false end
  window._paints[#window._paints + 1] = function()
    border.Color = theme.Icon
    if restoreMark then restoreMark.ImageColor3 = theme.Icon end
  end
  maximize.Visible = config.Maximizable ~= false
  headerAction("Close", "exodus.close", 5, askClose)
  if config.Search ~= false then headerAction("Search", "exodus.catalog.search", 0, function() window:OpenSearch() end) end

  -- window shortcuts
  local shortcuts = {}
  for index, key in ipairs({ "Config", "Info" }) do
    local shortcut = headerAction(key, key == "Config" and "exodus.adjust" or "exodus.information", 3 - index, function()
      for _, tab in ipairs(window._tabs) do
        if tab.NavButton.Visible and tab.Header == key then
          tab:Select()
          tab.Instance.CanvasPosition = Vector2.new(0, 0)
          break
        end
      end
    end)
    shortcut.Visible = false
    shortcuts[key] = shortcut
  end
  function window:_headers()
    for _, key in ipairs({ "Config", "Info" }) do
      local button = shortcuts[key]
      button.Visible = false
      for _, tab in ipairs(window._tabs) do
        if tab.Header == key and tab.NavButton.Visible then
          button.Visible = true
          break
        end
      end
    end
    local count = 0
    for _, button in ipairs(actionsBar:GetChildren()) do
      if button:IsA("GuiButton") and button.Visible then
        count += 1
      end
    end
    local span = Layout.span(count, metrics.HEADER_ACTION, Spec.HEADER_ACTIONS_GAP, Spec.HEADER_ACTIONS_PAD)
    actionsBar.Size = UDim2.fromOffset(span, metrics.HEADER_ACTION + 2 * Spec.HEADER_ACTIONS_PAD)
    local reserved = span + Spec.HEADER_ACTIONS_RIGHT + titleLabel.Position.X.Offset + Spec.CARD_GAP
    titleLabel.Size = UDim2.new(1, -reserved - (heart.Visible and 17 or 0), 0, Spec.TITLEBAR_TITLE_H)
    if subtitleLabel then subtitleLabel.Size = UDim2.new(1, -reserved, 0, Spec.TITLEBAR_SUB_H) end
  end
  window._paints[#window._paints + 1] = function()
    rail.BackgroundTransparency = theme.TransparencyTable.Navigation
    rail.BackgroundColor3 = theme.Surface
    divider.BackgroundColor3 = theme.Divider
  end

  -- footer buttons
  local function makeFooterButton(buttonConfig)
    buttonConfig = buttonConfig or {}
    local id = buttonConfig.Id or buttonConfig.Title or "button"
    local button = Instance.new("TextButton")
    button.Name = "FooterButton_" .. tostring(id)
    local token = id == "close" and "CloseButton" or (id == "reload" and "ReloadButton" or "HeaderButton")
    button.BackgroundColor3 = theme[token]
    button.BackgroundTransparency = theme.TransparencyTable[token]
    button.BorderSizePixel = 0
    button.Text = buttonConfig.Title or tostring(id)
    button.TextColor3 = Spec.textColor(button, theme.Text)
    button.Font = Enum.Font.GothamBold
    button.TextSize = Spec.TEXT.body
    button.Size = UDim2.fromOffset(Spec.FOOTER_BUTTON_W, Spec.FOOTER_BUTTON_H)
    button.LayoutOrder = #window._footerButtons + 1
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Parent = footer
    local buttonCtx = Scope.attach(ctx, button)
    local buttonLifetime = buttonCtx.lifetime
    corner(button, theme.RadiusTable.HeaderButton or Spec.RADIUS.headerButton)
    stroke(button)
    local padding = Instance.new("UIPadding")
    padding.Parent = button
    local footerButton = {}
    footerButton.Id = id
    footerButton.Title = buttonConfig.Title or tostring(id)
    footerButton.Callback = buttonConfig.Callback
    footerButton.Instance = button
    footerButton._destroyed = false
    footerButton._enabled = true
    footerButton._visible = true
    function footerButton:SetTitle(text)
      footerButton.Title = text or ""
      button.Text = footerButton.Title
    end
    function footerButton:SetIcon(icon)
      local holder = button:FindFirstChild("IconHolder")
      if holder then holder:Destroy() end
      padding.PaddingLeft, padding.PaddingRight = UDim.new(0, 0), UDim.new(0, 0)
      if icon then
        local newHolder = Instance.new("Frame")
        newHolder.Name = "IconHolder"
        newHolder.BackgroundTransparency = 1
        Assets.captionIcon(newHolder, padding, Spec.FOOTER_BUTTON_ICON_X, Spec.ICON_SM, Spec.CARD_GAP)
        newHolder.Parent = button
        Assets.createIcon(newHolder, icon, { Size = UDim2.fromScale(1, 1) })
      end
    end
    footerButton:SetIcon(buttonConfig.Icon)
    function footerButton:SetVisible(visible)
      footerButton._visible = visible ~= false
      window:_refreshFooter()
    end
    function footerButton:SetEnabled(enabled)
      footerButton._enabled = enabled ~= false
      button.Active = footerButton._enabled
      button.Interactable = footerButton._enabled
      button.AutoButtonColor = enabled ~= false
    end
    function footerButton:Destroy()
      if footerButton._destroyed then return end
      footerButton._destroyed = true
      window._footerButtonsById[id] = nil
      for index, item in ipairs(window._footerButtons) do
        if item == footerButton then
          table.remove(window._footerButtons, index)
          break
        end
      end
      pcall(function() button:Destroy() end)
      window:_refreshFooter()
    end
    buttonLifetime:onDestroy(function()
      if pendingBarAction and pendingBarAction.button == button then pendingBarAction = nil end
    end)
    Pointer.activate(buttonLifetime, button, function()
      if footerButton._enabled and type(footerButton.Callback) == "function" then
        activateBar(button, buttonCtx.motion, function()
          if footerButton._enabled and not footerButton._destroyed then pcall(footerButton.Callback) end
        end)
      end
    end)
    local function paintFooter()
      local t = Theme.current
      button.BackgroundTransparency = t.TransparencyTable[token]
      button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.HeaderButton)
      button.BackgroundColor3 = t[token]
      local ink = t.Text
      if id == "close" or id == "reload" then
        if t.Palette == "Claro" or t.Palette == "Escuro" then ink = Color3.new(1, 1, 1) end
        if id == "reload" and t.AccentInk then ink = t.AccentInk end
        local holder = button:FindFirstChild("IconHolder")
        local image = holder and holder:FindFirstChild("Icon")
        if image and (t.AccentInk or t.Palette == "Claro" or t.Palette == "Escuro") then image.ImageColor3 = ink end
      end
      button.TextColor3 = Spec.textColor(button, ink)
    end
    buttonCtx.paints[1] = paintFooter
    paintFooter()
    window._footerButtons[#window._footerButtons + 1] = footerButton
    window._footerButtonsById[id] = footerButton
    return footerButton
  end
  function window:_refreshFooter()
    local count = 0
    for _, item in ipairs(window._footerButtons) do
      if item._visible and not item._destroyed then
        count += 1
      end
      item.Instance.Visible = item._visible and count <= window._footerLimit
    end
    if window._overflowButton then window._overflowButton.Visible = count > window._footerLimit end
  end
  local overflowButton = Instance.new("TextButton")
  overflowButton.Name = "FooterOverflow"
  overflowButton.BackgroundColor3 = theme.HeaderButton
  overflowButton.BorderSizePixel = 0
  overflowButton.Text = ""
  Assets.createIcon(overflowButton, "exodus.overflow")
  overflowButton.Size = UDim2.new(0, Spec.OVERFLOW_BUTTON_W, 0, Spec.FOOTER_BUTTON_H)
  overflowButton.Visible = false
  overflowButton.LayoutOrder = 1000
  overflowButton.Parent = footer
  corner(overflowButton, theme.RadiusTable.HeaderButton or Spec.RADIUS.headerButton)
  window._overflowButton = overflowButton
  stroke(overflowButton)
  local overflowMenu

  -- footer overflow menu
  local function closeOverflowMenu()
    if not overflowMenu then return end
    local menu = overflowMenu
    overflowMenu = nil
    Motion.reveal(motion, menu, false, function() menu:Destroy() end)
  end
  Pointer.activate(lifetime, overflowButton, function()
    if overflowMenu then
      closeOverflowMenu()
      return
    end
    overflowMenu = Instance.new("Frame")
    overflowMenu.Name = "OverflowMenu"
    overflowMenu.BackgroundColor3 = Theme.current.DropdownHolder
    overflowMenu.BorderSizePixel = 0
    overflowMenu.AnchorPoint = Vector2.new(1, 1)
    overflowMenu.Position = UDim2.new(1, -Spec.INSET, 1, -Spec.FOOTER_H - Spec.OVERFLOW_MENU_GAP)
    overflowMenu.AutomaticSize = Enum.AutomaticSize.Y
    overflowMenu.Size = UDim2.new(0, Spec.OVERFLOW_MENU_W, 0, 0)
    overflowMenu.ZIndex = Spec.LAYER.OverflowMenu
    overflowMenu.Visible = false
    overflowMenu.Parent = panel
    local menuCtx = Scope.attach(ctx, overflowMenu)
    local visibleIndex = 0
    corner(overflowMenu, theme.RadiusTable.Control)
    stroke(overflowMenu)
    local menuLayout = Instance.new("UIListLayout")
    menuLayout.SortOrder = Enum.SortOrder.LayoutOrder
    menuLayout.Padding = UDim.new(0, Spec.CARD_GAP)
    menuLayout.Parent = overflowMenu
    local menuPadding = Instance.new("UIPadding")
    menuPadding.PaddingTop = UDim.new(0, Spec.OVERFLOW_MENU_PAD)
    menuPadding.PaddingBottom = UDim.new(0, Spec.OVERFLOW_MENU_PAD)
    menuPadding.PaddingLeft = UDim.new(0, Spec.OVERFLOW_MENU_PAD)
    menuPadding.PaddingRight = UDim.new(0, Spec.OVERFLOW_MENU_PAD)
    menuPadding.Parent = overflowMenu
    for index, footerButton in ipairs(window._footerButtons) do
      if footerButton._visible then
        visibleIndex += 1
      end
      if footerButton._visible and visibleIndex > window._footerLimit and not footerButton._destroyed then
        local item = Instance.new("TextButton")
        item.BackgroundColor3 = Theme.current.DropdownOption
        item.BorderSizePixel = 0
        item.Text = footerButton.Title
        item.TextColor3 = Spec.textColor(item, Theme.current.Text)
        item.Font = Enum.Font.Gotham
        item.TextSize = Spec.TEXT.body
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.TextTruncate = Enum.TextTruncate.AtEnd
        item.Size = UDim2.new(1, 0, 0, Spec.CONTROL_H)
        item.Parent = overflowMenu
        local itemPadding = Instance.new("UIPadding")
        itemPadding.PaddingLeft = UDim.new(0, Spec.OVERFLOW_ITEM_PAD)
        itemPadding.PaddingRight = UDim.new(0, Spec.OVERFLOW_ITEM_PAD)
        itemPadding.Parent = item
        corner(item, theme.RadiusTable.Control)
        stroke(item)
        Pointer.activate(menuCtx.lifetime, item, function()
          closeOverflowMenu()
          if footerButton._enabled and type(footerButton.Callback) == "function" then pcall(footerButton.Callback) end
        end)
      end
    end
    Motion.reveal(motion, overflowMenu, true)
  end)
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
    if finishTransition then finishTransition() end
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

  -- presentation transitions
  local function presentLauncher(open, startup)
    local duration = startup and Motion.Duration.FloatingIntro or (open and launcher.Visible and Motion.Duration.LauncherOpen or Motion.Duration.MiniReveal)
    Motion.reveal(motion, launcher, true, nil, Motion.Curve.Enter, duration, open and 0.5 or 1, open and Spec.LAUNCHER_OPEN_SCALE or 1, startup)
    reopen.Interactable = true
  end
  local function presentFloating(open, launcherPrepared, startup)
    if not launcherPrepared then presentLauncher(open, startup) end
    for _, mini in pairs(window.Minis) do
      if not mini.Instance.Visible then mini:_present(startup) end
    end
  end
  local openedOnce = false
  local function showPanel()
    if window._destroyed or window._closing or window._intro then return end
    local initial = not openedOnce
    local mounting = window._mountPending
    openedOnce = true
    window._mountPending = false
    window._minimized = false
    local duration = initial and State.clampNumber(config.IntroDuration, 0, nil, Motion.Duration.Intro) or Motion.Duration.Surface
    if not panel.Visible then fit() end
    window._intro = initial and motion.Enabled and duration > 0
    window._introMount = mounting and window._intro
    panel.Interactable = not window._intro
    local launcherPrepared = launcher.Visible
    if launcherPrepared then presentLauncher(true) end
    motion:fade(panel, true, duration, {
      frame = true,
      easing = initial and Motion.Curve.Smooth or Motion.Curve.Enter,
      done = function()
        window._intro = false
        window._introMount = false
        panel.Interactable = true
        presentFloating(true, launcherPrepared)
      end,
    })
  end

  -- show hide and close
  function window:Show()
    cancelBarAction()
    if window._minimized then
      local p, s, view = panel.AbsolutePosition, panel.AbsoluteSize, gui.AbsoluteSize
      if p.X + s.X <= 0 or p.X >= view.X or p.Y + s.Y <= 0 or p.Y >= view.Y then window:Center() end
    end
    showPanel()
  end
  function window:Hide()
    if finishTransition then finishTransition() end
    cancelBarAction()
    if window._destroyed or window._closing then return end
    local startup = window._mountPending
    window._intro = false
    window._introMount = false
    window._mountPending = false
    window._minimized = true
    Pointer.cancelInside(panel)
    panel.Interactable = false
    if panel.Visible then motion:fade(panel, false, Motion.Duration.PanelExit, { frame = true }) end
    presentFloating(false, nil, startup)
  end
  function window:Close()
    if finishTransition then finishTransition() end
    cancelBarAction()
    if window._destroyed or window._closing then return end
    window._intro = false
    window._introMount = false
    window._closing = true
    window._mountPending = false
    Pointer.cancelInside(panel)
    Pointer.cancelInside(launcher)
    panel.Interactable = false
    launcher.Interactable = false
    for _, mini in pairs(window.Minis) do
      mini:Hide()
    end
    local duration = Motion.Duration.PanelExit
    Overlay.closeDialogs(lifetime)
    if panel.Visible and launcher.Visible then Motion.reveal(motion, launcher, false, nil, nil, Motion.Duration.MiniReveal, nil, nil, true) end
    if panel.Visible then
      motion:fade(panel, false, duration, { frame = true, done = destroyNow })
    elseif launcher.Visible then
      Motion.reveal(motion, launcher, false, destroyNow, nil, duration, nil, nil, true)
    else
      destroyNow()
    end
  end
  function window:Toggle()
    if not window._minimized then
      window:Hide()
    else
      window:Show()
    end
  end
  function window:Restart()
    if window._destroyed or window._closing then return end
    local env = Env.globalEnv()
    if type(env) == "table" then pcall(function() env.ExodusUiSavedOptions = Config.snapshot(lib.Options) end) end
    window._restartPending = true
    window:Close()
  end
  window._mountPending = true

  -- mount and input bindings
  function window:Mount()
    if not window._mountPending or window._closing or window._destroyed then return end
    if config.Autoload then lib:LoadAutoloadConfig() end
    if config.Visible == true then
      window:Show()
    else
      window:Hide()
    end
  end
  local launcherStart, launcherPosition, launcherDragged
  Controls.drag(lifetime, reopen, function(event)
    if Overlay.busy() then return false end
    launcherStart = event.Position
    launcherPosition = launcher.Position
    launcherDragged = false
    motion:to(launcher, { Position = launcherPosition }, 0)
  end, function(event)
    local dx, dy = event.Position.X - launcherStart.X, event.Position.Y - launcherStart.Y
    if not launcherDragged and dx * dx + dy * dy < Spec.DRAG_START_SQ then return end
    launcherDragged = true
    local position = launcherPosition + UDim2.fromOffset(dx, dy)
    if config.AllowOffscreen ~= true then
      position = Layout.bounds(position, gui.AbsoluteSize, launcherW, launcherH, launcher.AnchorPoint, Spec.MINI_DRAG_VISIBLE) or position
    end
    motion:to(launcher, { Position = position }, 0)
  end, fitLauncher)
  Pointer.activate(lifetime, reopen, function()
    if not launcherDragged and not Overlay.busy() then window:Toggle() end
    launcherDragged = false
  end)
  local okUis, uis = pcall(function() return game:GetService("UserInputService") end)
  if okUis and uis then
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
      if delta.X * delta.X + delta.Y * delta.Y < Spec.DRAG_START_SQ and not moved then return end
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
      Controls.drag(lifetime, handle, function(event)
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
    window:BindAction("Exodus.Minimize", minimizeKey, function() window:Toggle() end)
  end

  -- mini defaults and configuration
  local miniDefaults = table.clone(lib._miniDefaults)
  for key, value in pairs(config.MiniDefaults or {}) do
    miniDefaults[key] = value
  end
  function window:SetMiniDefaults(values)
    for key, value in pairs(values) do
      miniDefaults[key] = value
    end
  end
  function window:SetMinis(values)
    local setters = {
      Scale = "SetScale",
      Size = "SetSize",
      Color = "SetColor",
      Locked = "SetLocked",
      Transparency = "SetTransparency",
      Invisible = "SetInvisible",
      Shape = "SetShape",
      Enabled = "SetEnabled",
      Visible = "SetVisible",
    }
    for _, mini in pairs(self.Minis) do
      for key, value in pairs(values) do
        local method = setters[key]
        if method then mini[method](mini, value) end
      end
    end
  end
  local pendingMiniConfigs = {}
  local defaultMiniSection
  local function attachMiniConfig(mini)
    local tab = window._tabs[1]
    if not tab then
      pendingMiniConfigs[#pendingMiniConfigs + 1] = mini
      return
    end
    if window.Minis[mini.Id] ~= mini then return end
    if not defaultMiniSection or not defaultMiniSection.Instance.Parent then defaultMiniSection = tab:AddSection("Minis") end
    mini:AttachConfig(defaultMiniSection)
  end
  local quickTab
  TabModule.shortcuts(window, function()
    if window._closing or window._destroyed then return end
    if not quickTab or not quickTab.Instance.Parent then quickTab = window:AddTab("Geral") end
    return quickTab
  end)

  -- tab creation and selection
  function window:AddTab(tabConfig)
    if type(tabConfig) == "string" then tabConfig = { Title = tabConfig } end
    if type(tabConfig) ~= "table" then tabConfig = {} end
    local navButton = Instance.new("TextButton")
    navButton.Name = "NavButton"
    navButton.BackgroundColor3 = theme.PageButton
    navButton.BackgroundTransparency = 0.92
    navButton.BorderSizePixel = 0
    navButton.Text = ""
    navButton.Size = UDim2.new(1, 0, 0, metrics.NAV_BUTTON_H)
    navButton.Parent = nav
    corner(navButton, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
    local navEdge = stroke(navButton)
    local navLabel = Instance.new("TextLabel")
    navLabel.Name = "Title"
    navLabel.BackgroundTransparency = 1
    navLabel.Text = tabConfig.Title or "Tab"
    navLabel.TextTruncate = Enum.TextTruncate.AtEnd
    navLabel.TextColor3 = Spec.textColor(navLabel, theme.Text)
    navLabel.Font = Enum.Font.GothamMedium
    navLabel.TextSize = Spec.TEXT.body
    navLabel.TextXAlignment = Enum.TextXAlignment.Left
    navLabel.Parent = navButton
    local tab = TabModule.create(ctx, pages, navButton, tabConfig)
    tab:SetIcon(tabConfig.Icon)
    tab.Header = tabConfig.Header or tab.Title
    function tab:AddSubTab(properties)
      local sub = type(properties) == "string" and { Title = properties } or table.clone(properties or {})
      sub.Title = self.Title .. " / " .. (sub.Title or "Tab")
      local nested = window:AddTab(sub)
      nested.ParentTab = self
      navButton.Destroying:Connect(function() nested:Destroy() end)
      return nested
    end
    window._tabs[#window._tabs + 1] = tab
    window:_headers()
    tab._paint = function()
      local t = Theme.current
      local active = window._selectedTab == tab
      motion:to(navButton, { BackgroundColor3 = active and t.HeaderButtonActive or t.PageButton })
      motion:to(navButton, { BackgroundTransparency = active and 0.24 or 0.96 })
      local opacity = active and 0.55 or 0.91
      navButton:SetAttribute("RestingEdge", opacity)
      motion:to(navEdge, { Transparency = opacity })
      navLabel.TextTransparency = active and 0 or 0.12
      local holder = navButton:FindFirstChild("IconHolder")
      local icon = holder and holder:FindFirstChild("Icon")
      local selectedInk = t.AccentInk or (t.Palette == "Claro" and Color3.new(1, 1, 1))
      if icon and selectedInk then
        local id = icon:GetAttribute("ExodusAsset")
        Assets.applyRecolor(icon, id)
        if active and icon.ImageColor3 ~= Color3.new(1, 1, 1) then icon.ImageColor3 = selectedInk end
      end
      navLabel.TextColor3 = Spec.textColor(navLabel, active and selectedInk or t.Text)
      local navCorner = navButton:FindFirstChildOfClass("UICorner")
      if navCorner then navCorner.CornerRadius = UDim.new(0, t.RadiusTable.TitleBar or Spec.RADIUS.titleBar) end
    end
    local navCtx = Scope.attach(ctx, navButton)
    window._paints[tab._paint] = tab._paint
    navCtx.lifetime:onDestroy(function() window._paints[tab._paint] = nil end)
    Pointer.activate(navCtx.lifetime, navButton, function() window:SelectTab(tab) end)
    if not window._selectedTab then
      window:SelectTab(tab)
    else
      tab._paint()
    end
    if #pendingMiniConfigs > 0 then
      for _, pending in ipairs(pendingMiniConfigs) do
        attachMiniConfig(pending)
      end
      table.clear(pendingMiniConfigs)
    end
    return tab
  end
  function window:SelectTab(tabOrIndex)
    local tab = tabOrIndex
    if type(tabOrIndex) == "number" then tab = window._tabs[tabOrIndex] end
    if not tab or not table.find(window._tabs, tab) or not tab.NavButton.Visible then return end
    if window._selectedTab == tab then return end
    local previous = window._selectedTab
    window._selectedTab = tab
    if panel.Visible and not window._intro then
      local forward = not previous or table.find(window._tabs, tab) >= (table.find(window._tabs, previous) or 0)
      local direction = forward and 1 or -1
      local leaving = previous and previous.Instance.Visible
      if leaving then
        previous.Instance.Interactable = false
        motion:fade(previous.Instance, false, Motion.Duration.PageOut, {
          step = function(alpha) previous.Instance.Position = UDim2.fromOffset(-direction * math.round((1 - alpha) * 4), 0) end,
        })
      end
      motion:fade(tab.Instance, true, Motion.Duration.PageIn, {
        start = 0,
        delay = leaving and Motion.Duration.PageOut - Motion.Duration.PageOverlap or 0,
        easing = Motion.Curve.Responsive,
        step = function(alpha)
          local remaining = math.clamp(1 - alpha, 0, 1)
          tab.Instance.Position = UDim2.fromOffset(direction * math.round(8 * remaining), math.round(Spec.PAGE_SLIDE * remaining))
        end,
      })
    end
    for _, other in ipairs(window._tabs) do
      other.Instance.Interactable = other == tab
      if other ~= previous or not panel.Visible or window._intro then other.Instance.Visible = other == tab end
      if other == previous or other == tab then other._paint() end
    end
  end
  function window:SetNavLimit(n)
    local number = tonumber(n)
    if number and number > 0 then window._navLimit = math.max(1, math.floor(number)) end
  end

  -- footer actions api
  function window:AddFooterButton(buttonConfig)
    if type(buttonConfig) ~= "table" then buttonConfig = {} end
    if buttonConfig.Id and window._footerButtonsById[buttonConfig.Id] then
      warn("[ExodusUi] FooterButton '" .. tostring(buttonConfig.Id) .. "' ja existe. Use SetFooterButtons para trocar.")
      return nil
    end
    local footerButton = makeFooterButton(buttonConfig)
    window:_refreshFooter()
    return footerButton
  end
  function window:SetFooterButtons(list)
    if type(list) ~= "table" then list = {} end
    minimize.Visible = false
    for _, footerButton in ipairs(window._footerButtons) do
      footerButton._destroyed = true
      pcall(function() footerButton.Instance:Destroy() end)
    end
    window._footerButtons = {}
    window._footerButtonsById = {}
    for _, buttonConfig in ipairs(list) do
      if type(buttonConfig) ~= "table" then
        warn("[ExodusUi] SetFooterButtons: botão ignorado (precisa ser uma tabela).")
      else
        if buttonConfig.Id == "minimize" and not buttonConfig.Callback then buttonConfig.Callback = function() window:Hide() end end
        makeFooterButton(buttonConfig)
      end
    end
    window:_refreshFooter()
  end
  function window:RemoveFooterButton(id)
    if id == "minimize" then minimize.Visible = false end
    local footerButton = window._footerButtonsById[id]
    if footerButton then footerButton:Destroy() end
  end

  -- window appearance api
  function window:SetTitle(text)
    text = text or ""
    window.Title = text
    titleLabel.Text = text
    if launcherLetter then reopenLetter.Text = text ~= "" and text:sub(1, 1):upper() or "E" end
  end
  function window:SetSubTitle(text)
    if text == nil or text == "" then
      if subtitleLabel then
        subtitleLabel:Destroy()
        subtitleLabel = nil
      end
      titleLabel.Position = UDim2.fromOffset(Spec.INSET + metrics.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, metrics.TITLEBAR_TITLE_Y)
      return
    end
    if not subtitleLabel then
      subtitleLabel = Instance.new("TextLabel")
      subtitleLabel.Name = "SubTitle"
      subtitleLabel.BackgroundTransparency = 1
      subtitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
      subtitleLabel.TextColor3 = Spec.textColor(subtitleLabel, Theme.current.TextMuted)
      subtitleLabel.TextTransparency = Theme.current.TransparencyTable.SecondaryText or 0.4
      subtitleLabel.Font = Enum.Font.Gotham
      subtitleLabel.TextSize = Spec.TEXT.small
      subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
      subtitleLabel.Position = UDim2.fromOffset(Spec.INSET + metrics.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, metrics.TITLEBAR_TITLE_Y_SUB + Spec.TITLEBAR_TITLE_H)
      subtitleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_SUB_H)
      subtitleLabel.Parent = titleBar
    end
    subtitleLabel.Text = text
    titleLabel.Position = UDim2.fromOffset(Spec.INSET + metrics.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, metrics.TITLEBAR_TITLE_Y_SUB)
  end
  function window:SetSize(size)
    if typeof(size) ~= "UDim2" then
      warn("[ExodusUi] SetSize precisa de um UDim2.")
      return
    end
    window:Restore()
    manualSize, manualFit = size, nil
    window:Fit()
  end
  function window:IsMinimized() return window._minimized == true end
  function window:SetLogo(image)
    logo = image
    applyLogo()
  end
  function window:SetFont(newFont)
    selectedFont = newFont
    local objects = gui:GetDescendants()
    for _, object in ipairs(objects) do
      applyFont(object)
    end
    font = Spec.resolveFont(newFont)
    ctx.font = font
    Spec.applyFont(titleLabel, font, "strong")
    if subtitleLabel then Spec.applyFont(subtitleLabel, font, "body") end
    applyTheme(nil, objects)
  end

  -- mini creation
  function window:AddMini(id, miniConfig)
    if type(id) ~= "string" or id == "" then
      warn("[ExodusUi] AddMini precisa de um Id (string).")
      return nil
    end
    if miniConfig ~= nil and type(miniConfig) ~= "table" then
      warn("[ExodusUi] AddMini('" .. id .. "'): config precisa ser uma tabela.")
      miniConfig = nil
    end
    if window._closing or window._destroyed or window.Minis[id] then return nil end
    local merged = table.clone(miniDefaults)
    for key, value in pairs(miniConfig or {}) do
      merged[key] = value
    end
    if merged.Config == nil then merged.Config = true end
    miniConfig = merged
    local mini = MiniModule.create(ctx, id, miniConfig)
    window.Minis[id] = mini
    if mini and miniConfig and miniConfig.Config ~= nil then
      if type(miniConfig.Config) == "table" then
        local container = miniConfig.Config
        if type(container.AddToggle) == "function" then
          mini:AttachConfig(container)
        elseif type(container.AddGroup) == "function" then
          mini:AttachConfig(container:AddSection(mini.Title))
        end
      elseif miniConfig.Config == true then
        attachMiniConfig(mini)
      end
    end
    return mini
  end
  function window:GetTab(title)
    for _, tab in ipairs(window._tabs) do
      if tab.Title == title or tab.Header == title then return tab end
    end
    return nil
  end
  function window:GetTabs() return table.clone(window._tabs) end

  -- information tab
  function window:AddInfoTab(infoConfig)
    if type(infoConfig) ~= "table" then infoConfig = {} end
    local tab = window:AddTab({
      Title = infoConfig.Title or "Info",
      Icon = infoConfig.Icon or "exodus.information",
      Description = infoConfig.Description or "Sobre a ExodusUi",
      Header = "Info",
    })
    if not tab then return nil end
    local about = tab:AddSection(infoConfig.SectionTitle or "Sobre")
    local uiName = about:AddDisplay({ Title = "UI", Content = infoConfig.Name or "ExodusUi" })
    local version = about:AddDisplay({ Title = "Versão", Content = infoConfig.Version or lib.Version })
    local aboutText = about:AddParagraph({
      Title = infoConfig.AboutTitle or "ExodusUi",
      Content = infoConfig.About or "Biblioteca de interfaces em Luau para desktop e celular.",
    })
    tab._info = { Name = uiName, Version = version, About = aboutText }
    function tab:SetInfoName(text)
      if tab._info and tab._info.Name then tab._info.Name:SetValue(text) end
    end
    function tab:SetInfoVersion(text)
      if tab._info and tab._info.Version then tab._info.Version:SetValue(text) end
    end
    function tab:SetInfoAbout(text)
      if tab._info and tab._info.About then tab._info.About:SetValue(text) end
    end
    if type(infoConfig.Extra) == "function" then pcall(infoConfig.Extra, tab) end
    return tab
  end

  -- configuration tab
  function window:AddConfigTab(cfg)
    if type(cfg) ~= "table" then cfg = {} end
    local fileName = type(cfg.FileName) == "string" and cfg.FileName ~= "" and cfg.FileName or "default"
    local prefix = cfg.IdPrefix or "Config"
    local tab = window:AddTab({
      Title = cfg.Title or "Config",
      Icon = cfg.Icon or "exodus.settings",
      Description = cfg.Description or "Configurações e aparência",
      Header = "Config",
    })
    if not tab then return nil end
    local section = tab:AddSection(cfg.SectionTitle or "Config")
    if cfg.SaveButton ~= false then
      section:AddButton({
        Title = cfg.SaveTitle or "Salvar config",
        Description = cfg.SaveDescription or ("Salva os Values de Options em " .. fileName .. ".json."),
        Callback = function()
          local ok = lib:SaveConfig(fileName)
          if type(cfg.OnSave) == "function" then pcall(cfg.OnSave, ok) end
          lib:Notify({ Title = "Config", Content = ok and "Config salva" or "Gravação indisponível", Channel = "toast" })
        end,
      })
    end
    if cfg.LoadButton ~= false then
      section:AddButton({
        Title = cfg.LoadTitle or "Carregar config",
        Description = cfg.LoadDescription or ("Carrega " .. fileName .. ".json e aplica nos componentes."),
        Callback = function()
          local count = lib:LoadConfig(fileName)
          if type(cfg.OnLoad) == "function" then pcall(cfg.OnLoad, count) end
          lib:Notify({ Title = "Config", Content = "Opções carregadas: " .. tostring(count), Channel = "toast" })
        end,
      })
    end
    if cfg.Profiles ~= false then
      local profiles = tab:AddGroup({ Title = "Perfis", Collapsible = true, Collapsed = true })
      Profiles.build(lib, profiles, prefix)
      profiles:AddButton({
        Title = "Excluir perfil",
        Callback = function()
          local selected = lib:GetOption(prefix .. ".Profiles")
          if not selected or not selected.Value then return end
          local name = selected.Value
          window:Dialog({
            Title = "Excluir " .. name .. "?",
            Buttons = {
              { Title = "Cancelar" },
              {
                Title = "Excluir",
                Style = "danger",
                Callback = function()
                  if lib:DeleteConfig(name) then selected:SetValues(lib:ListConfigs()) end
                end,
              },
            },
          })
        end,
      })
    end
    if cfg.Minis then
      local group = tab:AddGroup({ Title = "Minis", Collapsible = true, Collapsed = true })
      group:AddLabel("Posição e visibilidade")
      for _, option in ipairs({
        { "Locked", "Travar posições", false },
        { "Invisible", "Invisíveis", false },
      }) do
        group:AddToggle(prefix .. ".Minis." .. option[1], {
          Title = option[2],
          Default = option[3],
          Callback = function(value)
            local values = { [option[1]] = value }
            window:SetMiniDefaults(values)
            window:SetMinis(values)
          end,
        })
      end
      group:AddLabel("Tamanho")
      group:AddSlider(prefix .. ".Minis.Scale", {
        Title = "Escala",
        Min = 50,
        Max = 200,
        Default = 100,
        Suffix = "%",
        Callback = function(value)
          window:SetMiniDefaults({ Scale = value / 100 })
          window:SetMinis({ Scale = value / 100 })
        end,
      })
    end
    if cfg.Appearance ~= false then
      local appearance = tab:AddSection(cfg.AppearanceTitle or "Aparência")
      appearance:AddToggle(prefix .. ".KeepOnScreen", {
        Title = "Manter interfaces na tela",
        Default = config.AllowOffscreen == false,
        Callback = function(value) window:SetAllowOffscreen(not value) end,
      })
      appearance:AddDropdown(
        prefix .. ".Theme",
        { Title = "Tema", Values = lib:GetThemes(), Default = theme.Palette, Callback = function(name) lib:SetTheme(name) end }
      )
      local accentPicker = appearance:AddColorpicker(prefix .. ".Accent", {
        Title = "Cor principal",
        IgnoreConfig = true,
        Default = theme.Accent,
        Callback = function(color) lib:SetAccent(color) end,
      })
      if accentPicker then
        function accentPicker:Reset()
          self:SetTransparency(0)
          lib:SetAccent(nil)
        end
        local pickerCtx = Scope.attach(ctx, accentPicker.Instance)
        pickerCtx.paints[1] = function()
          accentPicker.Value = theme.Accent
          accentPicker._apply(theme.Accent)
        end
        appearance:AddButton({ Title = "Restaurar cor principal", Callback = function() lib:SetAccent(nil) end })
      end
      appearance:AddColorpicker(prefix .. ".TextColor", {
        Title = "Cor dos textos",
        IgnoreConfig = true,
        Default = Color3.fromRGB(233, 240, 255),
        Callback = function(color) window:SetTextColor(color) end,
      })
    end
    if type(cfg.Extra) == "function" then pcall(cfg.Extra, tab) end
    return tab
  end

  -- dialog api
  function window:Dialog(dialogConfig)
    if type(dialogConfig) ~= "table" then dialogConfig = {} end
    dialogConfig = table.clone(dialogConfig)
    dialogConfig.TextColor = dialogConfig.TextColor or gui:GetAttribute("ExodusTextColor")
    local dialog = Overlay.dialog(lifetime, dialogConfig, lib._lifetime, selectedFont, config.Animations)
    if not dialog then return nil end
    if dialog.Body then
      local dialogCtx = table.clone(ctx)
      dialogCtx.lifetime = dialog._lifetime
      dialogCtx.dialog = dialog
      function dialog:AddSection(title) return TabModule.createSection(dialogCtx, self.Body, title) end
      function dialog:AddGroup(properties)
        if type(properties) ~= "table" then properties = {} end
        return TabModule.createGroup(dialogCtx, self.Body, properties)
      end
      if type(dialogConfig.Build) == "function" then
        local ok, err = pcall(dialogConfig.Build, dialog)
        if not ok then
          dialog:Close(true)
          error(err, 0)
        end
      end
      dialog.Body.CanvasPosition = Vector2.new(0, 0)
    end
    return dialog
  end
  if lib._windows then lib._windows[#lib._windows + 1] = window end
  window:SetFont(selectedFont)
  applyTheme()
  if config.Fullscreen or config.ViewportMode then
    window:SetFullscreen(true)
  elseif config.Maximized then
    window:Maximize()
  end
  window:_headers()
  local building, due = 0, false
  local batchStart, batchCount = os.clock(), 0

  -- automatic mounting
  local function autoMount()
    if building > 0 then
      due = true
      return
    end
    window:Mount()
  end
  function window:_construct(create, ...)
    if not window._mountPending then return create(...) end
    building += 1
    if building == 1 and task.wait and coroutine.isyieldable() then
      if batchCount >= 6 or os.clock() - batchStart >= 0.003 then
        task.wait()
        batchStart, batchCount = os.clock(), 0
        if window._closing or window._destroyed then
          building -= 1
          error("ExodusUi: window closed during construction", 0)
        end
      end
      batchCount += 1
    end
    local result = table.pack(pcall(create, ...))
    building -= 1
    if building == 0 and due then
      due = false
      lifetime:delay(Spec.ENTER_DELAY, autoMount)
    end
    if not result[1] then error(result[2], 0) end
    return table.unpack(result, 2, result.n)
  end
  for name, create in pairs(table.clone(window)) do
    if type(create) == "function" and name:sub(1, 3) == "Add" then window[name] = function(...) return window:_construct(create, ...) end end
  end
  if type(config.Build) == "function" then
    local ok, err = pcall(config.Build, window)
    if not ok then
      destroyNow()
      error(err, 0)
    end
  end
  if not config.DeferMount then
    if config.Animations == false and not config.EnterDelay then
      window:Mount()
    else
      lifetime:delay(State.clampNumber(config.EnterDelay, 0, nil, Spec.ENTER_DELAY), autoMount)
    end
  end
  return window
end

return WindowModule
