-- LocalScript em examples, com dist/main como ModuleScript, ou loadstring.
-- loadLibrary executa a library do zero: o Reiniciar usa ela para o
-- reload de verdade (destroi a instancia e carrega outra).
local function loadLibrary()
  if script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("dist") then
    return require(script.Parent.Parent.dist.main)
  end
  return loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
  ))()
end

local ExodusUi = loadLibrary()
local runtime = ExodusUi.new()

local profiles = {}
runtime:SetStorage({
  Save = function(_, folder, name, json)
    profiles[folder .. "/" .. name] = json
    return true
  end,
  Load = function(_, folder, name) return profiles[folder .. "/" .. name] end,
})

local function build(Window, ExodusUi)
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
  local parent = Controles:AddToggle("AutoSync", {
    Title = "Sincronização automática",
    Description = "Sincroniza as preferências do painel de demonstração.",
    Default = false,
    Callback = log("AutoSync"),
  })
  local children = parent:AddChildren()
  children:AddToggle("Nested", { Title = "Registrar alterações" })
  children:AddNumber("Interval", { Title = "Intervalo", Min = 0, Max = 30 })
  parent:AddInline():AddColorpicker("InlineColor", {
    Title = "Cor do modo", Default = Color3.fromRGB(167, 183, 243),
  })
  Controles:AddCheckbox("Enabled", { Title = "Habilitado", Default = true, Callback = log("Enabled") })
  Controles:AddStepper("Amount", {
    Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2, Callback = log("Amount"),
  })
  Controles:AddSlider("Volume", {
    Title = "Volume", Default = 16, Min = 0, Max = 100, Step = 1,
    Suffix = "%", Callback = log("Volume"),
  })
  Controles:AddInput("DisplayName", {
    Title = "Nome do jogador", Default = "", Placeholder = "Digite um nome…",
    Callback = log("DisplayName"),
  })
  Controles:AddNumber("Delay", {
    Title = "Delay", Default = 0.5, Min = 0, Max = 5, Step = 0.1, Callback = log("Delay"),
  })
  Controles:AddDropdown("Destination", {
    Title = "Visualização", Values = { "Perto", "Longe", "Detalhes" }, Default = "Perto",
    Callback = log("Destination"),
  })
  Controles:AddDropdown("Modes", {
    Title = "Modos (multi)", Values = { "Som", "Imagem", "Detalhes", "Atalhos" },
    Default = { "Som" }, Multi = true, Callback = log("Modes"),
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
  Visual:AddDisplay({ Title = "Catálogo", Content = "Ícone com a cor do tema", Icon = "exodus.image" })
  Visual:AddAlert({ Title = "Info", Content = "Isto é um Alert do tipo info.", Type = "info" })
  Visual:AddAlert({ Title = "Aviso", Content = "Isto é um Alert do tipo warn.", Type = "warn" })
  Visual:AddAlert({ Title = "Erro", Content = "Isto é um Alert do tipo error.", Type = "error" })
  Visual:AddDivider()
  Visual:AddImage({ Title = "Logo padrão", Image = "exodus.logo", Size = UDim2.fromOffset(120, 72) })
  Visual:AddImage({ Title = "Atlas animado", Image = "exodus.activity", Size = UDim2.fromOffset(52, 52) })
  Visual:AddImage({ Title = "Frame estático", Image = "exodus.activity", Animate = false, Size = UDim2.fromOffset(40, 40) })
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
          { Icon = "exodus.information", Style = "primary", KeepOpen = true, Callback = function(dialog)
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
    Title = "Modo", Shape = "pill", Bind = "AutoSync",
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
    Title = "Modo", Shape = "square",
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
  Linha:AddButton({
    Title = "Abrir controles nativos",
    Callback = function()
      Window:Dialog({
        Title = "Controles nativos", Content = "Use M ou feche o diálogo para soltar o cursor.",
        RenderBody = function(body, scope)
          local cursor = ExodusUi.Native.createMouseLock({ Key = Enum.KeyCode.M })
          scope:add(cursor)
          scope:add(ExodusUi.Native.createAbilityButton(body, {
            Title = "Fixar cursor", Callback = function(active) cursor:SetEnabled(active) end,
          }))
        end,
      })
    end,
  })
  Window:AddFooterButton({
    Id = "preferences", Title = "Preferências", Icon = "exodus.settings",
    Callback = function() Window:GetPage("Config"):Select() end,
  })
  Window:AddFooterButton({
    Id = "confirmation", Title = "Confirmar", Icon = "exodus.check",
    Callback = function()
      Window:Confirm({
        Title = "Aplicar preferências?", Content = "Esta ação atualiza a mensagem de status desta demonstração.",
        Accept = "Aplicar", Callback = function() ExodusUi.Options.Status:SetValue("Preferências aplicadas") end,
      })
    end,
  })

  -- Acesso por Options (teste de leitura/escrita por script)
  ExodusUi.Options.AutoSync:OnChanged(function(value) print("[ExodusUi] Options.AutoSync:", value) end)
  ExodusUi.Options.Volume:SetValue(32)
  print("[ExodusUi] Volume agora:", ExodusUi.Options.Volume:GetValue())

  --------------------------------------------------------------------------------
  -- Universal: página padrão do jogo
  --------------------------------------------------------------------------------
  local Universal = Window:AddTab({ Title = "Universal", Description = "Preferências gerais", Icon = "exodus.globe" })
  local Uni = Universal:AddSection("Universal")
  Uni:AddToggle("Preview", { Title = "Preview", Default = false, Callback = log("Preview") })
  Uni:AddSlider("PreviewSpeed", { Title = "Velocidade da prévia", Default = 50, Min = 0, Max = 200, Callback = log("PreviewSpeed") })
  Uni:AddKeybind("PreviewKey", { Title = "Atalho da prévia", Default = Enum.KeyCode.E, Mode = "Toggle" })
  Uni:AddButton({
    Title = "Restaurar valores",
    Callback = function()
      ExodusUi.Options.Preview:SetValue(false)
      ExodusUi.Options.PreviewSpeed:SetValue(50)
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
    Description = "Guarda os valores no provedor em memória da demonstração.",
    Callback = function()
      ExodusUi:Notify({ Channel = "toast", Content = ExodusUi:SaveConfig("teste") and "Config salva" or "Gravação indisponível" })
    end,
  })
  Cfg:AddButton({
    Title = "Carregar config",
    Description = "Restaura os valores guardados neste cliente.",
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
    Callback = function()
      ExodusUi:SetTheme("Exodus")
      ExodusUi:Notify({ Channel = "toast", Content = "Tema Exodus" })
    end,
  })

  --------------------------------------------------------------------------------
  -- Info: sobre a UI
  --------------------------------------------------------------------------------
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
  local note
  local updateCount = 0
  Sobre:AddButton({ Title = "Adicionar informação", Callback = function()
    if not note then
      note = Sobre:AddDisplay({ Title = "Sessão", Content = "Informação adicionada", Icon = "exodus.information" })
      Info:SetDescription("Página de informações atualizável")
    else
      updateCount += 1
      note:SetValue("Atualização " .. updateCount)
      note:SetIcon("exodus.check")
    end
  end })
  Sobre:AddButton({ Title = "Remover informação", Callback = function()
    if note then
      note:Destroy()
      note = nil
    end
  end })

  local last = Teste:AddSection({ Title = "Fim da página", Collapsible = true })
  local branch = last:AddToggle("LayoutProbe", { Title = "Grupo aninhado perto do fim" })
  local dynamic = branch:AddChildren()
  local nested = dynamic:AddToggle("LayoutNested", { Title = "Mais opções" })
  nested:AddChildren({ Expanded = true }):AddParagraph({
    Title = "Conteúdo longo", Content = string.rep("O layout acompanha a largura e a altura do conteúdo. ", 6),
  })
  local item
  last:AddButton({ Title = "Inserir ou remover o último item", Callback = function()
    if item then
      item:Destroy()
      item = nil
    else
      item = dynamic:AddRate("DynamicRating", { Title = "Avaliação dinâmica", Max = 20, Default = 12 })
      branch:SetExpanded(true)
    end
  end })
  last:AddButton({ Title = "Alternar largura do painel", Callback = function()
    local narrow = Window.Instance.Size.X.Offset < 470
    Window:SetSize(UDim2.fromOffset(narrow and 640 or 370, 520))
  end })
end

runtime:CreateWindow({
  Title = "Exodus",
  SubTitle = "Catálogo de componentes",
  Size = UDim2.fromOffset(640, 530),
  Build = build,
})
