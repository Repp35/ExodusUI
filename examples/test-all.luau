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
  -- Re-executa o test-all do ultimo commit (nunca o script atual). Sem
  -- rede/HttpGet (teste), cai para o loadLibrary atual. Mora no topo
  -- do mount para virar OnRestart do CreateWindow. O OnRestart roda
  -- depois da saida animada e da limpeza (6.13/6.14).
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
  local Window = ExodusUi:CreateWindow({
    Title = "Exodus",
    SubTitle = "Teste de componentes",
    Animations = true,
    AutoScale = true,
    Visible = visible,
    OnRestart = reloadScript,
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
  -- Personalização avançada do Segmented: rótulos e cores por opção.
  Controles:AddSegmented("ModeLabels", {
    Title = "Modo (rótulos e cores)", Values = { "A", "B", "C" },
    Labels = { A = "Alpha", B = "Beta", C = "Gama" },
    Colors = {
      A = Color3.fromRGB(90, 140, 255),
      B = Color3.fromRGB(140, 90, 255),
      C = Color3.fromRGB(90, 200, 160),
    },
    Default = "A", Callback = log("ModeLabels"),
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
  -- Texto longo: o valor tem teto de largura e não estoura o cartão.
  Controles:AddReadout("ValorLongo", { Title = "Valor longo", Default = ("x"):rep(100) })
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
  -- Texto longo: o conteúdo quebra de linha e o cartão cresce.
  Visual:AddParagraph({
    Title = "Texto longo",
    Content = ("Isto é um texto longo para testar a quebra de linha dentro do cartão. "):rep(12),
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

  -- Conteúdo dinâmico: criar, mudar e mostrar/esconder em runtime,
  -- sem recriar a janela.
  local Dinamico = Teste:AddSection("Dinâmico")
  local dynCount = 0
  Dinamico:AddButton({
    Title = "Adicionar opção",
    Description = "Cria um toggle novo na seção, com Id único.",
    Callback = function()
      dynCount += 1
      Dinamico:AddToggle("Dinamico" .. dynCount, { Title = "Opção dinâmica " .. dynCount, Default = false })
      print("[ExodusUi] Opção dinâmica criada:", dynCount)
    end,
  })
  Dinamico:AddButton({
    Title = "Mudar título do Status",
    Description = "Troca o título do Readout em runtime.",
    Callback = function() ExodusUi.Options.Status:SetTitle("Status (título trocado)") end,
  })
  Dinamico:AddButton({
    Title = "Mudar descrição do Auto Farm",
    Description = "Troca a descrição do toggle em runtime.",
    Callback = function() parent:SetDescription("Descrição trocada em runtime.") end,
  })
  Dinamico:AddToggle("ShowRating", {
    Title = "Mostrar Avaliação", Default = true,
    Callback = function(value) ExodusUi.Options.Rating:SetVisible(value) end,
  })

  -- Janela: redimensionar em runtime (mesmo caminho do grip).
  local Janela = Teste:AddSection("Janela")
  Janela:AddButton({
    Title = "Janela pequena",
    Description = "Redimensiona para 400x300 — o conteúdo se adapta.",
    Callback = function() Window:SetSize(UDim2.fromOffset(400, 300)) end,
  })
  Janela:AddButton({
    Title = "Janela normal",
    Description = "Volta para 580x460.",
    Callback = function() Window:SetSize(UDim2.fromOffset(580, 460)) end,
  })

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
  -- Reiniciar via API (nao e nativo): o dev cria o proprio botao no
  -- rodape, mostra o Dialog dele e chama window:Restart(). O Restart
  -- chama OnRestart (reloadScript, acima). Fechar continua nativo na
  -- topbar.
  Window:AddFooterButton({
    Id = "reload",
    Title = "Reiniciar",
    Icon = "exodus.restart",
    Callback = function()
      Window:Dialog({
        Title = "Reiniciar",
        Content = "Reiniciar o script? Ele será destruído e carregado de novo.",
        Buttons = {
          { Title = "Cancelar", Style = "secondary" },
          { Title = "Reiniciar", Style = "primary", Callback = function() Window:Restart() end },
        },
      })
    end,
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
  -- 6.12: a aba Info usa o mesmo asset de Info da topbar
  -- ("exodus.information"); antes usava "exodus.document" e a mesma
  -- acao tinha dois icones diferentes.
  local Info = Window:AddTab({ Title = "Info", Icon = "exodus.information", Description = "Sobre a ExodusUi" })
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

  --------------------------------------------------------------------------------
  -- Minis: TODAS as variantes de mini UI, visíveis na tela
  --------------------------------------------------------------------------------
  -- A janela é 580x460 centralizada (viewport 1200x900: x 310-890,
  -- y 220-680); o lançador fica no canto inferior esquerdo. As minis
  -- ficam nas bordas, fora do painel, para todas ficarem visíveis
  -- ao mesmo tempo. Cada uma já nasce visível (Show): os controles
  -- da aba mostram, escondem ou mudam cada variante.
  local Minis = Window:AddTab({ Title = "Minis", Description = "Todas as variantes de mini UI", Icon = "exodus.home" })
  -- Mini comum: quadrada por padrão (48x48), com estado (liga/desliga).
  local comum = Window:AddMini("MiniComum", {
    Title = "Comum", Default = false, Position = UDim2.fromOffset(16, 98),
  })
  comum:Show()
  -- Mini quadrada grande (Size 64).
  local quadrada = Window:AddMini("MiniQuadrada", {
    Title = "Quadrada", Shape = "square", Size = 64, Default = true,
    Position = UDim2.fromOffset(16, 162),
  })
  quadrada:Show()
  -- Mini círculo (Size x Size, redonda).
  local circulo = Window:AddMini("MiniCirculo", {
    Title = "Círculo", Shape = "circle", Size = 56, Default = false,
    Position = UDim2.fromOffset(16, 242),
  })
  circulo:Show()
  -- Mini pílula (retângulo bem arredondado, 144x48).
  local pilula = Window:AddMini("MiniPilula", {
    Title = "Pílula", Shape = "pill", Default = true,
    Position = UDim2.fromOffset(16, 314),
  })
  pilula:Show()
  -- Mini só com ícone: sem Default, Bind ou States, mostra só o ícone.
  local icone = Window:AddMini("MiniIcone", {
    Title = "Ícone", Icon = "exodus.home", Position = UDim2.fromOffset(16, 378),
  })
  icone:Show()
  -- Mini travada: dá pra usar, mas não dá pra arrastar.
  local travada = Window:AddMini("MiniTravada", {
    Title = "Travada", Default = true, Locked = true,
    Position = UDim2.fromOffset(16, 442),
  })
  travada:Show()
  -- Mini transparente (50%): o fundo some pela metade, segue clicável.
  local transparente = Window:AddMini("MiniTransparente", {
    Title = "Transparente", Default = true, Transparency = 0.5,
    Position = UDim2.fromOffset(16, 506),
  })
  transparente:Show()
  -- Mini colorida, com raio de canto próprio (20px).
  local colorida = Window:AddMini("MiniColorida", {
    Title = "Colorida", Default = false, Color = Color3.fromRGB(90, 200, 160),
    CornerRadius = 20, Position = UDim2.fromOffset(16, 570),
  })
  colorida:Show()
  -- Mini com estados: cada clique avança Baixo -> Médio -> Alto.
  local estados = Window:AddMini("MiniEstados", {
    Title = "Nível", Shape = "square", Size = 65, Default = "Baixo",
    Position = UDim2.fromOffset(16, 634),
    States = {
      { Value = "Baixo", Color = Color3.fromRGB(70, 56, 106) },
      { Value = "Médio", Color = Color3.fromRGB(63, 73, 122) },
      { Value = "Alto", Color = Color3.fromRGB(43, 88, 105) },
    },
  })
  estados:Show()
  -- Mini invisível: some visualmente, mas segue clicável e arrastável.
  -- O controle da aba revela ela (SetInvisible).
  local invisivel = Window:AddMini("MiniInvisivel", {
    Title = "Invisível", Default = false, Invisible = true,
    Position = UDim2.fromOffset(16, 715),
  })
  invisivel:Show()
  -- Mini grande (painel): cabeçalho com título + botão grande.
  local painelGrande = Window:AddMini("MiniPainel", {
    Title = "Painel grande", Shape = "panel", Size = 64,
    Action = true, ActionText = "ACIONAR",
    Position = UDim2.fromOffset(960, 240),
    Callback = function() ExodusUi:Notify({ Channel = "toast", Content = "Painel grande acionado" }) end,
  })
  painelGrande:Show()

  local Variantes = Minis:AddSection("Variantes")
  Variantes:AddLabel({ Text = "Cada mini abaixo já está visível na tela, nas bordas, fora do painel." })
  Variantes:AddLabel({ Text = "As minis da aba Teste (Painel, Pílula, Manual, Seletor, Círculo e Configurada) continuam lá." })
  local function miniToggle(id, title, mini)
    Variantes:AddToggle(id, {
      Title = title, Default = true,
      Callback = function(value) if value then mini:Show() else mini:Hide() end end,
    })
  end
  miniToggle("ShowMiniComum", "Mini comum (quadrada)", comum)
  miniToggle("ShowMiniQuadrada", "Mini quadrada grande", quadrada)
  miniToggle("ShowMiniCirculo", "Mini círculo", circulo)
  miniToggle("ShowMiniPilula", "Mini pílula", pilula)
  miniToggle("ShowMiniIcone", "Mini só com ícone", icone)
  miniToggle("ShowMiniTransparente", "Mini transparente", transparente)
  miniToggle("ShowMiniColorida", "Mini colorida", colorida)
  miniToggle("ShowMiniEstados", "Mini com estados", estados)
  miniToggle("ShowMiniPainel", "Mini grande (painel)", painelGrande)
  Variantes:AddToggle("MiniInvisivelToggle", {
    Title = "Mini invisível", Default = true,
    Description = "Ligada, a mini some da tela mas segue clicável.",
    Callback = function(value) invisivel:SetInvisible(value) end,
  })
  Variantes:AddToggle("MiniTravadaToggle", {
    Title = "Mini travada", Default = true,
    Description = "Ligada, a mini não pode ser arrastada.",
    Callback = function(value) travada:SetLocked(value) end,
  })
  -- Troca de forma em runtime: a mini comum vira pílula e volta.
  Variantes:AddButton({
    Title = "Comum: virar pílula/quadrado",
    Description = "Troca a forma da mini comum em runtime (SetShape).",
    Callback = function()
      if comum:GetShape() == "pill" then comum:SetShape("square") else comum:SetShape("pill") end
    end,
  })
end

mount(false)
