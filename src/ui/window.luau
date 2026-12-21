--!optimize 2
-- Janela, navegação, configuração e ciclo de vida.

local Shortcuts = require(script.Parent.Parent.core.shortcuts)
local Navigation = require(script.Parent.navigation)
local Profiles = require(script.Parent.Parent.core.profiles)
local Layout = require(script.Parent.Parent.foundation.layout)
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

local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end

local function stroke(parent)
  return Motion.outline(parent)
end

function WindowModule.create(lib, config)
  if type(config) == "string" then config = {Title=config} end
  if config ~= nil and type(config) ~= "table" then
    warn("[ExodusUi] CreateWindow aceita título ou tabela.")
    return nil
  end
  config = table.clone(config or {})
  if type(config.Title) ~= "string" or config.Title == "" then config.Title = "Exodus" end
  if config.OnRestart ~= nil and type(config.OnRestart) ~= "function" then
    warn("[ExodusUi] CreateWindow: OnRestart precisa ser uma função.")
    config.OnRestart = nil
  end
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
  local selectedFont = config.Font or lib._defaultFont
  local function applyFont(object) Spec.applyTextRole(object, selectedFont) end
  local size = config.Size or UDim2.fromOffset(Spec.PANEL_W, Spec.PANEL_H)
  if typeof(size) ~= "UDim2" then
    size = UDim2.fromOffset(Spec.PANEL_W, Spec.PANEL_H)
  end
  local tabWidth = State.clampNumber(config.TabWidth, Spec.TAB_WIDTH_MIN, Spec.TAB_WIDTH_MAX, Spec.TAB_WIDTH)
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

  local gui = Instance.new("ScreenGui")
  gui.Name = "ExodusUi"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 10
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  local mounted = pcall(function() gui.Parent = parentGui end)
  if not mounted then
    local player = game:GetService("Players").LocalPlayer
    if not player then gui:Destroy() lifetime:destroy() return nil end
    gui.Parent = player:WaitForChild("PlayerGui")
  end
  -- Uma só conexão de DescendantAdded para o gui inteiro: fonte, cor
  -- de texto e feedback de botão para cada descendente novo. Antes eram
  -- três conexões separadas, e cada instância criada disparava as três.
  lifetime:connect(gui.DescendantAdded, function(object)
    applyFont(object)
    Spec.refreshTextColor(object)
    Motion.feedback(object, motion, theme)
  end)

  local panel = Instance.new("Frame")
  panel.Name = "Panel"
  panel.BackgroundColor3 = theme.Panel
  panel.BackgroundTransparency = theme.TransparencyTable.Panel or 0.03
  panel.BorderSizePixel = 0
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.fromScale(0.5, 0.5)
  panel.Size = size
  -- O painel nasce escondido: quem abre e a montagem (Show/Hide), com a
  -- animacao de entrada. Nascer visivel pulava a entrada, porque o Show
  -- so aplicava o estado inicial se o painel estivesse escondido.
  panel.Visible = false
  panel.Interactable = false
  -- Camada do painel (6.11): acima das minis independentes.
  panel.Active = true
  panel.ClipsDescendants = true
  panel.ZIndex = Spec.LAYER.Panel
  panel.Parent = gui
  corner(panel, theme.RadiusTable.Panel or Spec.RADIUS.panel)
  Motion.outline(panel, true)
  if config.Acrylic ~= false then
    Theme.blur(panel, lifetime)
  end

  -- Title bar
  local titleBar = Instance.new("Frame")
  titleBar.Active = true
  titleBar.Name = "TitleBar"
  titleBar.BackgroundColor3 = theme.TitleBar
  titleBar.BorderSizePixel = 0
  local topBarInset = Spec.TITLEBAR_INSET
  local contentTop = topBarInset + Spec.TITLE_H + Spec.TITLEBAR_CONTENT_GAP
  titleBar.Position = UDim2.fromOffset(topBarInset, topBarInset)
  titleBar.Size = UDim2.new(1, -2 * topBarInset, 0, Spec.TITLE_H)
  titleBar.Parent = panel
  corner(titleBar, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  stroke(titleBar)
  local logoHolder = Instance.new("Frame")
  logoHolder.Name = "LogoHolder"
  logoHolder.BackgroundTransparency = 1
  logoHolder.AnchorPoint = Vector2.new(0, 0.5)
  logoHolder.Position = UDim2.new(0, Spec.INSET, 0.5, 0)
  logoHolder.Size = UDim2.fromOffset(Spec.LOGO_SIZE, Spec.LOGO_SIZE)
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
  titleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, config.SubTitle and Spec.TITLEBAR_TITLE_Y_SUB or Spec.TITLEBAR_TITLE_Y)
  titleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_TITLE_H)
  titleLabel.Parent = titleBar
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
    subtitleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, Spec.TITLEBAR_TITLE_Y_SUB + Spec.TITLEBAR_TITLE_H)
    subtitleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_SUB_H)
    subtitleLabel.Parent = titleBar
  end

  -- Nav (esquerda)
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

  -- Pages (direita)
  local pages = Instance.new("Frame")
  pages.Name = "Pages"
  pages.ClipsDescendants = true
  pages.BackgroundTransparency = 1
  pages.Position = UDim2.fromOffset(tabWidth, contentTop)
  pages.Size = UDim2.new(1, -tabWidth, 1, -contentTop - Spec.FOOTER_H)
  pages.Parent = panel

  -- Footer (baixo)
  -- Rodape com rolagem horizontal: cabem muitos botoes sem quebrar o
  -- layout. O canvas nunca e menor que o rodape, entao com poucos botoes
  -- eles continuam alinhados a direita como antes.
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
  local function updateFooterScroll()
    local content = footerLayout.AbsoluteContentSize
    if not content or not content.X then return end
    local width = math.max(footer.AbsoluteSize.X, content.X)
    footer.CanvasSize = UDim2.new(0, width, 0, 0)
    footer.CanvasPosition = Vector2.new(math.max(0, content.X - footer.AbsoluteSize.X), 0)
  end
  lifetime:connect(footerLayout:GetPropertyChangedSignal("AbsoluteContentSize"), updateFooterScroll)
  lifetime:connect(footer:GetPropertyChangedSignal("AbsoluteSize"), updateFooterScroll)

  -- O lançador fica abaixo do painel e recupera a opacidade ao minimizar.
  -- Forma editavel (6.1): LauncherShape = "square" (padrao, 48x48,
  -- cantos 12px), "circle" (48x48) ou "pill" (72x48, sob demanda).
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
  -- Conteudo: logo do hub (padrao, aplicado por applyLogo) ou, com
  -- LauncherContent = "letter", a primeira letra do titulo em
  -- maiusculo.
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
  -- Pressao do launcher: so a escala (PressScale). A transparencia e
  -- do estado aberto/fechado, nao da pressao — senao a pressao brigava
  -- com o estado e o launcher ficava preso meio transparente.
  local launcherPress, launcherRelease = Motion.pressScale(motion, launcher, Spec.LAUNCHER_PRESS_SCALE)
  lifetime:connect(reopen.InputBegan, function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
      or input.KeyCode == Enum.KeyCode.ButtonA then
      launcherPress()
    end
  end)
  lifetime:connect(reopen.InputEnded, function() launcherRelease() end)
  lifetime:connect(reopen.Activated, function() launcherRelease() end)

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

  -- Desmontagem imediata (sem animacao). O Destroy() publico passa pela
  -- saida animada quando a janela esta visivel.
  local function destroyNow(external)
    if window._destroyed then
      return
    end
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
    -- Reiniciar (6.13/6.14): depois da saida animada e da limpeza,
    -- chama OnRestart (o script recarrega a UI de novo — no test-all,
    -- o loadstring do ultimo commit). Sem OnRestart, Reiniciar so
    -- fecha a janela: a library nao sabe como recarregar o script.
    if window._restartPending and type(config.OnRestart) == "function" then
      window._restartPending = false
      pcall(config.OnRestart)
    end
  end
  window._destroyNow = destroyNow
  function window:Destroy()
    window:Close()
  end
  lifetime:connect(gui.Destroying, function() destroyNow(true) end)

  local ctx = {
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
  Shortcuts.attach(window,lifetime,Overlay.busy)
  local function applyLogo()
    for _, child in ipairs(logoHolder:GetChildren()) do
      child:Destroy()
    end
    if logo then
      Assets.createIcon(logoHolder, logo, { Size = UDim2.fromScale(1,1) })
    end
    -- O launcher mostra o mesmo logo do hub (quando nao e letra).
    if not launcherLetter then
      for _, child in ipairs(reopenLogo:GetChildren()) do
        child:Destroy()
      end
      Assets.createIcon(reopenLogo, logo, { Size = UDim2.fromScale(1,1) })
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
    local pending = {button = button, motion = actionMotion}
    pendingBarAction = pending
    Motion.barAction(actionMotion, button, function()
      if pendingBarAction ~= pending then return end
      pendingBarAction = nil
      if not button.Parent then return end
      Motion.resetBarAction(actionMotion, button)
      if not window._closing and not window._minimized and not Overlay.busy()
        and button.Interactable ~= false and button.Visible then callback() end
    end)
  end

  local function applyTheme(previous)
    cancelBarAction()
    local changes = {}
    if previous and config.Animations ~= false then
      for _, obj in ipairs(gui:GetDescendants()) do
        local function capture(key)
          local color = obj[key]
          if typeof(color) == "Color3" then table.insert(changes,{obj,key,color}) end
        end
        if obj:IsA("GuiObject") then capture("BackgroundColor3") end
        if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then capture("TextColor3") end
        if obj:IsA("ImageLabel") or obj:IsA("ImageButton") then capture("ImageColor3") end
      end
    end
    local t = Theme.current
    panel.BackgroundColor3 = t.Panel
    panel.BackgroundTransparency = t.TransparencyTable.Panel
    local blur = panel:FindFirstChild("ExodusBlur")
    if config.Acrylic ~= false and t.Blur.Enabled then
      Theme.blur(panel, lifetime)
    elseif blur then blur:Destroy() end
    panel:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Panel)
    titleBar:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.TitleBar)
    reopen.BackgroundTransparency = t.TransparencyTable.FloatingButton
    for _, object in ipairs(gui:GetDescendants()) do
      local asset = object:GetAttribute("ExodusAsset")
      if asset then Assets.applyRecolor(object, asset) end
    end

    titleBar.BackgroundColor3 = t.TitleBar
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
    for _, item in ipairs(changes) do
      local obj, key, old = item[1], item[2], item[3]
      local goal = obj[key]
      if obj.Parent and goal ~= old then
        obj[key] = old
        motion:to(obj, { [key] = goal }, Motion.Duration.Control)
      end
    end
  end
  window._applyTheme = applyTheme
  function window:SetTextColor(color, role)
    Spec.setTextColor(gui, color, role)
  end
  if config.TextColor then window:SetTextColor(config.TextColor) end
  if config.TitleColor then Spec.setTextColor(titleLabel, config.TitleColor) end
  if config.DescriptionColor and subtitleLabel then Spec.setTextColor(subtitleLabel, config.DescriptionColor) end

  -- Linha acima do rodape, de ponta a ponta: nav e pagina terminam nela.
  local divider = Instance.new("Frame")
  divider.Name = "FooterLine"
  divider.Position = UDim2.new(0, Spec.INSET, 1, -Spec.FOOTER_H)
  divider.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.LINE_H)
  divider.BackgroundColor3 = theme.Divider
  divider.BorderSizePixel = 0
  divider.Parent = panel
  corner(divider,1)
  local rail = Instance.new("Frame")
  rail.Name = "NavSurface"
  rail.BackgroundColor3 = theme.Surface
  rail.BackgroundTransparency = .68
  rail.BorderSizePixel = 0
  rail.Position = UDim2.fromOffset(Spec.RAIL_INSET, contentTop + Spec.RAIL_INSET)
  rail.Size = UDim2.new(0, tabWidth - 2 * Spec.RAIL_INSET, 1, -contentTop - Spec.FOOTER_H - 2 * Spec.RAIL_INSET)
  rail.ZIndex = Spec.LAYER.Rail
  rail.ClipsDescendants = true
  rail.Parent = panel
  nav.ZIndex = Spec.LAYER.Nav
  local navCorner = corner(nav, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  local railCorner = corner(rail, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
  window._paints[#window._paints+1] = function()
    local radius = Theme.current.RadiusTable.TitleBar or Spec.RADIUS.titleBar
    navCorner.CornerRadius = UDim.new(0, radius)
    railCorner.CornerRadius = UDim.new(0, radius)
  end
  -- A superficie da sidebar (o local onde os botoes de pagina ficam)
  -- NAO tem contorno; os botoes de pagina tem (cada NavButton tem o
  -- proprio UIStroke, criado em AddTab).
  -- Acoes do header numa faixa: os botoes ficam alinhados a direita, no
  -- extremo direito da topbar. A faixa e 4px mais alta que os botoes e
  -- tem padding de 2px, para o contorno (que sai 0.5px para fora do
  -- botao) nao ser cortado pela borda do ScrollingFrame. Sem
  -- AutomaticCanvasSize: com CanvasSize 0 o canvas tem o tamanho da
  -- faixa, e o layout alinha os botoes a direita DELA (com canvas
  -- automatico o canvas era so o conteudo, e os botoes ficavam 42px
  -- antes do extremo direito).
  local actionsBar = Instance.new("ScrollingFrame")
  actionsBar.Name = "HeaderActions"
  actionsBar.BackgroundTransparency = 1
  actionsBar.BorderSizePixel = 0
  actionsBar.AnchorPoint = Vector2.new(1, 0)
  actionsBar.Position = UDim2.new(1, -Spec.HEADER_ACTIONS_RIGHT, 0, Spec.HEADER_ACTIONS_TOP)
  -- Reserva espaço para as ações visíveis.
  actionsBar.Size = UDim2.fromOffset(Layout.span(Spec.HEADER_ACTIONS_MAX,Spec.HEADER_ACTION,Spec.HEADER_ACTIONS_GAP,Spec.HEADER_ACTIONS_PAD), Spec.HEADER_ACTION + 2 * Spec.HEADER_ACTIONS_PAD)
  actionsBar.ScrollingDirection = Enum.ScrollingDirection.X
  actionsBar.ScrollBarThickness = 0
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
  local function headerAction(name,image,order,callback)
    local action = Instance.new("TextButton")
    action.Name = name
    action.Text = ""
    action.BackgroundColor3 = theme.HeaderButton
    action.BackgroundTransparency = .12
    action.BorderSizePixel = 0
    action.LayoutOrder = order
    action.Size = UDim2.fromOffset(Spec.HEADER_ACTION, Spec.HEADER_ACTION)
    action.Parent = actionsBar
    stroke(action)
    corner(action, theme.RadiusTable.HeaderButton)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Position = UDim2.fromOffset((Spec.HEADER_ACTION - Spec.ICON) / 2, (Spec.HEADER_ACTION - Spec.ICON) / 2)
    holder.Parent = action
    Assets.createIcon(holder,image)
    lifetime:connect(action.Activated, function() activateBar(action, motion, callback) end)
    window._paints[#window._paints+1] = function()
      action.BackgroundColor3 = theme.HeaderButton
    end
    return action
  end
  -- Fechar (X) na topbar, com Confirm Box. Cancelar preserva a janela
  -- e o estado; confirmar fecha (destroi a janela).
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
  -- Ordem na topbar (esquerda -> direita): Info, Config, Minimizar,
  -- Fechar (X no extremo direito).
  local minimize = headerAction("Minimize","exodus.minimize",3,function() window:Hide() end)
  headerAction("Close","exodus.close",4,askClose)
  if config.Search ~= false then headerAction("Search","exodus.catalog.search",0,function() window:OpenSearch() end) end
  local shortcuts = {}
  for index,key in ipairs({"Config","Info"}) do
    local shortcut = headerAction(key,key == "Config" and "exodus.adjust" or "exodus.information",3-index,function()
      for _,tab in ipairs(window._tabs) do
        if tab.NavButton.Visible and tab.Header == key then
          tab:Select()
          tab.Instance.CanvasPosition = Vector2.new(0,0)
          break
        end
      end
    end)
    shortcut.Visible = false
    shortcuts[key] = shortcut
  end
  function window:_headers()
    -- So liga/desliga os atalhos; a posicao e do UIListLayout da
    -- actionsBar (alinhamento a direita). Antes este codigo setava
    -- Position a mao, o que brigava com o layout e empurrava os botoes
    -- para fora do extremo direito.
    for _,key in ipairs({"Config","Info"}) do
      local button = shortcuts[key]
      button.Visible = false
      for _,tab in ipairs(window._tabs) do
        if tab.Header == key and tab.NavButton.Visible then
          button.Visible = true
          break
        end
      end
    end
    local count = 0
    for _, button in ipairs(actionsBar:GetChildren()) do
      if button:IsA("GuiButton") and button.Visible then count += 1 end
    end
    local span = Layout.span(count,Spec.HEADER_ACTION,Spec.HEADER_ACTIONS_GAP,Spec.HEADER_ACTIONS_PAD)
    actionsBar.Size = UDim2.fromOffset(span, Spec.HEADER_ACTION + 2 * Spec.HEADER_ACTIONS_PAD)
    local reserved = span + Spec.HEADER_ACTIONS_RIGHT + titleLabel.Position.X.Offset + Spec.CARD_GAP
    titleLabel.Size = UDim2.new(1,-reserved,0,Spec.TITLEBAR_TITLE_H)
    if subtitleLabel then subtitleLabel.Size = UDim2.new(1,-reserved,0,Spec.TITLEBAR_SUB_H) end
  end
  window._paints[#window._paints+1] = function()
    rail.BackgroundColor3 = theme.Surface
    divider.BackgroundColor3 = theme.Divider
  end

  -- FooterButtons -------------------------------------------------------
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
      if holder then
        holder:Destroy()
      end
      padding.PaddingLeft = UDim.new(0, icon and Spec.FOOTER_BUTTON_ICON_PAD or 0)
      if icon then
        local newHolder = Instance.new("Frame")
        newHolder.Name = "IconHolder"
        newHolder.BackgroundTransparency = 1
        newHolder.AnchorPoint = Vector2.new(0, 0.5)
        newHolder.Position = UDim2.new(0, Spec.FOOTER_BUTTON_ICON_X, 0.5, 0)
        newHolder.Size = UDim2.fromOffset(Spec.ICON_SM, Spec.ICON_SM)
        newHolder.Parent = button
        Assets.createIcon(newHolder, icon)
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
      if footerButton._destroyed then
        return
      end
      footerButton._destroyed = true
      window._footerButtonsById[id] = nil
      for index, item in ipairs(window._footerButtons) do
        if item == footerButton then
          table.remove(window._footerButtons, index)
          break
        end
      end
      pcall(function()
        button:Destroy()
      end)
      window:_refreshFooter()
    end
    buttonLifetime:onDestroy(function()
      if pendingBarAction and pendingBarAction.button == button then pendingBarAction = nil end
    end)
    buttonLifetime:connect(button.Activated, function()
      if footerButton._enabled and type(footerButton.Callback) == "function" then
        activateBar(button, buttonCtx.motion, function()
          if footerButton._enabled and not footerButton._destroyed then pcall(footerButton.Callback) end
        end)
      end
    end)
    buttonCtx.paints[1] = function()
      local t = Theme.current
      button.BackgroundTransparency = t.TransparencyTable[token]
      button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.HeaderButton)
      button.BackgroundColor3 = t[token]
      button.TextColor3 = Spec.textColor(button, t.Text)
    end
    window._footerButtons[#window._footerButtons + 1] = footerButton
    window._footerButtonsById[id] = footerButton
    return footerButton
  end

  -- Reiniciar nao e nativo: o desenvolvedor cria o proprio botao de
  -- reiniciar via AddFooterButton (com o asset que quiser), mostra o
  -- Dialog dele e chama window:Restart(). Um botao nativo brigaria
  -- com o hub e executaria a UI 2 vezes em vez de 1.

  function window:_refreshFooter()
    local count = 0
    for _, item in ipairs(window._footerButtons) do
      if item._visible and not item._destroyed then count += 1 end
      item.Instance.Visible = item._visible and count <= window._footerLimit
    end
    if window._overflowButton then
      window._overflowButton.Visible = count > window._footerLimit
    end
  end

  -- Botao "..." de overflow do footer.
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
  -- Fechar o menu do "..." com a animacao de saida (fade + escala) e
  -- so depois destruir: antes ele sumia seco (Destroy na hora).
  local function closeOverflowMenu()
    if not overflowMenu then return end
    local menu = overflowMenu
    overflowMenu = nil
    Motion.reveal(motion, menu, false, function() menu:Destroy() end)
  end
  lifetime:connect(overflowButton.Activated, function()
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
    -- Nasce escondido: quem mostra e o reveal no fim (fade + escala).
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
      if footerButton._visible then visibleIndex += 1 end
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
        menuCtx.lifetime:connect(item.Activated, function()
          closeOverflowMenu()
          if footerButton._enabled and type(footerButton.Callback) == "function" then
            pcall(footerButton.Callback)
          end
        end)
      end
    end
    -- O menu aparece com fade + escala (reveal, entrada Sine): antes
    -- ele nascia visivel, sem animacao de entrada.
    Motion.reveal(motion, overflowMenu, true)
  end)

  local scale = Instance.new("UIScale")
  scale.Parent = panel
  local targetScale = 1
  -- Tamanho atual do painel: o de config, ou o do redimensionamento
  -- manual (seção 8). O fit usa ele, nao o `size` original, senao a
  -- janela redimensionada voltava a escala do tamanho antigo.
  local manualSize = nil
  local function fit()
    if window._closing then return end
    local viewport = gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local base = manualSize or size
    local width = base.X.Scale * viewport.X + base.X.Offset
    local height = base.Y.Scale * viewport.Y + base.Y.Offset
    local widthForNav = math.max(Spec.TAB_WIDTH_MIN, math.min(tabWidth, math.floor(width * 0.34)))
    nav.Size = UDim2.new(0,widthForNav,1,-contentTop-Spec.FOOTER_H)
    rail.Size = UDim2.new(0,widthForNav-2*Spec.RAIL_INSET,1,-contentTop-Spec.FOOTER_H-2*Spec.RAIL_INSET)
    pages.Position = UDim2.fromOffset(widthForNav,contentTop)
    pages.Size = UDim2.new(1,-widthForNav,1,-contentTop-Spec.FOOTER_H)
    if config.AutoScale == false then return end
    targetScale = math.min(1, math.max(0.1, (viewport.X - Spec.WINDOW_EDGE_MARGIN) / math.max(width, 1)),
      math.max(0.1, (viewport.Y - Spec.WINDOW_EDGE_MARGIN) / math.max(height, 1)))
    if not window._minimized and panel.Visible and not window._intro and not window._closing then motion:to(scale, { Scale = targetScale }) end
  end
  fit()
  -- Mantem a janela utilizavel na area disponivel (seção 8): pelo
  -- menos DRAG_MIN_VISIBLE_X px de largura e a topbar (60px) na tela.
  -- O painel e centrado (AnchorPoint 0.5, 0.5): trava o centro.
  local function clampPanelPosition(settle)
    if config.AllowOffscreen == true or window._closing then return end
    local viewport = gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local w, h = panel.AbsoluteSize.X, panel.AbsoluteSize.Y
    if settle and config.AllowOffscreen ~= "partial" then
      w = (panel.Size.X.Scale*viewport.X + panel.Size.X.Offset)*targetScale
      h = (panel.Size.Y.Scale*viewport.Y + panel.Size.Y.Offset)*targetScale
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
        local halfW, halfH = math.min(w, viewport.X)/2, math.min(h, viewport.Y)/2
        centerX = math.clamp(centerX, halfW, viewport.X - halfW)
        centerY = math.clamp(centerY, halfH, viewport.Y - halfH)
      end
    else
      local minCenterX = w / 2 - (w - Spec.DRAG_MIN_VISIBLE_X)
      centerX = math.clamp(centerX, minCenterX, viewport.X - minCenterX)
      centerY = math.clamp(centerY, h / 2, viewport.Y - Spec.DRAG_MIN_VISIBLE_Y + h / 2)
    end
    local goal = UDim2.new(0.5, centerX - viewport.X * 0.5, 0.5, centerY - viewport.Y * 0.5)
    if settle then Motion.returnToBounds(motion, panel, goal) else motion:to(panel, {Position = goal}, 0) end
  end
  function window:Fit()
    fit()
    clampPanelPosition(true)
    for _, mini in pairs(window.Minis) do mini:Fit() end
  end
  function window:SetAllowOffscreen(value)
    config.AllowOffscreen = value
    window:Fit()
  end
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function() fit() clampPanelPosition(true) end)
  local function presentLauncher(open, startup)
    local duration = startup and Motion.Duration.FloatingIntro
      or (open and launcher.Visible and Motion.Duration.LauncherOpen or Motion.Duration.MiniReveal)
    Motion.reveal(motion, launcher, true, nil, Motion.Curve.Enter, duration,
      open and 0.5 or 1, open and Spec.LAUNCHER_OPEN_SCALE or 1, startup)
    reopen.Interactable = true
  end
  local function presentFloating(open, launcherPrepared, startup)
    if not launcherPrepared then presentLauncher(open, startup) end
    for _, mini in pairs(window.Minis) do
      if not mini.Instance.Visible then mini:_present(startup) end
    end
  end

  local function panelScale(alpha)
    scale.Scale = targetScale * (Spec.ENTER_SCALE + (1 - Spec.ENTER_SCALE) * alpha)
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
    if not panel.Visible then
      fit()
      panelScale(0)
    end
    window._intro = initial and motion.Enabled and duration > 0
    window._introMount = mounting and window._intro
    panel.Interactable = not window._intro
    local launcherPrepared = launcher.Visible
    if launcherPrepared then presentLauncher(true) end
    motion:fade(panel, true, duration, {
      frame = true, step = panelScale,
      easing = initial and Motion.Curve.Smooth or Motion.Curve.Enter,
      done = function()
        window._intro = false
        window._introMount = false
        panel.Interactable = true
        presentFloating(true, launcherPrepared)
      end,
    })
  end

  function window:Show()
    cancelBarAction()
    showPanel()
  end
  function window:Hide()
    cancelBarAction()
    if window._destroyed or window._closing then return end
    local startup = window._mountPending
    window._intro = false
    window._introMount = false
    window._mountPending = false
    window._minimized = true
    panel.Interactable = false
    if panel.Visible then
      motion:fade(panel, false, Motion.Duration.PanelExit, {frame=true, step=panelScale})
    end
    presentFloating(false, nil, startup)
  end
  function window:Close()
    cancelBarAction()
    if window._destroyed or window._closing then return end
    window._intro = false
    window._introMount = false
    window._closing = true
    window._mountPending = false
    panel.Interactable = false
    launcher.Interactable = false
    for _, mini in pairs(window.Minis) do mini:Hide() end
    local duration = Motion.Duration.PanelExit
    Overlay.closeDialogs(lifetime)
    if panel.Visible and launcher.Visible then
      Motion.reveal(motion, launcher, false, nil, nil, Motion.Duration.MiniReveal, nil, nil, true)
    end
    if panel.Visible then
      motion:fade(panel, false, duration, {frame=true, step=panelScale, done=destroyNow})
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
  -- Reiniciar (6.13/6.14): sai com a animacao de saida, limpa tudo e
  -- chama config.OnRestart. Idempotente: se ja esta fechando, nao faz
  -- nada (evita duplicar a instancia num duplo clique).
  function window:Restart()
    if window._destroyed or window._closing then return end
    -- Reiniciar preserva o estado (seção 9): salva os Options atuais
    -- no ambiente global antes da saída; a instância nova restaura
    -- cada Id quando o componente é registrado (State.register).
    -- Sem ambiente gravável, o snapshot é pulado e o reinício segue
    -- normal (a janela nova nasce com os Defaults).
    local env = Env.globalEnv()
    if type(env) == "table" then
      pcall(function()
        env.ExodusUiSavedOptions = Config.snapshot(lib.Options)
      end)
    end
    window._restartPending = true
    window:Close()
  end

  window._mountPending = true
  function window:Mount()
    if not window._mountPending or window._closing or window._destroyed then return end
    if config.Autoload then lib:LoadAutoloadConfig() end
    -- O painel é recolhido por padrão. Hide apresenta o launcher e as
    -- minis solicitadas sem alterar as opções ou os estados do script.
    if config.Visible == true then window:Show() else window:Hide() end
  end

  local launcherStart, launcherPosition, launcherDragged
  Controls.drag(lifetime, reopen, function(event)
    if Overlay.busy() then return false end
    launcherStart = event.Position
    launcherPosition = launcher.Position
    launcherDragged = false
    motion:to(launcher, {Position=launcherPosition}, 0)
  end, function(event)
    local dx, dy = event.Position.X - launcherStart.X, event.Position.Y - launcherStart.Y
    if not launcherDragged and dx * dx + dy * dy < Spec.DRAG_START_SQ then return end
    launcherDragged = true
    local position = launcherPosition + UDim2.fromOffset(dx, dy)
    position = Layout.bounds(position, gui.AbsoluteSize, launcherW, launcherH, launcher.AnchorPoint,
      Spec.MINI_DRAG_VISIBLE) or position
    motion:to(launcher, {Position=position}, 0)
  end, function()
    local position = Layout.bounds(launcher.Position, gui.AbsoluteSize, launcherW, launcherH, launcher.AnchorPoint)
    if position then Motion.returnToBounds(motion, launcher, position) end
  end)
  lifetime:connect(reopen.Activated, function()
    if not launcherDragged and not Overlay.busy() then window:Toggle() end
    launcherDragged = false
  end)

  -- Arrastar pela title bar (seção 8).
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    local dragging = false
    local dragStart, startPosition
    lifetime:connect(titleBar.InputBegan, function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        -- Clique num botão do header (Info/Config/Reiniciar/Minimizar/
        -- Fechar) NÃO arrasta: o input chega no titleBar também, então
        -- verifica se há um botão de ação naquela posição. Sem a API
        -- (ambiente sem GetGuiObjectsAtPosition), arrasta como antes.
        local overAction = false
        local okObjects, objects = pcall(function()
          return gui:GetGuiObjectsAtPosition(input.Position.X, input.Position.Y)
        end)
        if okObjects and type(objects) == "table" then
          for _, object in ipairs(objects) do
            local node = object
            while node do
              if node == actionsBar then overAction = true break end
              node = node.Parent
            end
            if overAction then break end
          end
        end
        if overAction then return end
        dragging = true
        dragStart = input.Position
        startPosition = panel.Position
        motion:to(panel, {Position=startPosition}, 0)
      end
    end)
    lifetime:connect(uis.InputChanged, function(input)
      if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        panel.Position = UDim2.new(
          startPosition.X.Scale,
          startPosition.X.Offset + delta.X,
          startPosition.Y.Scale,
          startPosition.Y.Offset + delta.Y
        )
        clampPanelPosition()
      end
    end)
    lifetime:connect(uis.InputEnded, function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        if dragging then clampPanelPosition(true) end
        dragging = false
      end
    end)
    -- Borda: arrastar e redimensionar (qualquer lado/canto).
    -- Modelo: a faixa externa (EDGE_RESIZE, 8px) redimensiona e a faixa
    -- logo dentro (EDGE_MOVE, 12px) move a janela. O topo ja move pela
    -- topbar; os outros 3 lados ganham a faixa de mover. O resize segue
    -- o cursor na borda arrastada e a borda oposta fica fixa (o painel
    -- nao cresce do centro). Clicar num botao nao inicia arraste: a
    -- faixa de mover fica abaixo do conteudo (EdgeMove = 0) e os botoes
    -- continuam por cima e clicaveis; a de resize fica por cima
    -- (ResizeGrip = 30) porque a borda e so dela.
    local function panelCenter()
      local viewport = gui.AbsoluteSize
      return Vector2.new(
        panel.Position.X.Scale * viewport.X + panel.Position.X.Offset,
        panel.Position.Y.Scale * viewport.Y + panel.Position.Y.Offset
      )
    end
    local function setPanelCenter(center)
      local viewport = gui.AbsoluteSize
      panel.Position = UDim2.new(0.5, center.X - viewport.X * 0.5, 0.5, center.Y - viewport.Y * 0.5)
    end
    -- axisX: -1 borda esquerda, 0, 1 borda direita; axisY: -1 topo, 0, 1 baixo.
    -- Ligacao manual (igual a title bar), nao Controls.drag: o drag
    -- casa por UserInputType, nao por identidade do evento, entao o
    -- toque funciona tanto no Roblox (InputObject reutilizado) quanto
    -- no mock de teste (cada Fire cria um evento novo).
    local function edgeResize(handle, axisX, axisY)
      local startCursor, startCenter, startSize
      local resizing = false
      lifetime:connect(handle.InputBegan, function(event)
        if Overlay.busy() then return end
        local kind = event.UserInputType
        if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
        resizing = true
        startCursor = event.Position
        startCenter = panelCenter()
        motion:to(panel, {Position=panel.Position}, 0)
        local viewport = gui.AbsoluteSize
        startSize = Vector2.new(panel.Size.X.Scale*viewport.X + panel.Size.X.Offset, panel.Size.Y.Scale*viewport.Y + panel.Size.Y.Offset)
      end)
      lifetime:connect(uis.InputChanged, function(event)
        if not resizing then return end
        if event.UserInputType ~= Enum.UserInputType.MouseMovement and event.UserInputType ~= Enum.UserInputType.Touch then return end
        local viewport = gui.AbsoluteSize
        if viewport.X <= 0 or viewport.Y <= 0 then return end
        local dx = event.Position.X - startCursor.X
        local dy = event.Position.Y - startCursor.Y
        local newW, newH = startSize.X, startSize.Y
        local newCenter = startCenter
        local maxW = math.max(Spec.WINDOW_MIN_W, viewport.X - Spec.WINDOW_EDGE_MARGIN)
        local maxH = math.max(Spec.WINDOW_MIN_H, viewport.Y - Spec.WINDOW_EDGE_MARGIN)
        if axisX == 1 then
          -- Borda direita segue o cursor; esquerda fixa.
          newW = math.clamp(startSize.X + dx, Spec.WINDOW_MIN_W, maxW)
          newCenter = Vector2.new((startCenter.X - startSize.X / 2) + newW / 2, newCenter.Y)
        elseif axisX == -1 then
          -- Borda esquerda segue o cursor; direita fixa.
          newW = math.clamp(startSize.X - dx, Spec.WINDOW_MIN_W, maxW)
          newCenter = Vector2.new((startCenter.X + startSize.X / 2) - newW / 2, newCenter.Y)
        end
        if axisY == 1 then
          -- Borda de baixo segue o cursor; topo fixo.
          newH = math.clamp(startSize.Y + dy, Spec.WINDOW_MIN_H, maxH)
          newCenter = Vector2.new(newCenter.X, (startCenter.Y - startSize.Y / 2) + newH / 2)
        elseif axisY == -1 then
          -- Borda de cima segue o cursor; baixo fixo.
          newH = math.clamp(startSize.Y - dy, Spec.WINDOW_MIN_H, maxH)
          newCenter = Vector2.new(newCenter.X, (startCenter.Y + startSize.Y / 2) - newH / 2)
        end
        manualSize = UDim2.fromOffset(newW, newH)
        panel.Size = manualSize
        setPanelCenter(newCenter)
        fit()
        clampPanelPosition()
      end)
      lifetime:connect(uis.InputEnded, function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
          if resizing then clampPanelPosition(true) end
          resizing = false
        end
      end)
    end
    local function edgeMove(handle)
      local startCursor, startCenter
      local moving = false
      lifetime:connect(handle.InputBegan, function(event)
        if Overlay.busy() then return end
        local kind = event.UserInputType
        if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
        moving = true
        startCursor = event.Position
        startCenter = panelCenter()
        motion:to(panel, {Position=panel.Position}, 0)
      end)
      lifetime:connect(uis.InputChanged, function(event)
        if not moving then return end
        if event.UserInputType ~= Enum.UserInputType.MouseMovement and event.UserInputType ~= Enum.UserInputType.Touch then return end
        local dx = event.Position.X - startCursor.X
        local dy = event.Position.Y - startCursor.Y
        setPanelCenter(Vector2.new(startCenter.X + dx, startCenter.Y + dy))
        clampPanelPosition()
      end)
      lifetime:connect(uis.InputEnded, function(event)
        if event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch then
          if moving then clampPanelPosition(true) end
          moving = false
        end
      end)
    end
    -- Redimensionar pela borda (seção 8): a faixa externa da borda
    -- (EDGE_RESIZE) redimensiona em qualquer lado/canto; a faixa logo
    -- dentro (EDGE_MOVE) move a janela. O grip do canto inferior
    -- direito e o canto BR (mesmo handler dos outros cantos). Nao ha
    -- mais hold de 0.45s: a zona e por posicao, nao por tempo.
    -- Respeita mínimo/máximo; o conteúdo se adapta (nav/páginas/
    -- footer usam UDim2 relativo ao painel) e o fit recalcula a escala.
    if config.Resizable ~= false then
      -- Frame (não TextButton): um botão aqui, com ZIndex alto, viraria
      -- o "botão do topo" em qualquer clique (o input chega em todos os
      -- botões sobrepostos) e roubaria o feedback dos outros botões.
      -- Frame com Active recebe InputBegan/InputEnded do mesmo jeito e
      -- não entra na lista de botões do GetGuiObjectsAtPosition.
      local grip = Instance.new("Frame")
      grip.Name = "ResizeGrip"
      grip.Active = true
      grip.BackgroundTransparency = 1
      grip.BorderSizePixel = 0
      grip.AnchorPoint = Vector2.new(1, 1)
      grip.Position = UDim2.new(1, -Spec.RESIZE_GRIP_OFFSET, 1, -Spec.RESIZE_GRIP_OFFSET)
      grip.Size = UDim2.fromOffset(Spec.RESIZE_GRIP, Spec.RESIZE_GRIP)
      -- Um acima das faixas de borda: o grip (visível) ganha
      -- o input onde ele se sobrepoe as faixas de baixo/direita, entao
      -- arrastar o grip sempre redimensiona os dois eixos (canto BR),
      -- nao so um.
      grip.ZIndex = Spec.LAYER.ResizeGrip + 1
      grip.Parent = panel
      Assets.createIcon(grip, "exodus.resize", { ImageTransparency = 0.6 })
      -- O grip e o canto inferior direito (direita + baixo).
      edgeResize(grip, 1, 1)
      window._resizeGrip = grip
      -- Outros lados e cantos (o BR ja e o grip). Cada handle e um
      -- Frame invisivel com Active, por cima da borda (ResizeGrip).
      local function resizeHandle(name, anchor, position, size, axisX, axisY)
        local handle = Instance.new("Frame")
        handle.Name = name
        handle.Active = true
        handle.BackgroundTransparency = 1
        handle.BorderSizePixel = 0
        handle.AnchorPoint = anchor
        handle.Position = position
        handle.Size = size
        handle.ZIndex = Spec.LAYER.ResizeGrip
        handle.Parent = panel
        edgeResize(handle, axisX, axisY)
        return handle
      end
      local er, ec = Spec.EDGE_RESIZE, Spec.EDGE_CORNER
      resizeHandle("ResizeLeft", Vector2.new(0, 0), UDim2.new(0, 0, 0, ec), UDim2.new(0, er, 1, -2 * ec), -1, 0)
      resizeHandle("ResizeRight", Vector2.new(1, 0), UDim2.new(1, 0, 0, ec), UDim2.new(0, er, 1, -2 * ec), 1, 0)
      resizeHandle("ResizeTop", Vector2.new(0, 0), UDim2.new(0, ec, 0, 0), UDim2.new(1, -2 * ec, 0, er), 0, -1)
      resizeHandle("ResizeBottom", Vector2.new(0, 1), UDim2.new(0, ec, 1, 0), UDim2.new(1, -2 * ec, 0, er), 0, 1)
      resizeHandle("ResizeTL", Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.fromOffset(ec, ec), -1, -1)
      resizeHandle("ResizeTR", Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), UDim2.fromOffset(ec, ec), 1, -1)
      resizeHandle("ResizeBL", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.fromOffset(ec, ec), -1, 1)
    end
    -- Mover pela borda: faixa logo dentro da de resize (8-20px) nos
    -- lados esquerdo, direito e inferior. O topo ja move pela topbar.
    -- A faixa fica abaixo do conteudo (EdgeMove = 0): os botoes
    -- continuam clicaveis por cima dela; so o vazio da borda move.
    -- Nao depende de Resizable (mover nao e redimensionar).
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
    moveBand("MoveLeft", Vector2.new(0, 0), UDim2.new(0, Spec.EDGE_RESIZE, 0, 0), UDim2.new(0, Spec.EDGE_MOVE, 1, 0))
    moveBand("MoveRight", Vector2.new(1, 0), UDim2.new(1, -Spec.EDGE_RESIZE, 0, 0), UDim2.new(0, Spec.EDGE_MOVE, 1, 0))
    moveBand("MoveBottom", Vector2.new(0, 1), UDim2.new(0, 0, 1, -Spec.EDGE_RESIZE), UDim2.new(1, 0, 0, Spec.EDGE_MOVE))
    window:BindAction("Exodus.Minimize",minimizeKey,function() window:Toggle() end)
  end

  -- API da Window -------------------------------------------------------
  -- Minis com Config = true ganham a config padrao (AddSettings) num
  -- grupo da primeira aba; se ainda nao ha aba, espera a primeira.
  local miniDefaults = table.clone(lib._miniDefaults)
  for key, value in pairs(config.MiniDefaults or {}) do miniDefaults[key] = value end
  function window:SetMiniDefaults(values)
    for key, value in pairs(values) do miniDefaults[key] = value end
  end
  function window:SetMinis(values)
    local setters = {Scale="SetScale", Size="SetSize", Color="SetColor", Locked="SetLocked",
      Transparency="SetTransparency", Invisible="SetInvisible", Shape="SetShape", Enabled="SetEnabled", Visible="SetVisible"}
    for _, mini in pairs(self.Minis) do
      for key,value in pairs(values) do
        local method = setters[key]
        if method then mini[method](mini,value) end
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
    if not defaultMiniSection or not defaultMiniSection.Instance.Parent then
      defaultMiniSection = tab:AddSection("Minis")
    end
    mini:AttachConfig(defaultMiniSection)
  end
  local quickTab
  TabModule.shortcuts(window, function()
    if window._closing or window._destroyed then return end
    if not quickTab or not quickTab.Instance.Parent then quickTab = window:AddTab("Geral") end
    return quickTab
  end)
  function window:AddTab(tabConfig)
    if type(tabConfig) == "string" then tabConfig = {Title=tabConfig} end
    if type(tabConfig) ~= "table" then tabConfig = {} end
    local navButton = Instance.new("TextButton")
    navButton.Name = "NavButton"
    navButton.BackgroundColor3 = theme.PageButton
    navButton.BackgroundTransparency = 0.3
    navButton.BorderSizePixel = 0
    navButton.Text = ""
    navButton.Size = UDim2.new(1, 0, 0, Spec.NAV_BUTTON_H)
    navButton.Parent = nav
    corner(navButton, theme.RadiusTable.TitleBar or Spec.RADIUS.titleBar)
    stroke(navButton)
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
      local sub = type(properties) == "string" and {Title=properties} or table.clone(properties or {})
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
      motion:to(navButton, { BackgroundColor3 = window._selectedTab == tab and t.HeaderButtonActive or t.PageButton })
      navLabel.TextColor3 = Spec.textColor(navLabel, window._selectedTab == tab and t.Name == "Light" and Color3.new(1,1,1) or t.Text)

      local navCorner = navButton:FindFirstChildOfClass("UICorner")
      if navCorner then navCorner.CornerRadius = UDim.new(0, t.RadiusTable.TitleBar or Spec.RADIUS.titleBar) end
    end
    local navCtx = Scope.attach(ctx, navButton)
    window._paints[tab._paint] = tab._paint
    navCtx.lifetime:onDestroy(function() window._paints[tab._paint] = nil end)
    navCtx.lifetime:connect(navButton.Activated, function()
      window:SelectTab(tab)
    end)
    if not window._selectedTab then
      window:SelectTab(tab)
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
    if type(tabOrIndex) == "number" then
      tab = window._tabs[tabOrIndex]
    end
    if not tab or not table.find(window._tabs, tab) or not tab.NavButton.Visible then return end
    if window._selectedTab == tab then return end
    local previous = window._selectedTab
    window._selectedTab = tab
    if panel.Visible and not window._intro then
      local start = 0.25
      motion:fade(tab.Instance, true, Motion.Duration.Surface, {
        start = start, easing = Motion.Curve.Enter,
        step = function(alpha)
          local remaining = math.clamp((1 - alpha) / (1 - start), 0, 1)
          tab.Instance.Position = UDim2.fromOffset(0, math.round(Spec.PAGE_SLIDE * remaining))
        end,
      })
    end
    for _, other in ipairs(window._tabs) do
      other.Instance.Visible = other == tab
      if other == previous or other == tab then other._paint() end
    end
  end

  function window:SetNavLimit(n)
    -- NavLimit e so quantos botoes cabem sem rolar: a nav ja rola alem
    -- do limite, sem encolher (sem UISizeConstraint).
    local number = tonumber(n)
    if number and number > 0 then
      window._navLimit = math.max(1,math.floor(number))
    end
  end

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
      pcall(function()
        footerButton.Instance:Destroy()
      end)
    end
    window._footerButtons = {}
    window._footerButtonsById = {}
    for _, buttonConfig in ipairs(list) do
      if type(buttonConfig) ~= "table" then
        warn("[ExodusUi] SetFooterButtons: botão ignorado (precisa ser uma tabela).")
      else
      -- So o `minimize` tem comportamento padrao quando vem sem Callback.
      -- `close`/`reload` NAO tem comportamento embutido: o script precisa
      -- passar o proprio Callback (ex.: fechar via Window:Destroy()).
      if buttonConfig.Id == "minimize" and not buttonConfig.Callback then
        buttonConfig.Callback = function()
          window:Hide()
        end
      end
      makeFooterButton(buttonConfig)
      end
    end
    window:_refreshFooter()
  end

  function window:RemoveFooterButton(id)
    if id == "minimize" then minimize.Visible = false end
    local footerButton = window._footerButtonsById[id]
    if footerButton then
      footerButton:Destroy()
    end
  end

  -- Troca o título em runtime (topbar e lançador, quando ele mostra a
  -- letra do título). O subtítulo acompanha: SetSubTitle("") remove.
  function window:SetTitle(text)
    text = text or ""
    window.Title = text
    titleLabel.Text = text
    if launcherLetter then
      reopenLetter.Text = text ~= "" and text:sub(1, 1):upper() or "E"
    end
  end

  function window:SetSubTitle(text)
    if text == nil or text == "" then
      if subtitleLabel then
        subtitleLabel:Destroy()
        subtitleLabel = nil
      end
      titleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, Spec.TITLEBAR_TITLE_Y)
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
      subtitleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, Spec.TITLEBAR_TITLE_Y_SUB + Spec.TITLEBAR_TITLE_H)
      subtitleLabel.Size = UDim2.new(1, -Spec.TITLEBAR_TITLE_RIGHT, 0, Spec.TITLEBAR_SUB_H)
      subtitleLabel.Parent = titleBar
    end
    subtitleLabel.Text = text
    titleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.LOGO_SIZE + Spec.TITLEBAR_TITLE_GAP, Spec.TITLEBAR_TITLE_Y_SUB)
  end

  -- Redimensiona a janela em runtime (mesmo caminho do grip manual:
  -- o fit recalcula a escala e o conteúdo se adapta).
  function window:SetSize(size)
    if typeof(size) ~= "UDim2" then
      warn("[ExodusUi] SetSize precisa de um UDim2.")
      return
    end
    manualSize = size
    panel.Size = size
    window:Fit()
  end

  function window:IsMinimized()
    return window._minimized == true
  end

  function window:SetLogo(image)
    logo = image
    applyLogo()
  end

  function window:SetFont(newFont)
    selectedFont = newFont
    for _, object in ipairs(gui:GetDescendants()) do applyFont(object) end
    font = Spec.resolveFont(newFont)
    ctx.font = font
    Spec.applyFont(titleLabel, font, "strong")
    if subtitleLabel then
      Spec.applyFont(subtitleLabel, font, "body")
    end
    applyTheme()
  end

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
    for key, value in pairs(miniConfig or {}) do merged[key] = value end
    if merged.Config == nil then merged.Config = true end
    if merged.AllowOffscreen == nil then merged.AllowOffscreen = config.AllowOffscreen == true end
    miniConfig = merged
    local mini = MiniModule.create(ctx, id, miniConfig)
    window.Minis[id] = mini
    -- Config por padrão: toggle de visibilidade e filhos na primeira aba.
    -- Config = false desativa a montagem automática.
    -- Config = container (Section/Group/Tab): a config vai para ele.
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

  -- Acha uma aba pelo título ou pelo Header ("Config"/"Info"). Devolve
  -- a aba ou nil. Para listar todas, use GetTabs().
  function window:GetTab(title)
    for _, tab in ipairs(window._tabs) do
      if tab.Title == title or tab.Header == title then
        return tab
      end
    end
    return nil
  end

  -- Abas desta janela (cópia; mexer na tabela não afeta a janela).
  function window:GetTabs()
    return table.clone(window._tabs)
  end

  -- Página padrão Info: aba com o asset de Info (o mesmo da topbar),
  -- seção "Sobre" com o nome, a versão e um texto sobre a UI. Tudo
  -- extensível: Extra(tab) recebe a aba para adicionar seções, e
  -- SetInfoVersion/SetInfoAbout/SetInfoName atualizam o conteúdo em
  -- tempo real, sem recriar a página.
  -- config: { Title, Icon, Description, Name, Version, About,
  --   AboutTitle, SectionTitle, Extra }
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

  -- Página padrão Config: aba com salvar/carregar (usa SaveConfig/
  -- LoadConfig da library, com o FileName indicado) e uma seção de
  -- aparência com a cor dos textos. Cada padrão pode ser desligado
  -- (SaveButton/LoadButton/Appearance = false) e Extra(tab) adiciona
  -- seções. O colorpicker usa o Id "<IdPrefix>.TextColor" (padrão
  -- "Config.TextColor"); mude IdPrefix se criar duas páginas Config.
  -- config: { Title, Icon, Description, FileName = "default",
  --   IdPrefix = "Config", SaveButton, LoadButton, Appearance,
  --   SaveTitle, LoadTitle, SectionTitle, AppearanceTitle,
  --   OnSave(ok), OnLoad(count), Extra }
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
      profiles:AddButton({Title = "Excluir perfil", Callback = function()
        local selected = lib:GetOption(prefix..".Profiles")
        if not selected or not selected.Value then return end
        local name = selected.Value
        window:Dialog({Title = "Excluir " .. name .. "?", Buttons = {
          { Title = "Cancelar" }, { Title = "Excluir", Style = "danger", Callback = function()
            if lib:DeleteConfig(name) then selected:SetValues(lib:ListConfigs()) end
          end },
        }})
      end})
    end
    if cfg.Minis then
      local group = tab:AddGroup({Title="Minis", Collapsible=true, Collapsed=true})
      for _, option in ipairs({
        {"Locked","Travar posições",false}, {"Invisible","Invisíveis",false},
      }) do
        group:AddToggle(prefix..".Minis."..option[1],{Title=option[2],Default=option[3],Callback=function(value)
          local values = {[option[1]]=value}
          window:SetMiniDefaults(values)
          window:SetMinis(values)
        end})
      end
      group:AddSlider(prefix..".Minis.Scale",{Title="Escala",Min=50,Max=200,Default=100,Suffix="%",Callback=function(value)
        window:SetMiniDefaults({Scale=value/100})
        window:SetMinis({Scale=value/100})
      end})
    end
    if cfg.Appearance ~= false then
      local appearance = tab:AddSection(cfg.AppearanceTitle or "Aparência")
      appearance:AddDropdown(prefix .. ".Theme", {Title = "Tema", Values = lib:GetThemes(),
        Default = theme.Name, Callback = function(name) lib:SetTheme(name) end })
      appearance:AddColorpicker(prefix .. ".TextColor", {
        Title = "Cor dos textos", IgnoreConfig = true,
        Default = Color3.fromRGB(233, 240, 255),
        Callback = function(color) window:SetTextColor(color) end,
      })
    end
    if type(cfg.Extra) == "function" then pcall(cfg.Extra, tab) end
    return tab
  end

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
      function dialog:AddSection(title)
        return TabModule.createSection(dialogCtx, self.Body, title)
      end
      function dialog:AddGroup(properties)
        if type(properties) ~= "table" then properties = {} end
        return TabModule.createGroup(dialogCtx, self.Body, properties)
      end
      if type(dialogConfig.Build) == "function" then
        local ok, err = pcall(dialogConfig.Build, dialog)
        if not ok then dialog:Close(true) error(err,0) end
      end
      -- O corpo comeca rolado em 0: se algo rolar o ScrollingFrame
      -- durante a montagem, o primeiro componente (o slider do topo)
      -- aparece cortado. Reset defensivo depois do Build.
      dialog.Body.CanvasPosition = Vector2.new(0, 0)
    end
    return dialog
  end

  if lib._windows then
    lib._windows[#lib._windows + 1] = window
  end
  window:SetFont(selectedFont)
  applyTheme()
  window:_headers()
  -- As chamadas Add* podem suspender para resolver PNGs. Se o prazo de
  -- entrada vencer nesse intervalo, espere a construção mais externa.
  local building, due = 0, false
  local function autoMount()
    if building > 0 then due = true return end
    window:Mount()
  end
  function window:_construct(create, ...)
    if not window._mountPending or config.DeferMount then return create(...) end
    building += 1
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
    if type(create) == "function" and name:sub(1, 3) == "Add" then
      window[name] = function(...) return window:_construct(create, ...) end
    end
  end
  if type(config.Build) == "function" then
    local ok, err = pcall(config.Build, window)
    if not ok then destroyNow() error(err, 0) end
  end

  if not config.DeferMount then
    if config.Animations == false and not config.EnterDelay then window:Mount()
    else lifetime:delay(State.clampNumber(config.EnterDelay, 0, nil, Spec.ENTER_DELAY), autoMount) end
  end
  return window
end

return WindowModule
