-- LocalScript em examples, com dist/main como ModuleScript, ou loadstring.
-- Tudo (load inicial e Reiniciar) usa o ultimo commit: resolve o SHA pela
-- API do GitHub e, se ela falhar (rate limit), usa a main com um
-- cache-buster para o raw nao servir codigo velho em cache.
local function latestRef()
  local ok, sha = pcall(function()
    return game:HttpGet("https://api.github.com/repos/Repp35/ExodusUi/commits/main"):match('"sha"%s*:%s*"(%x+)"')
  end)
  if ok and type(sha) == "string" and sha ~= "" then return sha end
  return nil
end
local REF = latestRef()
local function rawUrl(path)
  if REF then
    return "https://raw.githubusercontent.com/Repp35/ExodusUi/" .. REF .. "/" .. path
  end
  return "https://raw.githubusercontent.com/Repp35/ExodusUi/main/" .. path .. "?v=" .. os.time()
end
-- loadLibrary executa a library do zero: o Reiniciar usa ela para o
-- reload de verdade (destroi a instancia e carrega outra).
local function loadLibrary()
  if script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("dist") then
    return require(script.Parent.Parent.dist.main)
  end
  return loadstring(game:HttpGet(rawUrl("dist/main.luau")))()
end

local ExodusUi = loadLibrary()

ExodusUi:RegisterAsset("catalog", "rbxassetid://6031265976", { Recolorable = true })

local function mount(visible)
  -- O asset do catalogo vive na instancia: no reload ele precisa ser
  -- registrado de novo na instancia nova.
  ExodusUi:RegisterAsset("catalog", "rbxassetid://6031265976", { Recolorable = true })
  local Window = ExodusUi:CreateWindow({
    Title = "Exodus",
    SubTitle = "Teste de componentes",
    Logo = "exodus.emblem",
    Animations = true,
    AutoScale = true,
    Visible = visible,
    LauncherShape = "pill",
  })

  local function log(id)
    return function(value) print("[ExodusUi]", id, "=", value) end
  end

  --------------------------------------------------------------------------------
  -- Teste: todos os componentes
  --------------------------------------------------------------------------------
  local Teste = Window:AddTab({ Title = "Teste", Description = "Controles, seleções e ações", Icon = "exodus.home" })

  local Controles -- declarado antes: o filtro da busca aponta para ele
  local Busca = Teste:AddSection("Busca")
  Busca:AddInput("Search", {
    Title = "Filtrar",
    Placeholder = "Digite para filtrar os componentes…",
    Callback = function(query) Controles:SetFilter(query) end,
  })

  Controles = Teste:AddSection("Controles com estado")
  local parent = Controles:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Description = "Liga e desliga o farm automático.",
    Default = false,
    Callback = log("AutoFarm"),
  })
  local children = parent:AddChildren()
  children:AddToggle("Nested", { Title = "Legit" })
  children:AddNumber("Interval", { Title = "Intervalo", Min = 0, Max = 30 })
  parent:AddInline():AddColorpicker("InlineColor", {
    Title = "Cor do modo", Default = Color3.fromRGB(167, 183, 243),
  })
  Controles:AddCheckbox("Enabled", { Title = "Habilitado", Default = true, Callback = log("Enabled") })
  Controles:AddStepper("Amount", {
    Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2, Callback = log("Amount"),
  })
  Controles:AddSlider("WalkSpeed", {
    Title = "WalkSpeed", Default = 16, Min = 0, Max = 100, Step = 1,
    Suffix = " studs/s", Callback = log("WalkSpeed"),
  })
  Controles:AddInput("PlayerName", {
    Title = "Nome do jogador", Default = "", Placeholder = "Digite um nome…",
    Callback = log("PlayerName"),
  })
  Controles:AddNumber("Delay", {
    Title = "Delay", Default = 0.5, Min = 0, Max = 5, Step = 0.1, Callback = log("Delay"),
  })
  Controles:AddDropdown("Target", {
    Title = "Alvo", Values = { "Perto", "Longe", "Boss" }, Default = "Perto",
    Callback = log("Target"),
  })
  Controles:AddDropdown("Modes", {
    Title = "Modos (multi)", Values = { "Farm", "Grind", "Boss", "Evento" },
    Default = { "Farm" }, Multi = true, Callback = log("Modes"),
  })
  Controles:AddSegmented("Team", {
    Title = "Time", Values = { "Azul", "Vermelho", "Neutro" }, Default = "Neutro",
    Callback = log("Team"),
  })
  local triggerMode = Controles:AddSegmented("TriggerMode", {
    Title = "Ativação", Values = { "Hold", "Toggle" }, Default = "Hold",
  })
  Controles:AddSegmented("TriggerMode3", {
    Title = "Ativação com modo extra", Values = { "Hold", "Toggle", "Auto" }, Default = "Hold",
  })
  local rates = Teste:AddSection("Taxas")
  rates:AddNumber("RatePerSecond", { Title = "Por segundo", Default = 12, Min = 1, Max = 60 })
  rates:AddNumber("RateInterval", { Title = "Intervalo em ms", Default = 80, Min = 10, Max = 1000 })
  rates:AddRateSelector("RateMode", {
    Title = "Unidade da taxa",
    Modes = {
      { Value = "CPS", Option = "RatePerSecond" },
      { Value = "MS", Option = "RateInterval" },
      { Value = "Auto", ReadOnly = true },
    },
  })
  local locked = Controles:AddToggle("LockedFeature", { Title = "Opção bloqueada", Locked = true })
  locked:AddChildren():AddToggle("UnlockedChild", { Title = "Filho disponível" })
  locked:AddChildren({ AlwaysVisible = true, Parents = { triggerMode } })
    :AddReadout("SharedChild", { Title = "Filho compartilhado", Default = "Visível" })

  Controles:AddRate("Rating", { Title = "Avaliação", Default = 4, Max = 5, Callback = log("Rating") })
  Controles:AddRate("BigRating", { Title = "Avaliação longa", Default = 7, Max = 12, Callback = log("BigRating") })
  Controles:AddColorpicker("Tint", {
    Title = "Cor", Default = Color3.fromRGB(143, 113, 247), Transparency = 0,
    Callback = log("Tint"),
  })
  Controles:AddKeybind("Shortcut", {
    Title = "Atalho", Default = Enum.KeyCode.F, Mode = "Toggle",
    Callback = function(active) ExodusUi.Options.Status:SetValue(active and "ON" or "OFF") end,
  })
  Controles:AddReadout("Status", { Title = "Status", Default = "Pronto" })
  Controles:AddProgressBar("Progress", { Title = "Progresso", Default = 70, Min = 0, Max = 100 })

  -- Combinações: dois componentes no mesmo cartão, slots esquerdo/direito.
  local Pares = Teste:AddSection("Combinações (pares)")
  local pair1 = Pares:AddPair()
  pair1.Left:AddRate("PairRating", { Title = "Avaliação", Default = 4, Max = 5, Callback = log("PairRating") })
  pair1.Right:AddToggle("PairActive", { Title = "Ativo", Default = true, Callback = log("PairActive") })
  local pair2 = Pares:AddPair()
  pair2.Left:AddToggle("PairMode", { Title = "Modo", Default = false, Callback = log("PairMode") })
  pair2.Right:AddButton({ Title = "Executar", Callback = function() print("[ExodusUi] Par: Executar") end })
  local pair3 = Pares:AddPair()
  pair3.Left:AddButton({ Title = "Aplicar", Callback = function() print("[ExodusUi] Par: Aplicar") end })
  pair3.Right:AddSegmented("PairTeam", { Title = "Time", Values = { "Azul", "Vermelho" }, Default = "Azul", Callback = log("PairTeam") })
  local pair4 = Pares:AddPair()
  pair4.Left:AddToggle("PairSwitch", { Title = "Liga", Default = true, Callback = log("PairSwitch") })
  pair4.Right:AddRate("PairStars", { Title = "Nota", Default = 3, Max = 5, Callback = log("PairStars") })

  local Visual = Teste:AddSection("Texto e informação")
  Visual:AddLabel({ Text = "Isto é um Label — texto simples, sem estado." })
  Visual:AddParagraph({
    Title = "Parágrafo",
    Content = "Isto é um Paragraph — título com um texto maior embaixo, para explicar alguma coisa.",
  })
  Visual:AddDisplay({ Title = "Catálogo", Content = "Ícone com a cor do tema", Icon = "catalog" })
  Visual:AddAlert({ Title = "Info", Content = "Isto é um Alert do tipo info.", Type = "info" })
  Visual:AddAlert({ Title = "Aviso", Content = "Isto é um Alert do tipo warn.", Type = "warn" })
  Visual:AddAlert({ Title = "Erro", Content = "Isto é um Alert do tipo error.", Type = "error" })
  Visual:AddDivider()
  Visual:AddImage({ Title = "Imagem", Image = "exodus.logo", Size = UDim2.fromOffset(120, 60) })
  Visual:AddSpacer({ Height = 12 })
  Visual:AddButton({
    Title = "Mostrar Dialog",
    Description = "Abre um Dialog de exemplo.",
    Callback = function()
      Window:Dialog({
        Title = "Exodus",
        Content = "Isto é um Dialog. Os botões abaixo têm callback próprio.",
        Buttons = {
          { Title = "OK", Callback = function() print("[ExodusUi] Dialog: OK") end },
          { Title = "Cancelar", Callback = function() print("[ExodusUi] Dialog: Cancelar") end },
        },
      })
    end,
  })
  Visual:AddButton({
    Title = "Editar no modal",
    Description = "Controles da página em um diálogo com rolagem.",
    Callback = function()
      Window:Dialog({
        Title = "Preferências de teste",
        Content = "Os controles têm ID enquanto o diálogo está aberto.",
        ContentColor = Color3.fromRGB(208, 223, 252),
        Width = 440,
        Height = 380,
        Buttons = {
          { Icon = "exodus.document", Style = "primary", KeepOpen = true, Callback = function(dialog)
            local value = ExodusUi.Options.ModalSize:GetValue()
            dialog:SetText("Valor atual: " .. value)
          end },
          { Icon = "exodus.close", Style = "secondary" },
          { Icon = "exodus.minimize", Style = "danger", KeepOpen = true, Callback = function()
            ExodusUi.Options.ModalSize:SetValue(0)
          end },
          { Icon = "exodus.check", Style = "secondary" },
        },
        Build = function(dialog)
          local options = dialog:AddSection("Aparência")
          options:AddSlider("ModalSize", { Title = "Tamanho", Default = 48 })
          options:AddInput("ModalTitle", { Title = "Título", Placeholder = "Digite um título", Callback = function(value)
            dialog:SetTitle(value ~= "" and value or "Preferências de teste")
          end })
          options:AddColorpicker("ModalColor", {
            Title = "Cor do texto", Default = Color3.fromRGB(233, 240, 255),
            Callback = function(color) dialog:SetTextColor(color) end,
          })
          local group = dialog:AddGroup({ Title = "Detalhes", Collapsible = true })
          group:AddCheckbox("ModalDetails", { Title = "Mostrar detalhes", Default = true })
          group:AddParagraph({ Title = "Rolagem", Content = "Role para alcançar o fim do conteúdo." })
          dialog:AddButton({ Title = "Fechar" })
        end,
      })
    end,
  })
  Visual:AddButton({
    Title = "Notificar",
    Description = "Dispara um Notify de exemplo.",
    Callback = function()
      ExodusUi:Notify({ Title = "Exodus", Content = "Isto é uma notificação.", Duration = 4 })
    end,
  })

  -- Linha lado a lado + grupo recolhível
  local Linha = Teste:AddSection("Linha e grupo")
  local row = Linha:AddRow()
  row:AddToggle("RowA", { Title = "A", Default = true, Callback = log("RowA") })
  row:AddToggle("RowB", { Title = "B", Default = false, Callback = log("RowB") })
  local grupo = Teste:AddGroup({ Title = "Avançado (clique para recolher)", Collapsible = true, Collapsed = true })
  grupo:AddSlider("Precision", { Title = "Precisão", Default = 50, Min = 0, Max = 100, Callback = log("Precision") })
  grupo:AddParagraph({ Title = "Estado", Content = "Tudo que tem Id vive em ExodusUi.Options." })

  -- Minis e ações do script
  Linha:AddToggle("ShowMini", { Title = "Mostrar painel" })
  Window:AddMini("Quick", {
    Title = "Habilitado", Shape = "panel", Bind = "Enabled", VisibleWhen = "ShowMini",
  })
  local pill = Window:AddMini("Pill", {
    Title = "Modo", Shape = "pill", Bind = "AutoFarm",
    OnDragEnd = function(position) print("[ExodusUi] Pill arrastada para", position) end,
  })
  pill:SetPosition(UDim2.fromOffset(16,130))
  pill:SetText("Modo")
  Linha:AddButton({Title = "Alternar pílula", Callback = function() pill:Toggle() end})
  local manual = Window:AddMini("Manual", {
    Title = "Painel manual", Action = true, ActionText = "ACIONAR",
    Position = UDim2.new(1,-210,0,120),
    OnPress = function() ExodusUi.Options.Status:SetValue("Pressionado") end,
    OnRelease = function() ExodusUi.Options.Status:SetValue("Solto") end,
    Callback = function() ExodusUi:Notify({ Content = "Ação manual", Channel = "toast" }) end,
  })
  local modes = Window:AddMini("Modes", {
    Title = "Modo", Shape = "square", Size = 65,
    Default = "Hold", Position = UDim2.fromOffset(16,210),
    States = {
      { Value = "Hold", Color = Color3.fromRGB(70, 56, 106) },
      { Value = "Toggle", Color = Color3.fromRGB(63, 73, 122) },
      { Value = "Auto", Color = Color3.fromRGB(43, 88, 105) },
    },
  })
  Linha:AddButton({ Title = "Mostrar painel manual", Callback = function() manual:Toggle() end })
  Linha:AddButton({ Title = "Mostrar seletor flutuante", Callback = function() modes:Toggle() end })
  -- Formas da mini: circulo (Size x Size, redondo) e mini com a config
  -- padrao ligada (Config = true: tamanho, cor, transparencia,
  -- invisivel, forma e trava vao para a primeira aba).
  local circle = Window:AddMini("Circle", {
    Title = "Círculo", Shape = "circle", Size = 56, Default = false,
    Position = UDim2.fromOffset(16, 290),
  })
  Linha:AddButton({ Title = "Mostrar círculo", Callback = function() circle:Toggle() end })
  local configured = Window:AddMini("Configurada", {
    Title = "Config", Shape = "circle", Size = 56, Config = true,
    Position = UDim2.fromOffset(96, 290),
  })
  Linha:AddButton({ Title = "Mostrar mini configurada", Callback = function() configured:Toggle() end })
  -- Re-executa o test-all do ultimo commit (nunca o script atual). Sem
  -- rede/HttpGet (teste), cai para o loadLibrary atual. Mora dentro do
  -- mount para enxergar o mount no fallback.
  local function reloadScript()
    local ref
    local ok, sha = pcall(function()
      return game:HttpGet("https://api.github.com/repos/Repp35/ExodusUi/commits/main"):match('"sha"%s*:%s*"(%x+)"')
    end)
    if ok and type(sha) == "string" and sha ~= "" then ref = sha end
    local url
    if ref then
      url = "https://raw.githubusercontent.com/Repp35/ExodusUi/" .. ref .. "/examples/test-all.luau"
    else
      url = "https://raw.githubusercontent.com/Repp35/ExodusUi/main/examples/test-all.luau?v=" .. os.time()
    end
    local okSrc, src = pcall(function() return game:HttpGet(url) end)
    if okSrc and type(src) == "string" and src ~= "" then
      return loadstring(src)()
    end
    ExodusUi = loadLibrary()
    mount(true)
  end
  Window:AddFooterButton({
    Id = "reload", Title = "Reiniciar",
    Callback = function()
      -- Reload de verdade: destroi esta janela E a instancia, busca o
      -- test-all do ultimo commit e executa de novo. Nunca re-executa
      -- o script atual.
      Window:Destroy()
      reloadScript()
    end,
  })
  Window:AddFooterButton({
    Id = "close", Title = "Fechar",
    Callback = function() Window:Close() end,
  })

  -- Acesso por Options (teste de leitura/escrita por script)
  ExodusUi.Options.AutoFarm:OnChanged(function(value) print("[ExodusUi] Options.AutoFarm:", value) end)
  ExodusUi.Options.WalkSpeed:SetValue(32)
  print("[ExodusUi] WalkSpeed agora:", ExodusUi.Options.WalkSpeed:GetValue())

  --------------------------------------------------------------------------------
  -- Universal: página padrão do jogo
  --------------------------------------------------------------------------------
  local Universal = Window:AddTab({ Title = "Universal", Description = "Preferências gerais", Icon = "exodus.globe" })
  local Uni = Universal:AddSection("Universal")
  Uni:AddToggle("Fly", { Title = "Fly", Default = false, Callback = log("Fly") })
  Uni:AddSlider("FlySpeed", { Title = "Fly Speed", Default = 50, Min = 0, Max = 200, Callback = log("FlySpeed") })
  Uni:AddKeybind("FlyKey", { Title = "Tecla do Fly", Default = Enum.KeyCode.E, Mode = "Toggle" })
  Uni:AddButton({
    Title = "Restaurar valores",
    Callback = function()
      ExodusUi.Options.Fly:SetValue(false)
      ExodusUi.Options.FlySpeed:SetValue(50)
      ExodusUi:Notify({ Channel = "toast", Content = "Valores restaurados" })
    end,
  })

  --------------------------------------------------------------------------------
  -- Config: salvar e carregar
  --------------------------------------------------------------------------------
  local ConfigTab = Window:AddTab({ Title = "Config", Description = "Configurações e aparência", Icon = "exodus.settings" })
  local Cfg = ConfigTab:AddSection("Config")
  Cfg:AddColorpicker("MenuTextColor", {
    Title = "Cor dos textos", Default = Color3.fromRGB(233, 240, 255),
    Callback = function(color) Window:SetTextColor(color) end,
  })
  Cfg:AddColorpicker("ManualTextColor", {
    Title = "Texto da mini manual", Default = Color3.fromRGB(233, 240, 255),
    Callback = function(color) manual:SetTextColor(color) end,
  })
  local miniSettings = ConfigTab:AddGroup({ Title = "Painel manual", Collapsible = true })
  manual:AddSettings(miniSettings, "Manual")
  local pillSettings = ConfigTab:AddGroup({ Title = "Pílula", Collapsible = true, Collapsed = true })
  pill:AddSettings(pillSettings, "Pill")
  local modeSettings = ConfigTab:AddGroup({ Title = "Seletor flutuante", Collapsible = true, Collapsed = true })
  modes:AddSettings(modeSettings, "ModeMini")
  Cfg:AddButton({
    Title = "Salvar config",
    Description = "Salva os Values de Options em ExodusUi/teste.json.",
    Callback = function()
      ExodusUi:Notify({ Channel = "toast", Content = ExodusUi:SaveConfig("teste") and "Config salva" or "Gravação indisponível" })
    end,
  })
  Cfg:AddButton({
    Title = "Carregar config",
    Description = "Carrega ExodusUi/teste.json e aplica nos componentes.",
    Callback = function()
      ExodusUi:Notify({ Channel = "toast", Content = "Opções carregadas: " .. ExodusUi:LoadConfig("teste") })
    end,
  })
  Cfg:AddButton({
    Title = "Trocar tema",
    Description = "Cria e aplica um tema de exemplo (só visual).",
    Callback = function()
      ExodusUi:CreateTheme("Roxo", { Accent = Color3.fromRGB(180, 120, 255) })
      ExodusUi:SetTheme("Roxo")
      ExodusUi:Notify({Channel = "toast", Content = "Tema Roxo"})
    end,
  })
  Cfg:AddButton({
    Title = "Voltar ao tema Exodus",
    Callback = function() ExodusUi:SetTheme("Exodus") ExodusUi:Notify({Channel = "toast", Content = "Tema Exodus"}) end,
  })

  --------------------------------------------------------------------------------
  -- Info: sobre a UI
  --------------------------------------------------------------------------------
  local Info = Window:AddTab({ Title = "Info", Icon = "exodus.document", Description = "Sobre a ExodusUi" })
  local Sobre = Info:AddSection("Sobre")
  Sobre:AddDisplay({ Title = "UI", Content = "ExodusUi" })
  Sobre:AddDisplay({ Title = "Versão", Content = ExodusUi.Version })
  Sobre:AddParagraph({
    Title = "ExodusUi",
    Content = "UI open source para Roblox. Um tema, poucos componentes, um jeito só de fazer cada coisa.",
  })
  Sobre:AddDivider()
  Sobre:AddLabel({ Text = "Minimize (botão ou LeftControl) esconde a janela e mostra o botão de reabrir." })
  Sobre:AddLabel({ Text = "A UI nunca roda duas vezes: executar o loadstring de novo destrói a instância anterior." })
end

mount(false)
