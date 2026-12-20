--!optimize 2
-- Window da ExodusUi: painel, nav, footer, drag, minimize/reabrir.
-- A library NAO cria botao nativo de fechar nem de reload: isso pode
-- dessincronizar script e UI e carregar a UI duas vezes. Fechar/reload
-- so existem se o script criar via Window:AddFooterButton, com o proprio
-- callback (fechar via Window:Destroy()). Nenhum botao de baixo e criado
-- por padrao: `minimize` e um icone do header (topo direito). Nao existe
-- botao fixo escondido fora da API.
-- Nenhuma logica de jogo vive aqui; o jogo se conecta pelo handle da
-- Window e por ExodusUi.Options (Value/SetValue/OnChanged).
-- Minimizar mostra a UI de reabrir o menu (botao flutuante + MinimizeKey).

local Theme = require(script.Parent.Parent.theme.theme)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Env = require(script.Parent.Parent.core.env)
local Lifetime = require(script.Parent.Parent.core.lifetime)
local TabModule = require(script.Parent.tab)
local MiniModule = require(script.Parent.mini)

local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.controls)
local Layout = require(script.Parent.layout)
local Popover = require(script.Parent.popover)

local WindowModule = {}

local corner = Controls.corner

function WindowModule.create(lib, config)
  if config ~= nil and type(config) ~= "table" then
    warn("[ExodusUi] CreateWindow requer uma tabela de configuração.")
    return nil
  end
  config = table.clone(config or {})
  config.Title = config.Title or "Exodus"
  if type(config.Title) ~= "string" or config.Title == "" then
    warn("[ExodusUi] Title deve ser um texto não vazio.")
    return nil
  end
  local theme = lib._theme.current
  if type(config.Theme) == "string" then lib:SetTheme(config.Theme) end
  local Assets, Overlay = lib._assets, lib._overlay
  local parentGui = Env.parentGui()
  if not parentGui then
    warn("[ExodusUi] CreateWindow deve ser chamado no cliente com PlayerGui disponível.")
    return nil
  end
  local function stroke(parent, color)
    return Motion.outline(parent, color or theme.Outline)
  end
  local lifetime = Lifetime.new()
  local animations = lib._motionEnabled and config.Animations ~= false and config.ReducedMotion ~= true
  local motion = Motion.new(lifetime, animations)
  local selectedFont = config.Font or lib._defaultFont
  local function applyFont(object) Spec.applyTextRole(object, selectedFont) end
  local size = config.Size or UDim2.fromOffset(Spec.PANEL_W, Spec.PANEL_H)
  if typeof(size) ~= "UDim2" then
    size = UDim2.fromOffset(Spec.PANEL_W, Spec.PANEL_H)
  end
  local minSize = typeof(config.MinSize) == "Vector2" and config.MinSize or Vector2.new(350, 260)
  local maxSize = typeof(config.MaxSize) == "Vector2" and config.MaxSize or Vector2.new(1100, 850)
  local minWidth = State.clampNumber(minSize.X, 240, 1100, 350)
  local minHeight = State.clampNumber(minSize.Y, 180, 850, 260)
  local maxWidth = State.clampNumber(maxSize.X, minWidth, 2000, 1100)
  local maxHeight = State.clampNumber(maxSize.Y, minHeight, 1600, 850)
  local tabWidth = State.clampNumber(config.TabWidth, 80, 320, Spec.TAB_WIDTH)
  local navLimit = math.floor(State.clampNumber(config.NavLimit, 1, 100, 8))
  local footerLimit = math.floor(State.clampNumber(config.FooterLimit, 1, 20, 4))
  local font = Spec.resolveFont(config.Font or lib._defaultFont or Enum.Font.Gotham)
  local logo = config.Logo or lib._defaultLogo or "exodus.logo"
  local folder = config.Folder or lib._configFolder or "ExodusUi"
  local minimizeKey = config.MinimizeKey
  if minimizeKey == nil then minimizeKey = Enum.KeyCode.LeftControl end

  local function mount(name, layer)
    local gui = Instance.new("ScreenGui")
    gui.Name = name
    gui.ResetOnSpawn = false
    gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    gui.DisplayOrder = layer
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parentGui
    lifetime:connect(gui.DescendantAdded, function(object)
      applyFont(object)
      Spec.refreshTextColor(object)
      Motion.feedback(object, motion, theme)
    end)
    return gui
  end
  local aux = mount("ExodusUiAuxiliary", Spec.LAYER.Auxiliary)
  local gui = mount("ExodusUi", Spec.LAYER.Panel)
  local popups = mount("ExodusUiPopups", Spec.LAYER.Popup)

  local panel = Instance.new(animations and "CanvasGroup" or "Frame")
  panel.Name = "Panel"
  panel.BackgroundColor3 = theme.Panel
  panel.BackgroundTransparency = theme.TransparencyTable.Panel or 0.03
  panel.BorderSizePixel = 0
  panel.AnchorPoint = Vector2.new(0.5, 0.5)
  panel.Position = UDim2.fromScale(0.5, 0.5)
  panel.Size = size
  panel.Visible = false
  panel.Parent = gui
  corner(panel, theme.RadiusTable.Panel or 14)
  local panelStroke = stroke(panel)
  if config.Acrylic ~= false then
    Theme.acrylic(panel, theme)
  end

  -- Title bar
  local titleBar = Instance.new("Frame")
  titleBar.Active = true
  titleBar.Name = "TitleBar"
  titleBar.BackgroundColor3 = theme.TitleBar
  titleBar.BorderSizePixel = 0
  local topBarInset = 6
  local contentTop = topBarInset + Spec.TITLE_H + 4
  titleBar.Position = UDim2.fromOffset(topBarInset, topBarInset)
  titleBar.Size = UDim2.new(1, -2 * topBarInset, 0, Spec.TITLE_H)
  titleBar.Parent = panel
  corner(titleBar, theme.RadiusTable.TitleBar or 14)
  local titleBarStroke = stroke(titleBar, theme.TitleBarLine)
  local logoHolder = Instance.new("Frame")
  logoHolder.Name = "LogoHolder"
  logoHolder.BackgroundTransparency = 1
  logoHolder.AnchorPoint = Vector2.new(0, 0.5)
  logoHolder.Position = UDim2.new(0, 12, 0.5, 0)
  logoHolder.Size = UDim2.fromOffset(28, 28)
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
  titleLabel.Position = UDim2.fromOffset(48, config.SubTitle and 8 or 15)
  titleLabel.Size = UDim2.new(1, -176, 0, 20)
  titleLabel.Parent = titleBar
  local subtitleLabel
  do
    subtitleLabel = Instance.new("TextLabel")
    subtitleLabel.Name = "SubTitle"
    subtitleLabel.BackgroundTransparency = 1
    subtitleLabel.Text = config.SubTitle or ""
    subtitleLabel.Visible = subtitleLabel.Text ~= ""
    subtitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    subtitleLabel.TextColor3 = Spec.textColor(subtitleLabel, theme.TextMuted)
    subtitleLabel.TextTransparency = theme.TransparencyTable.SecondaryText or 0.4
    subtitleLabel.Font = Enum.Font.Gotham
    subtitleLabel.TextSize = 11
    subtitleLabel.TextXAlignment = Enum.TextXAlignment.Left
    subtitleLabel.Position = UDim2.fromOffset(48, 28)
    subtitleLabel.Size = UDim2.new(1, -176, 0, 16)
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
  pages.ClipsDescendants = true
  pages.Name = "Pages"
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
  footerPadding.PaddingLeft = UDim.new(0, 12)
  footerPadding.PaddingRight = UDim.new(0, 12)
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

  -- Lançador flutuante: mini de abrir/fechar o hub. Fica SEMPRE
  -- visivel: com o hub aberto fica menor e transparente, com o hub
  -- fechado volta ao tamanho e opacidade normais.
  -- Forma editavel: LauncherShape = "circle" (padrao, 48x48),
  -- "square" (48x48, cantos 5px) ou "pill" (72x48).
  local launcherShape = config.LauncherShape
  if launcherShape ~= "circle" and launcherShape ~= "pill" then launcherShape = "square" end
  local launcherW = launcherShape == "pill" and 72 or 48
  local launcherH = 48
  local launcher = Instance.new(animations and "CanvasGroup" or "Frame")
  launcher.Name = "Launcher"
  launcher.BackgroundTransparency = 1
  launcher.BorderSizePixel = 0
  launcher.AnchorPoint = Vector2.new(0, 1)
  launcher.Position = UDim2.new(0, 16, 1, -16)
  launcher.Size = UDim2.fromOffset(launcherW, launcherH)
  launcher.Visible = false
  launcher.Parent = aux
  local reopen = Instance.new("TextButton")
  reopen.Name = "Reopen"
  reopen.BackgroundColor3 = theme.FloatingButton
  reopen.BackgroundTransparency = theme.TransparencyTable.FloatingButton or 0.1
  reopen.BorderSizePixel = 0
  reopen.Text = ""
  reopen.TextColor3 = Spec.textColor(reopen, theme.Text)
  reopen.Font = Enum.Font.GothamMedium
  reopen.TextSize = 13
  reopen.Position = UDim2.fromOffset(1, 1)
  reopen.Size = UDim2.new(1, -2, 1, -2)
  reopen:SetAttribute("FeedbackSurface", "Button")
  reopen.Parent = launcher
  local reopenLogo = Instance.new("Frame")
  reopenLogo.AnchorPoint = Vector2.new(0.5, 0.5)
  reopenLogo.Position = UDim2.fromScale(0.5, 0.5)
  reopenLogo.Size = UDim2.fromOffset(26,26)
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
  reopenLetter.TextSize = 20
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
  corner(reopen, launcherShape == "square" and (Spec.RADIUS.square or 5) or (theme.RadiusTable.Pill or 999))
  local reopenStroke = stroke(reopen)
  launcher:SetAttribute("NoOutline", true)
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
  window._destroyed = false
  window._minimized = true
  window._minis = {}
  local exitCallbacks = {}

  local function dispose()
    if window._destroyed then return end
    window._destroyed = true
    local index = table.find(lib._windows, window)
    if index then table.remove(lib._windows, index) end
    if lib._status == "active" then lib:_refreshRestartControls() end
    lifetime:destroy()
    popups:Destroy()
    aux:Destroy()
    gui:Destroy()
    for _, callback in ipairs(exitCallbacks) do callback() end
    table.clear(exitCallbacks)
  end

  lifetime:connect(gui.Destroying, dispose)
  lifetime:connect(aux.Destroying, dispose)
  lifetime:connect(popups.Destroying, dispose)

  function window:_exit(immediate, done)
    if window._destroyed then
      if done then done() end
      return
    end
    if done then exitCallbacks[#exitCallbacks + 1] = done end
    if immediate then
      dispose()
      return
    end
    if window._closing then return end
    window._closing = true
    if window._cancelGestures then window._cancelGestures() end
    if window._dismissPopup then window._dismissPopup() end
    popups.Enabled = false
    local minis = table.clone(window._minis)
    local pending = 3
    for _ in pairs(minis) do pending += 1 end
    local function finished()
      pending -= 1
      if pending == 0 then dispose() end
    end
    Overlay.exit(finished, window)
    for _, mini in pairs(minis) do mini:Hide(finished) end
    Motion.reveal(motion, launcher, false, finished)
    if panel.Visible then Motion.reveal(motion, panel, false, finished) else finished() end
  end

  function window:Destroy(immediate) window:_exit(immediate == true) end

  local ctx = {
    lib = lib,
    window = window,
    lifetime = lifetime,
    paints = window._paints,
    font = font,
    currentFont = function() return selectedFont end,
    animations = animations,
    gui = gui,
    auxiliary = aux,
    popupGui = popups,
    overlay = Overlay,
    assets = Assets,
    theme = theme,
  }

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
      local artwork = Assets.createIcon(reopenLogo, logo or "exodus.logo")
      local function updateLabel()
        reopen.Text = artwork:GetAttribute("AssetAvailable") and "" or "Menu"
      end
      artwork:GetAttributeChangedSignal("AssetAvailable"):Connect(updateLabel)
      updateLabel()
    else
      reopen.Text = ""
    end
  end
  applyLogo()

  -- Estado do launcher: aberto = menor (escala 0.9) e transparente
  -- (GroupTransparency 0.5); fechado = tamanho e opacidade normais.
  -- A escala usa o "Reveal" (a pressao usa o PressScale, separado);
  -- a transparencia e do estado, nao da pressao.
  local function launcherOpen(open)
    motion:to(reopen, { BackgroundTransparency = open and .24 or theme.TransparencyTable.FloatingButton }, Motion.Duration.Control)
  end

  local function applyTheme()
    local t = theme
    panel.BackgroundColor3 = t.Panel
    panel.BackgroundTransparency = t.TransparencyTable.Panel
    local blur = panel:FindFirstChild("ExodusAcrylic")
    if config.Acrylic ~= false and t.Blur.Enabled then
      Theme.acrylic(panel, theme)
    elseif blur then blur:Destroy() end
    panel:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Panel)
    titleBar:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.TitleBar)
    reopen.BackgroundTransparency = t.TransparencyTable.FloatingButton
    panelStroke.Color = t.Outline
    titleBar.BackgroundColor3 = t.TitleBar
    titleBarStroke.Color = t.TitleBarLine
    titleLabel.TextColor3 = Spec.textColor(titleLabel, t.Text)
    if subtitleLabel then
      subtitleLabel.TextColor3 = Spec.textColor(subtitleLabel, t.TextMuted)
      subtitleLabel.TextTransparency = t.TransparencyTable.SecondaryText
    end
    nav.ScrollBarImageColor3 = t.Scrollbar
    reopen.BackgroundColor3 = t.FloatingButton
    reopen.TextColor3 = Spec.textColor(reopen, t.Text)
    reopenStroke.Color = t.Outline
    for _, paint in pairs(window._paints) do
      pcall(paint)
    end
  end
  window._applyTheme = applyTheme
  function window:SetTextColor(color, role)
    Spec.setTextColor(gui, color, role)
    Spec.setTextColor(aux, color, role)
    Spec.setTextColor(popups, color, role)
  end
  if config.TextColor then window:SetTextColor(config.TextColor) end
  if config.TitleColor then Spec.setTextColor(titleLabel, config.TitleColor) end
  if config.DescriptionColor and subtitleLabel then Spec.setTextColor(subtitleLabel, config.DescriptionColor) end

  -- Linha acima do rodape, de ponta a ponta: nav e pagina terminam nela.
  local divider = Instance.new("Frame")
  divider.Name = "FooterLine"
  divider.Position = UDim2.new(0, 12, 1, -Spec.FOOTER_H)
  divider.Size = UDim2.new(1, -24, 0, 1)
  divider.BackgroundColor3 = theme.Divider
  divider.BorderSizePixel = 0
  divider.Parent = panel
  corner(divider,1)
  local rail = Instance.new("Frame")
  rail.Name = "NavSurface"
  rail.BackgroundColor3 = theme.Surface
  rail.BackgroundTransparency = .68
  rail.BorderSizePixel = 0
  rail.Position = UDim2.fromOffset(5, contentTop + 5)
  rail.Size = UDim2.new(0, tabWidth - 10, 1, -contentTop - Spec.FOOTER_H - 10)
  rail.ZIndex = 1
  rail.ClipsDescendants = true
  rail.Parent = panel
  nav.ZIndex = 2
  corner(nav, theme.RadiusTable.Card)
  corner(rail, theme.RadiusTable.Card)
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
  actionsBar.Position = UDim2.new(1, -6, 0, 2)
  actionsBar.Size = UDim2.fromOffset(3 * (Spec.HIT + 4), 46)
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
  actionsLayout.Padding = UDim.new(0, 4)
  actionsLayout.Parent = actionsBar
  local actionsPadding = Instance.new("UIPadding")
  actionsPadding.PaddingTop = UDim.new(0, 2)
  actionsPadding.PaddingBottom = UDim.new(0, 2)
  actionsPadding.PaddingLeft = UDim.new(0, 2)
  actionsPadding.PaddingRight = UDim.new(0, 2)
  actionsPadding.Parent = actionsBar
  local function headerAction(name,image,order,callback)
    local action = Instance.new("TextButton")
    action.Name = name
    action.Text = ""
    action.BackgroundColor3 = theme.HeaderButton
    action.BackgroundTransparency = .12
    action.BorderSizePixel = 0
    action.LayoutOrder = order
    action.Size = UDim2.fromOffset(Spec.HIT - 2, Spec.HIT - 2)
    action.Parent = actionsBar
    local edge = stroke(action,theme.Outline)
    edge.Transparency = .35
    corner(action, theme.RadiusTable.HeaderButton)
    local holder = Instance.new("Frame")
    holder.Name = "ActionIcon"
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(18,18)
    holder.AnchorPoint = Vector2.new(.5, .5)
    holder.Position = UDim2.fromScale(.5, .5)
    holder.Parent = action
    Assets.createIcon(holder,image)
    lifetime:connect(action.Activated,callback)
    window._paints[#window._paints+1] = function()
      action.BackgroundColor3 = theme.HeaderButton
      action.Active = action.Interactable
      edge.Color = theme.Outline
    end
    return action
  end
  headerAction("Minimize", "exodus.minimize", 3, function() window:Hide() end)
  local restart = headerAction("Restart", "exodus.reload", 4, function() window:RequestRestart() end)
  headerAction("Close", "exodus.close", 5, function() window:RequestClose() end)
  restart.Interactable = type(config.Build) == "function" or type(config.OnRestart) == "function"
  if not restart.Interactable then restart.BackgroundTransparency = .65 end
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
  local refreshLayout
  local activeShortcuts = {}
  function window:_headers()
    for _, key in ipairs({ "Config", "Info" }) do
      activeShortcuts[key] = false
      for _, tab in ipairs(window._tabs) do
        if tab.Header == key and tab.NavButton.Visible then
          activeShortcuts[key] = true
          if key == "Info" then
            local action = shortcuts[key]
            local asset = tab.Icon or "exodus.information"
            if action:GetAttribute("Icon") ~= asset then
              action:SetAttribute("Icon", asset)
              local holder = action:FindFirstChild("ActionIcon")
              for _, child in ipairs(holder:GetChildren()) do child:Destroy() end
              Assets.createIcon(holder, asset)
            end
          end
          break
        end
      end
    end
    if refreshLayout then refreshLayout() end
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
    button.TextSize = 12
    button.Size = UDim2.fromOffset(120,30)
    button.LayoutOrder = #window._footerButtons + 1
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Parent = footer
    local buttonCtx = Scope.attach(ctx, button)
    local buttonLifetime = buttonCtx.lifetime
    corner(button, theme.RadiusTable.HeaderButton or 9)
    local buttonStroke = stroke(button)
    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.BorderSizePixel = 0
    label.BackgroundTransparency = 1
    label.Text = button.Text
    label.Font = Enum.Font.GothamBold
    label.TextSize = Spec.TEXT.body
    label.TextColor3 = theme.Text
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.TextTruncate = Enum.TextTruncate.AtEnd
    label.Parent = button
    button.TextTransparency = 1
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
      label.Text = footerButton.Title
    end
    function footerButton:SetIcon(icon)
      local holder = button:FindFirstChild("IconHolder")
      if holder then
        holder:Destroy()
      end
      local inset = icon and 34 or 12
      label.Position = UDim2.fromOffset(inset, 0)
      label.Size = UDim2.new(1, -(inset + 10), 1, 0)
      label.TextXAlignment = icon and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
      if icon then
        local newHolder = Instance.new("Frame")
        newHolder.Name = "IconHolder"
        newHolder.BackgroundTransparency = 1
        newHolder.AnchorPoint = Vector2.new(0, 0.5)
        newHolder.Position = UDim2.new(0, 10, .5, 0)
        newHolder.Size = UDim2.fromOffset(16, 16)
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
    buttonLifetime:connect(button.Activated, function()
      if footerButton._enabled and type(footerButton.Callback) == "function" then
        pcall(footerButton.Callback)
      end
    end)
    buttonCtx.paints[1] = function()
      local t = theme
      button.BackgroundTransparency = t.TransparencyTable[token]
      button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.HeaderButton)
      button.BackgroundColor3 = t[token]
      label.TextColor3 = Spec.textColor(label, t.Text)
      buttonStroke.Color = t.Outline
    end
    window._footerButtons[#window._footerButtons + 1] = footerButton
    window._footerButtonsById[id] = footerButton
    return footerButton
  end

  function window:_refreshFooter()
    local count = 0
    for _, item in ipairs(window._footerButtons) do
      if item._visible and not item._destroyed then count += 1 end
      item.Instance.Visible = item._visible and count <= window._footerLimit
    end
    if window._overflowButton then window._overflowButton.Visible = count > window._footerLimit end
    footer.Visible = count > 0
    divider.Visible = footer.Visible
    if refreshLayout then refreshLayout() end
  end

  local overflowButton = Instance.new("TextButton")
  overflowButton.Name = "FooterOverflow"
  overflowButton.BackgroundColor3 = theme.HeaderButton
  overflowButton.BorderSizePixel = 0
  overflowButton.Text = "…"
  overflowButton.TextColor3 = Spec.textColor(overflowButton, theme.Text)
  overflowButton.Font = Enum.Font.GothamBold
  overflowButton.TextSize = 14
  overflowButton.Size = UDim2.fromOffset(Spec.HIT, Spec.HIT - 8)
  overflowButton.Visible = false
  overflowButton.LayoutOrder = 1000
  overflowButton.Parent = footer
  corner(overflowButton, theme.RadiusTable.HeaderButton)
  window._overflowButton = overflowButton
  stroke(overflowButton)
  local overflow
  lifetime:connect(overflowButton.Activated, function()
    if overflow then
      overflow.Close()
      return
    end
    local popup = Popover.open(ctx, overflowButton, function() overflow = nil end)
    overflow = popup
    local visible, count = 0, 0
    for _, footerButton in ipairs(window._footerButtons) do
      if not footerButton._visible or footerButton._destroyed then continue end
      visible += 1
      if visible <= window._footerLimit then continue end
      count += 1
      local item = Instance.new("TextButton")
      item.Name = "OverflowAction"
      item.LayoutOrder = count
      item.BackgroundColor3 = theme.DropdownOption
      item.BorderSizePixel = 0
      item.Text = footerButton.Title
      item.TextColor3 = Spec.textColor(item, theme.Text)
      item.Font = Enum.Font.Gotham
      item.TextSize = Spec.TEXT.body
      item.TextXAlignment = Enum.TextXAlignment.Left
      item.TextTruncate = Enum.TextTruncate.AtEnd
      item.Size = UDim2.new(1, 0, 0, Spec.HIT)
      item.Interactable = footerButton._enabled
      Layout.padding(item, 10, 0)
      corner(item, theme.RadiusTable.Control)
      item.Parent = popup.Body
      popup.Life:connect(item.Activated, function()
        popup.Close()
        if footerButton._visible and not footerButton._destroyed and footerButton._enabled
          and type(footerButton.Callback) == "function" then footerButton.Callback() end
      end)
    end
    popup:SetCount(count)
  end)

  local defaultSize = size
  local position = UDim2.fromScale(.5, .5)
  local bounds = Vector2.new(Spec.PANEL_W, Spec.PANEL_H)
  local function clamp(value, minimum, maximum)
    return math.clamp(value, math.min(minimum, maximum), maximum)
  end

  refreshLayout = function()
    local vp = gui.AbsoluteSize
    if vp.X <= 0 or vp.Y <= 0 then return end
    local margin = Spec.SAFE_MARGIN
    local w = clamp(size.X.Scale * vp.X + size.X.Offset, minWidth, math.max(1, math.min(maxWidth, vp.X - 2 * margin)))
    local h = clamp(size.Y.Scale * vp.Y + size.Y.Offset, minHeight, math.max(1, math.min(maxHeight, vp.Y - 2 * margin)))
    bounds = Vector2.new(w, h)
    panel.Size = UDim2.fromOffset(w, h)
    local x = clamp(position.X.Scale * vp.X + position.X.Offset, margin + w/2, vp.X - margin - w/2)
    local y = clamp(position.Y.Scale * vp.Y + position.Y.Offset, margin + h/2, vp.Y - margin - h/2)
    panel.Position = UDim2.fromOffset(x, y)

    local compact = w < Spec.COMPACT_WIDTH
    local bottom = footer.Visible and Spec.FOOTER_H or 4
    local left = compact and 0 or math.min(tabWidth, math.floor(w * .30))
    local navHeight = Spec.NAV_BUTTON_H + 16
    local top = compact and contentTop + navHeight or contentTop
    nav.ScrollingDirection = compact and Enum.ScrollingDirection.X or Enum.ScrollingDirection.Y
    nav.AutomaticCanvasSize = compact and Enum.AutomaticSize.X or Enum.AutomaticSize.Y
    navLayout.FillDirection = compact and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical
    navPadding.PaddingTop, navPadding.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
    nav.Position = UDim2.fromOffset(0, contentTop)
    local navLimit = window._navLimit
    local navLength = navLimit * (Spec.NAV_BUTTON_H + Spec.CARD_GAP) - Spec.CARD_GAP + 8
    local navWidth = navLimit * (112 + Spec.CARD_GAP) - Spec.CARD_GAP + 2 * Spec.GAP
    nav.Size = compact and UDim2.fromOffset(math.min(w, navWidth), navHeight)
      or UDim2.fromOffset(left, math.min(math.max(1, h - contentTop - bottom), navLength))
    rail.Position, rail.Size = nav.Position, nav.Size
    pages.Position = UDim2.fromOffset(left, top)
    pages.Size = UDim2.new(1, -left, 1, -top - bottom)
    for _, tab in ipairs(window._tabs) do
      tab.NavButton.Size = compact and UDim2.fromOffset(112, Spec.NAV_BUTTON_H) or UDim2.new(1, 0, 0, Spec.NAV_BUTTON_H)
    end

    shortcuts.Info.Visible = activeShortcuts.Info == true and not compact
    shortcuts.Config.Visible = activeShortcuts.Config == true and not compact
    local actions = (shortcuts.Info.Visible and 1 or 0) + (shortcuts.Config.Visible and 1 or 0) + 3
    local actionWidth = actions * (Spec.HIT + 2)
    actionsBar.Size = UDim2.fromOffset(actionWidth, 46)
    titleLabel.Size = UDim2.new(1, -(52 + actionWidth), 0, 20)
    subtitleLabel.Size = UDim2.new(1, -(52 + actionWidth), 0, 16)
  end

  function window:Show()
    if window._destroyed or window._closing or not window._minimized then return end
    window._minimized = false
    popups.Enabled = true
    Motion.reveal(motion, panel, true)
    launcherOpen(true)
  end
  function window:Hide()
    if window._destroyed or window._closing or window._minimized then return end
    window._minimized = true
    if window._cancelGestures then window._cancelGestures() end
    popups.Enabled = false
    if window._dismissPopup then window._dismissPopup() end
    Motion.reveal(motion, panel, false)
    launcherOpen(false)
  end
  function window:Close() self:_exit(false) end
  function window:Toggle()
    if self._minimized then self:Show() else self:Hide() end
  end

  function window:IsOpen() return not self._minimized and not self._closing end
  function window:Own(resource)
    if not self._closing and not self._destroyed then return lifetime:add(resource) end
    return nil
  end
  function window:SetPosition(nextPosition)
    if typeof(nextPosition) ~= "UDim2" or self._closing then return false end
    position = nextPosition
    refreshLayout()
    return true
  end
  function window:SetSize(nextSize)
    if typeof(nextSize) ~= "UDim2" or self._closing then return false end
    size = nextSize
    refreshLayout()
    return true
  end
  function window:SetTitle(text)
    if type(text) ~= "string" then return false end
    self.Title, config.Title = text, text
    Motion.text(motion, titleLabel, text)
    applyLauncherContent()
    return true
  end
  function window:SetDescription(text)
    if text ~= nil and type(text) ~= "string" then return false end
    text = text or ""
    subtitleLabel.Visible = text ~= ""
    titleLabel.Position = UDim2.fromOffset(48, subtitleLabel.Visible and 8 or 15)
    Motion.text(motion, subtitleLabel, text, theme.TransparencyTable.SecondaryText)
    return true
  end

  Motion.reveal(motion, launcher, true)
  popups.Enabled = false
  window:_refreshFooter()

  local launcherStart, launcherAbsolute, launcherDragged
  local cancelLauncher = Controls.drag(lifetime, reopen, function(event)
    launcherStart = event.Position
    local origin = aux.AbsolutePosition
    launcherAbsolute = Vector2.new(launcher.AbsolutePosition.X - origin.X, launcher.AbsolutePosition.Y - origin.Y)
    launcherDragged = false
    return not Overlay.busy() and not window._closing
  end, function(event)
    local dx, dy = event.Position.X - launcherStart.X, event.Position.Y - launcherStart.Y
    if not launcherDragged and dx * dx + dy * dy < 36 then return end
    launcherDragged = true
    local viewport = gui.AbsoluteSize
    local x = math.clamp(launcherAbsolute.X + dx, 0, math.max(0, viewport.X - launcherW))
    local y = math.clamp(launcherAbsolute.Y + dy, 0, math.max(0, viewport.Y - launcherH))
    launcher.Position = UDim2.fromOffset(x, y + launcherH)
  end)
  lifetime:connect(aux:GetPropertyChangedSignal("AbsoluteSize"), function()
    if not launcherDragged and launcher.Position.Y.Scale == 1 then return end
    local vp = aux.AbsoluteSize
    local current = launcher.Position
    launcher.Position = UDim2.fromOffset(math.clamp(current.X.Offset, 0, math.max(0, vp.X - launcherW)),
      math.clamp(current.Y.Offset, math.min(vp.Y, launcherH), vp.Y))
  end)
  lifetime:connect(reopen.Activated, function()
    if not launcherDragged and not Overlay.busy() then window:Toggle() end
    launcherDragged = false
  end)

  local gestureCancels = {}
  function window._cancelGestures()
    cancelLauncher()
    for _, cancel in ipairs(gestureCancels) do cancel() end
  end
  local pressInProgress = false
  local function addWindowGesture(area, edgeX, edgeY)
    local startPoint, startPosition, startSize, phase, generation
    generation = 0
    local cancel = Controls.drag(lifetime, area, function(event)
      if window._minimized or window._closing or Overlay.busy() or pressInProgress then return false end
      pressInProgress = true
      startPoint, startPosition, startSize = event.Position, panel.Position, bounds
      phase = "pending"
      generation += 1
      local activeGeneration = generation
      if edgeX ~= 0 or edgeY ~= 0 then
        lifetime:delay(Spec.RESIZE_HOLD, function()
          if phase == "pending" and generation == activeGeneration then phase = "resize" end
        end)
      end
      return true
    end, function(event)
      local dx, dy = event.Position.X - startPoint.X, event.Position.Y - startPoint.Y
      if phase == "pending" then
        if dx * dx + dy * dy < Spec.DRAG_THRESHOLD ^ 2 then return end
        phase = "move"
      end
      local x, y = startPosition.X.Offset, startPosition.Y.Offset
      if phase == "move" then
        position = UDim2.fromOffset(x + dx, y + dy)
      elseif phase == "resize" then
        local vp, margin = gui.AbsoluteSize, Spec.SAFE_MARGIN
        local w, h = startSize.X, startSize.Y
        if edgeX ~= 0 then
          local available = edgeX > 0 and (vp.X - margin - x + w / 2) or (x + w / 2 - margin)
          w = clamp(w + dx * edgeX, minWidth, math.max(1, math.min(maxWidth, available)))
        end
        if edgeY ~= 0 then
          local available = edgeY > 0 and (vp.Y - margin - y + h / 2) or (y + h / 2 - margin)
          h = clamp(h + dy * edgeY, minHeight, math.max(1, math.min(maxHeight, available)))
        end
        position = UDim2.fromOffset(x + edgeX * (w - startSize.X) / 2, y + edgeY * (h - startSize.Y) / 2)
        size = UDim2.fromOffset(w, h)
      end
      refreshLayout()
    end, function()
      phase = nil
      pressInProgress = false
    end)
    gestureCancels[#gestureCancels + 1] = cancel
  end

  addWindowGesture(titleLabel, 0, 0)
  if config.Resizable ~= false then
    for _, edge in ipairs({
      { -1, 0, UDim2.fromOffset(0, 8), UDim2.new(0, 8, 1, -16) },
      { 1, 0, UDim2.new(1, -8, 0, 8), UDim2.new(0, 8, 1, -16) },
      { 0, -1, UDim2.fromOffset(8, 0), UDim2.new(1, -16, 0, 7) },
      { 0, 1, UDim2.new(0, 8, 1, -8), UDim2.new(1, -16, 0, 8) },
      { 1, 1, UDim2.new(1, -18, 1, -18), UDim2.fromOffset(18, 18) },
    }) do
      local handle = Instance.new("Frame")
      handle.Name = "ResizeEdge"
      handle.BackgroundTransparency = 1
      handle.Position, handle.Size = edge[3], edge[4]
      handle.Active = true
      handle.ZIndex = 6
      handle.Parent = panel
      addWindowGesture(handle, edge[1], edge[2])
    end
  end
  titleLabel.Active = true
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), function()
    window._cancelGestures()
    refreshLayout()
  end)
  local uis = game:GetService("UserInputService")
  if minimizeKey then
    lifetime:connect(uis.InputBegan, function(input, processed)
      if not processed and not Overlay.busy() and not State.isBlocked() and input.KeyCode == minimizeKey then
        window:Toggle()
      end
    end)
  end

  -- API da Window -------------------------------------------------------
  -- Minis com Config = true ganham a config padrao (AddSettings) num
  -- grupo da primeira aba; se ainda nao ha aba, espera a primeira.
  local pendingMiniConfigs = {}
  local function attachMiniConfig(mini)
    local tab = window._tabs[1]
    if not tab then
      pendingMiniConfigs[#pendingMiniConfigs + 1] = mini
      return
    end
    local group = tab:AddGroup({ Title = tostring(mini.Id), Collapsible = true })
    mini:AddSettings(group)
  end
  function window:AddTab(tabConfig)
    if self._closing or (tabConfig ~= nil and type(tabConfig) ~= "table") then return nil end
    tabConfig = tabConfig or {}
    if tabConfig.Title ~= nil and type(tabConfig.Title) ~= "string" then return nil end
    local navButton = Instance.new("TextButton")
    navButton.Name = "NavButton"
    navButton.BackgroundColor3 = theme.PageButton
    navButton.BackgroundTransparency = 0.3
    navButton.BorderSizePixel = 0
    navButton.Text = ""
    navButton.Size = UDim2.new(1, 0, 0, Spec.NAV_BUTTON_H)
    navButton.Parent = nav
    corner(navButton, theme.RadiusTable.TitleBar or 14)
    local navButtonStroke = stroke(navButton)
    local navLabel = Instance.new("TextLabel")
    navLabel.Name = "Title"
    navLabel.BackgroundTransparency = 1
    navLabel.Text = tabConfig.Title or "Tab"
    navLabel.TextTruncate = Enum.TextTruncate.AtEnd
    navLabel.TextColor3 = Spec.textColor(navLabel, theme.Text)
    navLabel.Font = Enum.Font.GothamMedium
    navLabel.TextSize = 12
    navLabel.TextXAlignment = Enum.TextXAlignment.Left
    navLabel.Parent = navButton
    local tab = TabModule.create(ctx, pages, navButton, tabConfig)
    tab.Header = tabConfig.Header or tab.Title
    tab:SetIcon(tabConfig.Icon or (tab.Header == "Info" and "exodus.information"))
    window._tabs[#window._tabs + 1] = tab
    window:_headers()
    tab._paint = function()
      local t = theme
      motion:to(navButton, { BackgroundColor3 = window._selectedTab == tab and t.HeaderButtonActive or t.PageButton })
      local base = window._selectedTab == tab and t.HeaderButtonActive or t.PageButton
      navLabel.TextColor3 = Spec.textColor(navLabel, Theme.legibleText(base, t))
      navButtonStroke.Color = t.Outline
      local navCorner = navButton:FindFirstChildOfClass("UICorner")
      if navCorner then navCorner.CornerRadius = UDim.new(0, t.RadiusTable.TitleBar or 14) end
    end
    local navCtx = Scope.attach(ctx, navButton)
    window._paints[tab._paint] = tab._paint
    navCtx.lifetime:onDestroy(function() window._paints[tab._paint] = nil end)
    navCtx.lifetime:connect(navButton.Activated, function()
      window:SelectTab(tab)
    end)
    if not window._selectedTab then window:SelectTab(tab) end
    refreshLayout()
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
    if window._dismissPopup then window._dismissPopup() end
    if animations then
      motion:to(tab.Instance, { Position = UDim2.fromOffset(0, 5) }, 0)
      motion:to(tab.Instance, { Position = UDim2.fromOffset(0, 0) }, Motion.Duration.Control)
    end
    for _, other in ipairs(window._tabs) do
      other.Instance.Visible = other == tab
      if other == previous or other == tab then other._paint() end
    end
  end

  function window:SetNavLimit(value)
    local limit = State.clampNumber(value, 1, 100, nil)
    if not limit or self._closing then return false end
    self._navLimit = math.floor(limit)
    refreshLayout()
    return true
  end

  function window:AddFooterButton(buttonConfig)
    if self._closing or (buttonConfig ~= nil and type(buttonConfig) ~= "table") then return nil end
    buttonConfig = buttonConfig or {}
    if buttonConfig.Id and window._footerButtonsById[buttonConfig.Id] then
      warn("[ExodusUi] FooterButton '" .. tostring(buttonConfig.Id) .. "' ja existe. Use SetFooterButtons para trocar.")
      return nil
    end
    local footerButton = makeFooterButton(buttonConfig)
    window:_refreshFooter()
    return footerButton
  end

  function window:SetFooterButtons(list)
    if self._closing or (list ~= nil and type(list) ~= "table") then return false end
    for _, footerButton in ipairs(window._footerButtons) do
      footerButton._destroyed = true
      pcall(function()
        footerButton.Instance:Destroy()
      end)
    end
    window._footerButtons = {}
    window._footerButtonsById = {}
    for _, buttonConfig in ipairs(list or {}) do
      -- So o `minimize` tem comportamento padrao quando vem sem Callback.
      -- `close`/`reload` NAO tem comportamento embutido: o script precisa
      -- passar o proprio Callback (ex.: fechar via Window:Destroy()).
      if type(buttonConfig) ~= "table" then continue end
      if buttonConfig.Id == "minimize" and not buttonConfig.Callback then
        buttonConfig = table.clone(buttonConfig)
        buttonConfig.Callback = function()
          window:Hide()
        end
      end
      window:AddFooterButton(buttonConfig)
    end
    window:_refreshFooter()
    return true
  end

  function window:RemoveFooterButton(id)
    local footerButton = window._footerButtonsById[id]
    if footerButton then
      footerButton:Destroy()
    end
  end

  function window:SetLogo(image)
    logo = image
    applyLogo()
  end

  function window:SetFont(newFont)
    selectedFont = newFont
    for _, root in ipairs({ gui, aux, popups }) do
      for _, object in ipairs(root:GetDescendants()) do applyFont(object) end
    end
    font = Spec.resolveFont(newFont)
    ctx.font = font
    Spec.applyFont(titleLabel, font, "strong")
    if subtitleLabel then
      Spec.applyFont(subtitleLabel, font, "body")
    end
    applyTheme()
  end

  function window:AddMini(id, miniConfig)
    if self._closing or type(id) ~= "string" or id == "" or self._minis[id] then return nil end
    local mini = MiniModule.create(ctx, id, miniConfig)
    if not mini then return nil end
    self._minis[id] = mini
    mini._lifetime:onDestroy(function() self._minis[id] = nil end)
    -- Config = true: a mini ja vem com a config padrao (tamanho, cor,
    -- transparencia, invisivel, forma, travada) na primeira aba.
    -- Config = container (Section/Group/Tab): a config vai para ele.
    if mini and miniConfig and miniConfig.Config ~= nil then
      if type(miniConfig.Config) == "table" then
        local container = miniConfig.Config
        if type(container.AddToggle) == "function" then
          mini:AddSettings(container)
        elseif type(container.AddGroup) == "function" then
          mini:AddSettings(container:AddGroup({ Title = tostring(id), Collapsible = true }))
        end
      elseif miniConfig.Config == true then
        attachMiniConfig(mini)
      end
    end
    return mini
  end

  function window:Dialog(dialogConfig)
    if dialogConfig ~= nil and type(dialogConfig) ~= "table" then return nil end
    dialogConfig = table.clone(dialogConfig or {})
    dialogConfig.TextColor = dialogConfig.TextColor or gui:GetAttribute("ExodusTextColor")
    dialogConfig._Owner = self
    if self._closing then return nil end
    if self._dismissPopup then self._dismissPopup() end
    local dialog = Overlay.dialog(lifetime, dialogConfig, selectedFont, animations)
    if not dialog then return nil end
    if dialog.Body then
      local dialogCtx = table.clone(ctx)
      dialogCtx.lifetime = dialog._lifetime
      dialogCtx.dialog = dialog
      function dialog:AddSection(title)
        return TabModule.createSection(dialogCtx, self.Body, title)
      end
      function dialog:AddGroup(properties)
        return TabModule.createGroup(dialogCtx, self.Body, properties)
      end
      if type(dialogConfig.Build) == "function" then
        local ok, message = pcall(dialogConfig.Build, dialog)
        if not ok then
          dialog:Close(true)
          error(message, 0)
        end
      end
      -- O corpo comeca rolado em 0: se algo rolar o ScrollingFrame
      -- durante a montagem, o primeiro componente (o slider do topo)
      -- aparece cortado. Reset defensivo depois do Build.
      dialog.Scroller.CanvasPosition = Vector2.new(0, 0)
    end
    return dialog
  end

  function window:Confirm(properties)
    if type(properties) ~= "table" then return nil end
    return self:Dialog({
      Title = properties.Title,
      Content = properties.Content,
      Buttons = {
        { Title = properties.Accept or "Confirmar", Style = properties.Danger and "danger" or "primary",
          Callback = properties.Callback },
        { Title = properties.Cancel or "Cancelar" },
      },
    })
  end

  function window:RequestClose()
    return self:Confirm({
      Title = "Fechar ExodusUI?", Content = "A interface e seus controles flutuantes serão encerrados.",
      Accept = "Fechar", Danger = true, Callback = function() lib:Destroy() end,
    })
  end

  function window:SetRestartHandler(handler)
    if handler ~= nil and type(handler) ~= "function" then return false end
    config.OnRestart = handler
    lib:_refreshRestartControls()
    return true
  end
  function window:_refreshRestart(canRebuild)
    restart.Interactable = type(config.OnRestart) == "function" or canRebuild
    restart.BackgroundTransparency = restart.Interactable and .12 or .64
  end
  window._recipe = type(config.Build) == "function" and config or nil
  function window:RequestRestart()
    if not restart.Interactable then return nil end
    return self:Confirm({
      Title = "Reiniciar ExodusUI?", Content = "A interface será reconstruída com os valores iniciais.",
      Accept = "Reiniciar", Callback = function()
        lib:Restart(config.OnRestart)
      end,
    })
  end

  function window:GetPage(id)
    for _, tab in ipairs(self._tabs) do
      if tab.Header == id or tab.Title == id then return tab end
    end
    return nil
  end

  lib._windows[#lib._windows + 1] = window
  lib:_refreshRestartControls()
  if type(config.Build) == "function" then
    local ok, message = pcall(config.Build, window, lib)
    if not ok then
      dispose()
      error(message, 0)
    end
  end
  if config.DefaultPages ~= false then
    local defaults = type(config.DefaultPages) == "table" and config.DefaultPages or {}
    if defaults.Config ~= false and not window:GetPage("Config") then
      local page = window:AddTab({ Title = "Config", Header = "Config", Icon = "exodus.settings" })
      local settings = page:AddSection("Janela")
      settings:AddButton({
        Title = "Restaurar tamanho e posição", Icon = "exodus.reload",
        Callback = function()
          window:SetPosition(UDim2.fromScale(.5, .5))
          window:SetSize(defaultSize)
        end,
      })
      if type(defaults.Config) == "function" then defaults.Config(page, window, lib) end
    end
    if defaults.Info ~= false and not window:GetPage("Info") then
      local page = window:AddTab({ Title = "Info", Header = "Info", Icon = "exodus.information" })
      local info = page:AddSection("Sobre")
      info:AddDisplay({ Title = "ExodusUI", Content = lib.Version, Icon = "exodus.information" })
      if type(defaults.Info) == "function" then defaults.Info(page, window, lib) end
    end
  end
  window:SetFont(selectedFont)
  applyTheme()
  window:_headers()
  return window
end

return WindowModule
