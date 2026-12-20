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
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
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

local function stroke(parent, color)
  return Motion.outline(parent, color or Theme.current.Outline)
end

function WindowModule.create(lib, config)
  config = config or {}
  if type(config.Title) ~= "string" or config.Title == "" then
    warn("[ExodusUi] CreateWindow precisa de um Title.")
    return nil
  end
  local theme = Theme.current
  -- CreateWindow({ Theme = "Nome" }) aplica o tema (só "Exodus" vem na v1;
  -- tema desconhecido da warn em SetTheme e mantem o atual).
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
  local tabWidth = State.clampNumber(config.TabWidth, 80, 320, Spec.TAB_WIDTH)
  local navLimit = math.floor(State.clampNumber(config.NavLimit, 1, 100, 8))
  local footerLimit = math.floor(State.clampNumber(config.FooterLimit, 1, 20, 4))
  local font = Spec.resolveFont(config.Font or lib._defaultFont or Enum.Font.Gotham)
  local logo = config.Logo or lib._defaultLogo or "exodus.emblem"
  local folder = config.Folder or lib._configFolder or "ExodusUi"
  local minimizeKey = config.MinimizeKey or Enum.KeyCode.LeftControl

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
  lifetime:connect(gui.DescendantAdded, applyFont)
  lifetime:connect(gui.DescendantAdded, Spec.refreshTextColor)
  lifetime:connect(gui.DescendantAdded,function(object) Motion.feedback(object,motion,theme) end)

  local panel = Instance.new(config.Animations == false and "Frame" or "CanvasGroup")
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
  panel.Parent = gui
  corner(panel, theme.RadiusTable.Panel or 14)
  local panelStroke = stroke(panel)
  if config.Acrylic ~= false then
    Theme.blur(panel, lifetime)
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
  if config.SubTitle then
    subtitleLabel = Instance.new("TextLabel")
    subtitleLabel.Name = "SubTitle"
    subtitleLabel.BackgroundTransparency = 1
    subtitleLabel.Text = config.SubTitle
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
  local pages = Instance.new(config.Animations == false and "Frame" or "CanvasGroup")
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
  if launcherShape ~= "square" and launcherShape ~= "pill" then launcherShape = "circle" end
  local launcherW = launcherShape == "pill" and 72 or 48
  local launcherH = 48
  local launcher = Instance.new(config.Animations == false and "Frame" or "CanvasGroup")
  launcher.Name = "Launcher"
  launcher.BackgroundTransparency = 1
  launcher.BorderSizePixel = 0
  launcher.AnchorPoint = Vector2.new(0, 1)
  launcher.Position = UDim2.new(0, 16, 1, -16)
  launcher.Size = UDim2.fromOffset(launcherW, launcherH)
  launcher.Visible = false
  launcher.ZIndex = 11
  launcher.Parent = gui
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
  -- Pressao do launcher: so a escala (PressScale). A transparencia e
  -- do estado aberto/fechado, nao da pressao — senao a pressao brigava
  -- com o estado e o launcher ficava preso meio transparente.
  local launcherPressScale = Instance.new("UIScale")
  launcherPressScale.Name = "PressScale"
  launcherPressScale.Scale = 1
  launcherPressScale.Parent = launcher
  local function launcherPress()
    motion:to(launcherPressScale, { Scale = 0.9 }, Motion.Duration.Feedback)
  end
  local function launcherRelease()
    motion:to(launcherPressScale, { Scale = 1 }, Motion.Duration.Feedback)
  end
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
  window._destroyed = false
  window._minimized = false

  -- Desmontagem imediata (sem animacao). O Destroy() publico passa pela
  -- saida animada quando a janela esta visivel.
  local function destroyNow()
    if window._destroyed then
      return
    end
    window._destroyed = true
    if lib._windows then
      for index, other in ipairs(lib._windows) do
        if other == window then
          table.remove(lib._windows, index)
          break
        end
      end
    end
    lifetime:destroy()
    table.clear(window._paints)
    table.clear(window._tabs)
    table.clear(window._footerButtons)
    table.clear(window._footerButtonsById)
    pcall(function()
      gui:Destroy()
    end)
  end
  function window:Destroy()
    if window._destroyed or window._closing then return end
    -- Fechar era instantaneo ("duro"): o Destroy destruia o gui na hora.
    -- Com a UI na tela (janela visivel ou so a mini), some com fade e
    -- so depois desmonta. Minimizada, so a mini esta na tela e ela some
    -- com fade pelo Close() tambem.
    if (panel.Visible or launcher.Visible) and panel:IsA("CanvasGroup") then
      window:Close()
      return
    end
    destroyNow()
  end

  lifetime:connect(gui.Destroying, function() window:Destroy() end)

  local ctx = {
    lib = lib,
    window = window,
    lifetime = lifetime,
    paints = window._paints,
    font = font,
    currentFont = function() return selectedFont end,
    animations = config.Animations ~= false,
    gui = gui,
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
      Assets.createIcon(reopenLogo, logo or "exodus.emblem")
    end
  end
  applyLogo()

  -- Estado do launcher: aberto = menor (escala 0.9) e transparente
  -- (GroupTransparency 0.5); fechado = tamanho e opacidade normais.
  -- A escala usa o "Reveal" (a pressao usa o PressScale, separado);
  -- a transparencia e do estado, nao da pressao.
  local function launcherOpen(open, easing)
    local revealScale = launcher:FindFirstChild("Reveal")
    if revealScale then motion:to(revealScale, { Scale = open and 0.9 or 1 }, Motion.Duration.Surface, nil, easing) end
    if launcher:IsA("CanvasGroup") then motion:to(launcher, { GroupTransparency = open and 0.5 or 0 }, Motion.Duration.Surface, nil, easing) end
  end

  local function applyTheme()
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
      if object:GetAttribute("ExodusVector") then
        for _, part in ipairs(object:GetDescendants()) do
          if part:IsA("Frame") then part.BackgroundColor3 = part:GetAttribute("Face") and t.Panel or t.Icon end
          if part:IsA("UIStroke") then part.Color = t.Icon end
        end
      end
    end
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
  actionsBar.Position = UDim2.new(1, -10, 0, 8)
  actionsBar.Size = UDim2.fromOffset(146, 34)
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
  actionsLayout.Padding = UDim.new(0, 7)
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
    action.Size = UDim2.fromOffset(30,30)
    action.Parent = actionsBar
    local edge = stroke(action,theme.Outline)
    edge.Transparency = .35
    corner(action, theme.RadiusTable.HeaderButton)
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromOffset(18,18)
    holder.Position = UDim2.fromOffset(6,6)
    holder.Parent = action
    Assets.createIcon(holder,image)
    lifetime:connect(action.Activated,callback)
    window._paints[#window._paints+1] = function()
      action.BackgroundColor3 = theme.HeaderButton
      edge.Color = theme.Outline
    end
    return action
  end
  local minimize = headerAction("Minimize","exodus.minimize",3,function() window:Hide() end)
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
      padding.PaddingLeft = UDim.new(0,icon and 22 or 0)
      if icon then
        local newHolder = Instance.new("Frame")
        newHolder.Name = "IconHolder"
        newHolder.BackgroundTransparency = 1
        newHolder.AnchorPoint = Vector2.new(0, 0.5)
        newHolder.Position = UDim2.new(0,8,.5,0)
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
      local t = Theme.current
      button.BackgroundTransparency = t.TransparencyTable[token]
      button:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.HeaderButton)
      button.BackgroundColor3 = t[token]
      button.TextColor3 = Spec.textColor(button, t.Text)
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
    if window._overflowButton then
      window._overflowButton.Visible = count > window._footerLimit
    end
  end

  -- Botao "..." de overflow do footer.
  local overflowButton = Instance.new("TextButton")
  overflowButton.Name = "FooterOverflow"
  overflowButton.BackgroundColor3 = theme.HeaderButton
  overflowButton.BorderSizePixel = 0
  overflowButton.Text = "..."
  overflowButton.TextColor3 = Spec.textColor(overflowButton, theme.Text)
  overflowButton.Font = Enum.Font.GothamBold
  overflowButton.TextSize = 14
  overflowButton.Size = UDim2.new(0, 40, 0, 30)
  overflowButton.Visible = false
  overflowButton.LayoutOrder = 1000
  overflowButton.Parent = footer
  corner(overflowButton, theme.RadiusTable.HeaderButton or 9)
  window._overflowButton = overflowButton
  stroke(overflowButton)
  local overflowMenu
  lifetime:connect(overflowButton.Activated, function()
    if overflowMenu then
      overflowMenu:Destroy()
      overflowMenu = nil
      return
    end
    overflowMenu = Instance.new("Frame")
    overflowMenu.Name = "OverflowMenu"
    overflowMenu.BackgroundColor3 = Theme.current.DropdownHolder
    overflowMenu.BorderSizePixel = 0
    overflowMenu.AnchorPoint = Vector2.new(1, 1)
    overflowMenu.Position = UDim2.new(1, -12, 1, -Spec.FOOTER_H - 4)
    overflowMenu.AutomaticSize = Enum.AutomaticSize.Y
    overflowMenu.Size = UDim2.new(0, 180, 0, 0)
    overflowMenu.ZIndex = 8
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
    menuPadding.PaddingTop = UDim.new(0, 6)
    menuPadding.PaddingBottom = UDim.new(0, 6)
    menuPadding.PaddingLeft = UDim.new(0, 6)
    menuPadding.PaddingRight = UDim.new(0, 6)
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
        item.TextSize = 12
        item.TextXAlignment = Enum.TextXAlignment.Left
        item.TextTruncate = Enum.TextTruncate.AtEnd
        item.Size = UDim2.new(1, 0, 0, 28)
        item.Parent = overflowMenu
        local itemPadding = Instance.new("UIPadding")
        itemPadding.PaddingLeft = UDim.new(0, 10)
        itemPadding.PaddingRight = UDim.new(0, 10)
        itemPadding.Parent = item
        corner(item, theme.RadiusTable.Control)
        stroke(item)
        menuCtx.lifetime:connect(item.Activated, function()
          overflowMenu:Destroy()
          overflowMenu = nil
          if footerButton._enabled and type(footerButton.Callback) == "function" then
            pcall(footerButton.Callback)
          end
        end)
      end
    end
  end)

  local scale = Instance.new("UIScale")
  scale.Parent = panel
  local targetScale = 1
  local function fit()
    if config.AutoScale == false then return end
    local viewport = gui.AbsoluteSize
    if viewport.X <= 0 or viewport.Y <= 0 then return end
    local width = size.X.Scale * viewport.X + size.X.Offset
    local height = size.Y.Scale * viewport.Y + size.Y.Offset
    targetScale = math.min(1, math.max(0.1, (viewport.X - 24) / math.max(width, 1)),
      math.max(0.1, (viewport.Y - 24) / math.max(height, 1)))
    if not window._minimized then motion:to(scale, { Scale = targetScale }) end
  end
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
  fit()
  function window:Show()
    if window._destroyed or window._closing then return end
    window._minimized = false
    panel.Interactable = true
    if not panel.Visible then
      scale.Scale = targetScale * 0.96
      if panel:IsA("CanvasGroup") then panel.GroupTransparency = 1 end
      -- O contorno nao segue o GroupTransparency: sem animar ele junto,
      -- aparecia antes do painel e sumia depois do resto.
      panelStroke.Transparency = 1
    end
    panel.Visible = true
    -- Entrada usa Sine, nao o Quart padrao: o Quart faz 80% do fade no
    -- primeiro frame e a janela parecia aparecer seca, sem animacao.
    -- O Sine espalha o fade pela duracao inteira e a entrada fica visivel.
    local enterEasing = Enum.EasingStyle.Sine
    if panel:IsA("CanvasGroup") then motion:to(panel, { GroupTransparency = 0 }, Motion.Duration.Surface, nil, enterEasing) end
    motion:to(panelStroke, { Transparency = 0.46 }, Motion.Duration.Surface, nil, enterEasing)
    motion:to(scale, { Scale = targetScale }, Motion.Duration.Surface, nil, enterEasing)
    -- O launcher PERMANECE VISIVEL com o hub aberto: fica menor e
    -- transparente (estado "aberto") e segue clicavel para fechar.
    if not launcher.Visible then Motion.reveal(motion, launcher, true, nil, enterEasing) end
    reopen.Interactable = true
    launcherOpen(true, enterEasing)
  end
  function window:Hide()
    if window._destroyed or window._closing then return end
    window._minimized = true
    panel.Interactable = false
    if panel.Visible then
      if panel:IsA("CanvasGroup") then motion:to(panel, { GroupTransparency = 1 }, Motion.Duration.Surface) end
      motion:to(panelStroke, { Transparency = 1 }, Motion.Duration.Surface)
      motion:to(scale, { Scale = targetScale * 0.96 }, Motion.Duration.Surface, function()
        if window._minimized then panel.Visible = false end
      end)
    end
    if not launcher.Visible then Motion.reveal(motion, launcher, true) end
    reopen.Interactable = true
    launcherOpen(false)
  end
  function window:Close()
    if window._destroyed or window._closing then return end
    window._closing = true
    panel.Interactable = false
    launcher.Interactable = false
    -- A mini some junto com a janela: sem o fade ela ficava congelada
    -- no estado "aberto" (0.9 / 0.5) e sumia seca quando o gui era
    -- destruido, sem nenhuma animacao.
    if not panel.Visible then
      -- Janela minimizada: so a mini esta na tela. Espera o fade dela
      -- terminar antes de desmontar; sem nada na tela, desmonta na hora.
      if launcher.Visible then
        Motion.reveal(motion, launcher, false, destroyNow)
      else
        destroyNow()
      end
      return
    end
    if launcher.Visible then Motion.reveal(motion, launcher, false) end
    if panel:IsA("CanvasGroup") then motion:to(panel, { GroupTransparency = 1 }, Motion.Duration.Surface) end
    motion:to(panelStroke, { Transparency = 1 }, Motion.Duration.Surface)
    motion:to(scale, { Scale = targetScale * 0.96 }, Motion.Duration.Surface, function()
      destroyNow()
    end)
  end
  function window:Toggle()
    if not window._minimized then
      window:Hide()
    else
      window:Show()
    end
  end

  if config.Visible ~= false then window:Show() else window:Hide() end

  local launcherStart, launcherAbsolute, launcherDragged
  Controls.drag(lifetime, reopen, function(event)
    launcherStart = event.Position
    launcherAbsolute = launcher.AbsolutePosition
    launcherDragged = false
    return not Overlay.busy()
  end, function(event)
    local dx, dy = event.Position.X - launcherStart.X, event.Position.Y - launcherStart.Y
    if not launcherDragged and dx * dx + dy * dy < 36 then return end
    launcherDragged = true
    local viewport = gui.AbsoluteSize
    local x = math.clamp(launcherAbsolute.X + dx, 0, math.max(0, viewport.X - launcherW))
    local y = math.clamp(launcherAbsolute.Y + dy, 0, math.max(0, viewport.Y - launcherH))
    launcher.Position = UDim2.fromOffset(x, y + launcherH)
  end)
  lifetime:connect(reopen.Activated, function()
    if not launcherDragged and not Overlay.busy() then window:Toggle() end
    launcherDragged = false
  end)

  -- Arrastar pela title bar.
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if okUis and uis then
    local dragging = false
    local dragStart, startPosition
    lifetime:connect(titleBar.InputBegan, function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPosition = panel.Position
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
      end
    end)
    lifetime:connect(uis.InputEnded, function(input)
      if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        dragging = false
      end
    end)
    -- MinimizeKey reabre/fecha o menu.
    if minimizeKey then
      lifetime:connect(uis.InputBegan, function(input, gameProcessed)
        if gameProcessed then
          return
        end
        if Overlay.busy() or State.isBlocked() then
          return
        end
        if input.KeyCode == minimizeKey then
          window:Toggle()
        end
      end)
    end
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
    tabConfig = tabConfig or {}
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
    tab:SetIcon(tabConfig.Icon)
    tab.Header = tabConfig.Header or tab.Title
    window._tabs[#window._tabs + 1] = tab
    window:_headers()
    tab._paint = function()
      local t = Theme.current
      motion:to(navButton, { BackgroundColor3 = window._selectedTab == tab and t.HeaderButtonActive or t.PageButton })
      navLabel.TextColor3 = Spec.textColor(navLabel, t.Text)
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
    tab.Instance.Position = UDim2.fromOffset(0,8)
    motion:to(tab.Instance, { Position = UDim2.fromOffset(0, 0) }, Motion.Duration.Surface)
    if pages:IsA("CanvasGroup") then
      pages.GroupTransparency = 0.75
      motion:to(pages, { GroupTransparency = 0 }, Motion.Duration.Surface)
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
    minimize.Visible = false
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
      if buttonConfig.Id == "minimize" and not buttonConfig.Callback then
        buttonConfig.Callback = function()
          window:Hide()
        end
      end
      makeFooterButton(buttonConfig)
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
    local mini = MiniModule.create(ctx, id, miniConfig)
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
    dialogConfig = table.clone(dialogConfig or {})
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
        return TabModule.createGroup(dialogCtx, self.Body, properties)
      end
      if type(dialogConfig.Build) == "function" then dialogConfig.Build(dialog) end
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
  return window
end

return WindowModule
