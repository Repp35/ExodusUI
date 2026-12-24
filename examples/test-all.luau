--!strict
--!optimize 2
-- [[ test all ]]

local http = game:GetService("HttpService")

-- latest ref
local function latestRef()
  local url = "https://api.github.com/repos/Repp35/ExodusUI/commits/main?t=" .. DateTime.now().UnixTimestampMillis
  local sha = http:JSONDecode(game:HttpGet(url)).sha
  assert(type(sha) == "string" and #sha == 40 and sha:match("^%x+$"), "ExodusUI: commit inválido")
  return sha
end
local function fetch(ref, path)
  local source = game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUI/" .. ref .. "/" .. path)
  return assert(loadstring(source, "@" .. path))
end
local ref = ...
local localBuild = not ref and script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("dist")

-- load library
local function loadLibrary()
  if localBuild then return require(localBuild.main) end
  if type(ref) ~= "string" or #ref ~= 40 or not ref:match("^%x+$") then ref = latestRef() end
  return fetch(ref, "dist/main.luau")()
end
local ExodusUi = loadLibrary()

-- mount
local function mount()
  local function reloadScript()
    if localBuild then
      ExodusUi = loadLibrary()
      return mount()
    end
    local latest = latestRef()
    return fetch(latest, "examples/test-all.luau")(latest)
  end
  local Window = ExodusUi:CreateWindow({
    Title = "Exodus",
    SubTitle = "Galeria de componentes",
    OnRestart = reloadScript,
    NavLimit = 12,
  })
  local function tab(title, icon, description) return Window:AddTab({ Title = title, Icon = "exodus." .. icon, Description = description }) end
  local function bubble(text) ExodusUi:Notify({ Channel = "bubble", Content = text, Duration = 2 }) end

  -- Controles básicos e entrada de dados
  local controls = tab("Controles", "catalog.sliders-horizontal", "Interruptores, valores e atalhos")
  local switches = controls:AddSection("Preferências")
  local parent = switches:AddToggle({
    Id = "Highlights",
    Title = "Destaques",
    Description = "Abra a seta para ajustar os detalhes.",
  })
  local children = parent:AddChildren()
  children:AddToggle("Nested", { Title = "Mostrar legenda" })
  children:AddNumber("Interval", { Title = "Intervalo", Min = 0, Max = 30, Default = 5 })
  parent:AddInline():AddColorpicker("InlineColor", { Title = "Cor do destaque", Default = Color3.fromRGB(167, 183, 243) })
  switches:AddCheckbox("Enabled", { Title = "Lembrar preferência", Default = true })
  switches:AddToggle("Compact", { Title = "Modo compacto", Default = true })
  local values = controls:AddSection("Valores")
  values:AddSlider({ Title = "Volume", Default = 32, Min = 0, Max = 100, Suffix = "%" })
  values:AddStepper("Amount", { Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2 })
  values:AddNumber("Delay", { Title = "Atraso em segundos", Default = 0.5, Min = 0, Max = 5, Step = 0.1 })
  values:AddSlider("Balance", { Title = "Balanço", Default = 0, Min = -1, Max = 1, Step = 0.05 })
  local fields = controls:AddSection("Entrada de texto")
  fields:AddInput("PlayerName", { Title = "Nome", Placeholder = "Digite um nome…" })
  fields:AddInput("ShortCode", {
    Title = "Código",
    Description = "Até oito letras ou números.",
    Placeholder = "Ex. EX24",
    Validate = function(value) return #value <= 8 and value:match("^%w*$") ~= nil end,
  })
  local shortcuts = controls:AddSection("Atalhos e cores")
  shortcuts:AddColorpicker("Tint", {
    Title = "Cor",
    Default = Color3.fromRGB(143, 113, 247),
    Transparency = 0,
  })
  shortcuts:AddKeybind("Shortcut", {
    Title = "Atalho",
    Default = Enum.KeyCode.F,
    Mode = "Toggle",
    Callback = function(active) ExodusUi.Options.Status:SetValue(active and "ON" or "OFF") end,
  })
  shortcuts:AddReadout("Status", { Title = "Status", Default = "Pronto" })
  shortcuts:AddKeybind("HoldKey", {
    Title = "Manter pressionado",
    Default = Enum.KeyCode.H,
    Mode = "Hold",
    Callback = function(active) ExodusUi.Options.Status:SetValue(active and "Pressionado" or "Solto") end,
  })
  shortcuts:AddColorpicker("GlassTint", { Title = "Cor translúcida", Default = Color3.fromRGB(134, 214, 202), Transparency = 0.5 })
  local choices = tab("Seleção", "catalog.mouse", "Listas, opções exclusivas e avaliações")
  local lists = choices:AddSection("Listas suspensas")
  lists:AddDropdown("Target", { Title = "Distância", Values = { "Perto", "Médio", "Longe" }, Default = "Perto" })
  lists:AddDropdown("Modes", { Title = "Categorias", Values = { "Arte", "Foto", "Vídeo", "Evento" }, Multi = true, Default = { "Arte" } })
  lists:AddDropdown("Language", {
    Title = "Idioma",
    Searchable = true,
    Values = { "Português", "Inglês", "Espanhol", "Francês" },
    Default = "Português",
    DisabledValues = { "Francês" },
  })
  lists:AddDropdown("Tags", {
    Title = "Tags com busca",
    Multi = true,
    Searchable = true,
    Values = { "Novo", "Favorito", "Recente", "Privado" },
    DisabledValues = { "Privado" },
    Default = { "Novo", "Recente" },
  })
  local segments = choices:AddSection("Segmentos")
  segments:AddSegmented("Team", {
    Title = "Time",
    Values = { "Azul", "Vermelho", "Neutro" },
    Default = "Neutro",
  })
  local triggerMode = segments:AddSegmented("TriggerMode", {
    Title = "Ativação",
    Values = { "Hold", "Toggle" },
    Default = "Hold",
  })
  segments:AddSegmented("TriggerMode3", {
    Title = "Ativação com modo extra",
    Values = { "Hold", "Toggle", "Auto" },
    Default = "Hold",
  })
  segments:AddSegmented("ModeLabels", {
    Title = "Modo (rótulos e cores)",
    Values = { "A", "B", "C" },
    Labels = { A = "Alpha", B = "Beta", C = "Gama" },
    Colors = {
      A = Color3.fromRGB(90, 140, 255),
      B = Color3.fromRGB(140, 90, 255),
      C = Color3.fromRGB(90, 200, 160),
    },
    Default = "A",
  })
  segments:AddSegmented("Quality", { Title = "Qualidade", Values = { "Baixa", "Média", "Alta", "Máxima" }, Default = "Alta" })
  local exclusive = choices:AddSection("Escolha única")
  exclusive:AddRadio("Alignment", { Title = "Alinhamento", Values = { "Esquerda", "Centro", "Direita" }, Default = "Centro" })
  local ratings = choices:AddSection("Avaliações")
  ratings:AddRate("Rating", { Title = "Avaliação", Default = 4, Max = 5 })
  ratings:AddRate("BigRating", { Title = "Avaliação longa", Default = 7, Max = 12 })
  ratings:AddRate("EmptyRating", { Title = "Sem avaliação", Default = 0, Max = 5 })
  local layout = tab("Estrutura", "catalog.layers", "Filhos, linhas, pares e grupos")
  local nesting = layout:AddSection("Hierarquia")
  local tree = nesting:AddToggle("Tree", { Title = "Lista expansível", Description = "Compare a abertura de listas curtas e longas." })
  local branch = tree:AddChildren({ Expanded = true })
  branch:AddCheckbox("TreeLabel", { Title = "Exibir rótulos", Default = true })
  local level = branch:AddToggle("TreeLevel", { Title = "Segundo nível" })
  level:AddChildren():AddSlider("TreeOpacity", { Title = "Opacidade", Default = 80, Suffix = "%" })
  tree:AddChildren({ AlwaysVisible = true }):AddReadout("Pinned", { Title = "Linha fixa", Default = "Sempre visível" })
  local long = nesting:AddToggle("LongTree", { Title = "Lista longa", Description = "Doze filhos recolhíveis" }):AddChildren()
  for i = 1, 12 do
    long:AddToggle("Layer" .. i, { Title = "Camada " .. i, Default = i % 2 == 0 })
  end
  local access = layout:AddSection("Bloqueio e vínculos")
  local locked = access:AddToggle("LockedFeature", { Title = "Opção bloqueada", Locked = true })
  locked:AddChildren():AddToggle("UnlockedChild", { Title = "Herda o bloqueio" })
  locked:AddChildren({ AlwaysVisible = true, Parents = { triggerMode } }):AddReadout("SharedChild", { Title = "Filho compartilhado", Default = "Visível" })
  local line = layout:AddSection("Controles na mesma linha")
  local row = line:AddRow()
  row:AddToggle("RowA", { Title = "Imagem", Default = true })
  row:AddToggle("RowB", { Title = "Texto", Default = false })
  local pairsSection = layout:AddSection("Pares com borda única")
  local pair1 = pairsSection:AddPair()
  pair1.Left:AddRate("PairRating", { Title = "Avaliação", Default = 4, Max = 5 })
  pair1.Right:AddToggle("PairActive", { Title = "Ativo", Default = true })
  local pair2 = pairsSection:AddPair()
  pair2.Left:AddToggle("PairMode", { Title = "Modo", Default = false })
  pair2.Right:AddButton({ Title = "Executar", Callback = function() bubble(ExodusUi.Options.PairMode.Value and "Modo ativo" or "Modo inativo") end })
  local pair3 = pairsSection:AddPair()
  pair3.Left:AddButton({ Title = "Aplicar", Callback = function() bubble("Time " .. ExodusUi.Options.PairTeam.Value) end })
  pair3.Right:AddSegmented("PairTeam", { Title = "Time", Values = { "Azul", "Vermelho" }, Default = "Azul" })
  local pair4 = pairsSection:AddPair()
  pair4.Left:AddToggle("PairSwitch", { Title = "Liga", Default = true })
  pair4.Right:AddRate("PairStars", { Title = "Nota", Default = 3, Max = 5 })
  local grupo = layout:AddGroup({ Title = "Grupo recolhido", Collapsible = true, Collapsed = true })
  grupo:AddSlider("Precision", { Title = "Precisão", Default = 50, Min = 0, Max = 100 })
  layout:AddGroup({ Title = "Grupo fixo" }):AddCheckbox("GroupCheck", { Title = "Exibir detalhes" })
  layout:AddGroup({ Title = "Grupo aberto", Collapsible = true }):AddToggle("GroupToggle", { Title = "Exibir resumo" })
  local dynamic = layout:AddSection("Controles dinâmicos")
  local added = {}
  dynamic:AddButton({ Title = "Adicionar opção", Icon = "exodus.check", Callback = function()
    local index = #added + 1
    added[index] = dynamic:AddToggle("Dynamic" .. index, { Title = "Opção " .. index, IgnoreConfig = true })
  end })
  dynamic:AddButton("Remover última opção", function()
    local item = table.remove(added)
    if item then
      item:Destroy()
    else
      bubble("Nenhuma opção criada")
    end
  end)
  dynamic:AddToggle(
    "ShowRating",
    { Title = "Exibir avaliação na aba Seleção", Default = true, Callback = function(value) ExodusUi.Options.Rating:SetVisible(value) end }
  )
  local disabled = dynamic:AddButton({ Title = "Ação desativada", Callback = function() bubble("Ação liberada") end })
  disabled:SetEnabled(false)
  dynamic:AddCheckbox("AllowAction", {
    Title = "Habilitar ação",
    Callback = function(v)
      disabled:SetEnabled(v)
      disabled:SetTitle(v and "Ação disponível" or "Ação desativada")
    end,
  })
  local pages = layout:AddSubTab({ Title = "Páginas", Icon = "exodus.document" })
  pages:SetTitle("Páginas")
  pages:AddPage({ Title = "Antes", Position = "Before" }):AddLabel("Esta página vem antes do conteúdo principal.")
  pages:AddLabel("Conteúdo principal")
  local after = pages:AddPage({ Title = "Depois", Position = "After" })
  after:AddDisplay({ Title = "Posição", Content = "Após o conteúdo principal" })
  after:AddSubPage("Página interna"):AddLabel("Página aninhada")
  local data = tab("Dados", "catalog.chart", "Indicadores e valores em tempo real")
  local display = data:AddSection("Progresso")
  local progress = display:AddProgressBar("Progress", { Title = "Conclusão", Default = 70, Min = 0, Max = 100 })
  display:AddSlider("ProgressInput", { Title = "Ajustar progresso", Default = 70, Suffix = "%", Callback = function(v) progress:SetValue(v) end })
  local graph = display:AddChart(
    "History",
    { Title = "Últimas amostras", Samples = 12, Height = 88, Min = 0, Max = 100, Default = { 15, 37, 28, 55, 74, 39, 62, 46, 82, 94, 53, 70 } }
  )
  display:AddButton({ Title = "Registrar valor atual", Icon = "exodus.catalog.chart", Callback = function() graph:Push(progress.Value) end })
  display:AddReadout("ValorLongo", { Title = "Caminho", Default = "Exodus / Galeria / Dados / Histórico / Amostras recentes" })
  local rates = data:AddSection("Taxas")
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
  local live = data:AddSection("Filtro ao digitar")
  local results
  live:AddInput("Search", {
    Title = "Filtrar",
    Live = true,
    Placeholder = "Digite volume ou quantidade…",
    Callback = function(query)
      if results then results:SetFilter(query) end
    end,
  })
  results = data:AddSection("Resultados")
  for _, id in ipairs({ "Volume", "Amount", "Delay" }) do
    local source = ExodusUi.Options[id]
    local name = ({ Volume = "Volume", Amount = "Quantidade", Delay = "Atraso" })[id]
    local result = results:AddReadout("Result" .. id, { Title = name, Default = tostring(source.Value) })
    source:OnChanged(function(value) result:SetValue(tostring(value)) end)
  end
  data:AddButton("Restaurar valores", function()
    for _, id in ipairs({ "Volume", "Amount", "Delay", "ProgressInput" }) do
      ExodusUi.Options[id]:Reset()
    end
    bubble("Valores restaurados")
  end)
  local media = tab("Mídia", "catalog.image", "Texto, imagens, vídeo e objetos 3D")
  local text = media:AddSection("Tipografia")
  text:AddLabel("Exemplo de texto simples")
  text:AddParagraph({ Title = "Parágrafo", Content = "Redimensione a janela para testar a quebra de linha e o alinhamento em telas estreitas." })
  text:AddDivider()
  text:AddDisplay({ Title = "Camadas", Content = "Com ícone", Icon = "exodus.catalog.layers" })
  text:AddDisplay({ Title = "Documento", Content = "Sem ícone" })
  text:AddSpacer({ Height = 12 })
  text:AddImage({ Title = "Marca", Image = "exodus.logo", Size = UDim2.fromOffset(72, 72) })
  local preview = media:AddSection("Prévia 3D")
  local part = Instance.new("Part")
  part.Anchored = true
  part.Color = Color3.fromRGB(152, 124, 252)
  part.Orientation = Vector3.new(22, 36, 0)
  local object = preview:AddViewport("Preview3D", { Title = "Objeto", Default = part, Height = 150 })
  preview:AddColorpicker("ObjectColor", {
    Title = "Cor do objeto",
    Default = part.Color,
    Callback = function(color)
      local model = object.Viewport:FindFirstChildOfClass("Part")
      if model then model.Color = color end
    end,
  })
  part:Destroy()
  local video = media:AddSection("Vídeo")
  local player = video:AddVideo("Player", { Title = "Prévia", Default = "", Height = 148, Playing = false, Volume = 0, Looped = false })
  video:AddInput("ClipId", {
    Title = "ID do vídeo",
    Description = "Use um vídeo permitido na experiência.",
    Placeholder = "ID numérico",
    IgnoreConfig = true,
    Validate = function(v) return v == "" or v:match("^%d+$") ~= nil end,
    Callback = function(v) player:SetValue(v == "" and "" or "rbxassetid://" .. v) end,
  })
  video:AddToggle("Play", { Title = "Reproduzir", IgnoreConfig = true, Callback = function(v) player.Video.Playing = v end })
  video:AddToggle("Loop", { Title = "Repetir", Callback = function(v) player.Video.Looped = v end })
  video:AddSlider("Sound", { Title = "Volume", Default = 0, Suffix = "%", Callback = function(v) player.Video.Volume = v / 100 end })
  local custom = media:AddSection("Componentes personalizados")
  local sample = Instance.new("TextLabel")
  sample.Text = "Texto de uma instância clonada"
  sample.BackgroundTransparency = 1
  sample.TextColor3 = ExodusUi:GetTheme().Text
  sample.Size = UDim2.fromScale(1, 1)
  custom:AddPassthrough("Clone", { Title = "Instância", Instance = sample, Height = 36 })
  sample:Destroy()
  local function swatch(api)
    local color = Instance.new("Frame")
    color.BorderSizePixel = 0
    color.Size = UDim2.fromScale(1, 1)
    color.Parent = api.Body
    return function(value, theme) color.BackgroundColor3 = value or theme.Accent end
  end
  ExodusUi:RegisterComponent("ThemeSample", swatch)
  custom:AddCustom("Registered", { Title = "Cor do tema", Type = "ThemeSample", Height = 30, IgnoreConfig = true })
  local localSample =
    custom:AddCustom("Local", { Title = "Cor personalizada", Build = swatch, Height = 30, Default = ExodusUi.Options.Tint.Value, IgnoreConfig = true })
  ExodusUi.Options.Tint:OnChanged(function(color) localSample:SetValue(color) end)
  local feedback = tab("Avisos", "catalog.bell-outline", "Notificações, alertas e diálogos")
  local messages = feedback:AddSection("Posição e estilo")
  for _, item in ipairs({
    { "Notificar", "toast", "info", "Canto inferior direito" },
    { "Bolha inferior central", "bubble", "success", "Alterações salvas" },
    { "Faixa superior", "banner", "warning", "Atualização disponível" },
    { "Canto esquerdo", "left", "error", "Falha na sincronização" },
    { "Cartão com ícone", "corner", "success", "Toque para confirmar" },
  }) do
    messages:AddButton({
      Title = item[1],
      Description = item[4],
      Callback = function()
        ExodusUi:Notify({
          Channel = item[2],
          Type = item[3],
          Content = item[4],
          Duration = item[2] == "corner" and 0 or 3,
          Icon = item[2] == "corner" and "exodus.check" or nil,
          Callback = item[2] == "corner" and function() bubble("Confirmado") end or nil,
        })
      end,
    })
  end
  local alerts = feedback:AddSection("Alertas na página")
  alerts:AddAlert({ Title = "Informação", Content = "Seu perfil está atualizado.", Type = "info" })
  alerts:AddAlert({ Title = "Atenção", Content = "Há alterações pendentes.", Type = "warn" })
  alerts:AddAlert({ Title = "Erro", Content = "Não foi possível salvar.", Type = "error" })
  local dialogs = feedback:AddSection("Diálogos")
  dialogs:AddButton({
    Title = "Diálogo simples",
    Description = "Confirmação com dois botões.",
    Callback = function()
      Window:Dialog({
        Title = "Exodus",
        Content = "Deseja confirmar a ação?",
        Buttons = {
          { Title = "OK", Callback = function() bubble("Ação confirmada") end },
          { Title = "Cancelar", Callback = function() bubble("Ação cancelada") end },
        },
      })
    end,
  })
  dialogs:AddButton({
    Title = "Diálogo com controles",
    Description = "Controles da página em um diálogo com rolagem.",
    Callback = function()
      Window:Dialog({
        Title = "Preferências de teste",
        Content = "Os controles têm ID enquanto o diálogo está aberto.",
        ContentColor = Color3.fromRGB(208, 223, 252),
        Width = 440,
        Height = 380,
        Buttons = {
          {
            Icon = "exodus.document",
            Style = "primary",
            KeepOpen = true,
            Callback = function(dialog)
              local value = ExodusUi.Options.ModalSize:GetValue()
              dialog:SetText("Valor atual: " .. value)
            end,
          },
          { Icon = "exodus.close", Style = "secondary" },
          {
            Icon = "exodus.minimize",
            Style = "danger",
            KeepOpen = true,
            Callback = function() ExodusUi.Options.ModalSize:SetValue(0) end,
          },
          { Icon = "exodus.check", Style = "secondary" },
        },
        Build = function(dialog)
          local options = dialog:AddSection("Aparência")
          options:AddSlider("ModalSize", { Title = "Tamanho", Default = 48 })
          options:AddInput("ModalTitle", {
            Title = "Título",
            Placeholder = "Digite um título",
            Callback = function(value) dialog:SetTitle(value ~= "" and value or "Preferências de teste") end,
          })
          options:AddColorpicker("ModalColor", {
            Title = "Cor do texto",
            Default = Color3.fromRGB(233, 240, 255),
            Callback = function(color) dialog:SetTextColor(color) end,
          })
          local group = dialog:AddGroup({ Title = "Detalhes", Collapsible = true })
          group:AddCheckbox("ModalDetails", { Title = "Mostrar detalhes", Default = true })
          group:AddParagraph({ Title = "Rolagem", Content = "Role para alcançar o fim do conteúdo." })
          dialog:AddButton({
            Title = "Confirmar",
            Icon = "exodus.check",
            Style = "primary",
            Validate = function() return ExodusUi.Options.ModalSize.Value > 0 end,
            Callback = function() bubble("Preferências aplicadas") end,
          })
          dialog:AddButton({ Title = "Fechar" })
        end,
      })
    end,
  })
  local Minis = tab("Minis", "catalog.monitor", "Ative cada exemplo para testar na tela")
  local variants = Minis:AddSection("Formatos e estilos")
  local extras = Minis:AddSection("Ações e vínculos")
  Window:AddMini("Quick", {
    Title = "Habilitado",
    Shape = "panel",
    Bind = "Enabled",
    Config = extras,
  })
  local pill = Window:AddMini("Pill", {
    Config = extras,
    Title = "Modo",
    Shape = "pill",
    Bind = "Highlights",
    OnDragEnd = function(position) print("[ExodusUi] Pill arrastada para", position) end,
  })
  pill:SetPosition(UDim2.fromOffset(16, 130))
  pill:SetText("Modo")
  Window:AddMini("Manual", {
    Config = extras,
    Title = "Painel manual",
    Action = true,
    ActionText = "ACIONAR",
    Position = UDim2.new(1, -210, 0, 120),
    OnPress = function() ExodusUi.Options.Status:SetValue("Pressionado") end,
    OnRelease = function() ExodusUi.Options.Status:SetValue("Solto") end,
    Callback = function() ExodusUi:Notify({ Content = "Ação manual", Channel = "toast" }) end,
  })
  Window:AddMini("Modes", {
    Config = extras,
    Title = "Modo",
    Shape = "square",
    Size = 65,
    Default = "Hold",
    Position = UDim2.fromOffset(16, 210),
    States = {
      { Value = "Hold", Color = Color3.fromRGB(70, 56, 106) },
      { Value = "Toggle", Color = Color3.fromRGB(63, 73, 122) },
      { Value = "Auto", Color = Color3.fromRGB(43, 88, 105) },
    },
  })
  Window:AddMini("Circle", {
    Config = extras,
    Title = "Círculo",
    Shape = "circle",
    Size = 56,
    Default = false,
    Position = UDim2.fromOffset(16, 290),
  })
  local miniIndex = 0
  local function mini(id, title, shape, options)
    local column, row = math.floor(miniIndex / 4), miniIndex % 4
    miniIndex += 1
    options = options or {}
    options.Config, options.Title, options.Shape = variants, title, shape
    options.Visible = false
    options.Position = UDim2.fromOffset(16 + column * 180, 84 + row * 84)
    return Window:AddMini(id, options)
  end
  local common = mini("MiniComum", "Padrão", "square", {
    AlwaysVisible = true,
    BuildSettings = function(children, target)
      children:AddInput("MiniCaption", { Title = "Rótulo", Default = "Padrão", Callback = function(value) target:SetText(value) end })
    end,
  })
  mini("MiniQuadrada", "Quadrada", "square", { Size = 64, Default = true })
  mini("MiniCirculo", "Círculo", "circle", { Size = 56 })
  mini("MiniPilula", "Pílula", "pill", { Default = true })
  mini("MiniIcone", "Com ícone", "square", { Icon = "exodus.home" })
  mini("MiniTransparente", "Translúcida", "pill", { Transparency = 0.5 })
  mini("MiniColorida", "Cor personalizada", "panel", { Color = Color3.fromRGB(90, 200, 160), CornerRadius = 20 })
  mini("MiniEstados", "Nível", "square", { Size = 65, States = { { Value = "Baixo" }, { Value = "Médio" }, { Value = "Alto" } } })
  mini("MiniPainel", "Painel de ação", "panel", { Size = 64, Action = true, ActionText = "TESTAR", Callback = function() bubble("Painel acionado") end })
  variants:AddButton("Alternar formato da mini padrão", function()
    common:SetShape(common:GetShape() == "pill" and "square" or "pill")
    common:Show()
  end)
  extras:AddButton("Ocultar todas as minis", function()
    for _, item in pairs(Window.Minis) do
      item:Hide()
    end
  end)
  -- Register before building Config so its dropdown includes every example.
  ExodusUi:CreateTheme("Papel", { Base = Color3.fromRGB(246, 244, 238) })
  ExodusUi:CreateTheme("Roxo", {
    Base = Color3.fromRGB(25, 17, 38),
    Variation = Color3.fromRGB(180, 120, 255),
    Contrast = Color3.fromRGB(246, 239, 255),
  })
  local ConfigTab = Window:AddConfigTab({ FileName = "teste", Minis = true, SectionTitle = "Salvar e restaurar" })
  local themes = ConfigTab:AddSection("Temas personalizados")
  local themePicker = ExodusUi:GetOption("Config.Theme")
  local function selectTheme(name)
    themePicker:SetValue(name)
    ExodusUi:Notify({ Channel = "toast", Content = "Tema " .. name })
  end
  themes:AddButton({
    Title = "Aplicar Papel",
    Description = "Só a cor de fundo foi definida. A biblioteca escolhe o destaque e o contraste.",
    Callback = function() selectTheme("Papel") end,
  })
  themes:AddButton({
    Title = "Aplicar Roxo",
    Description = "Usa fundo escuro, destaque lilás e contraste personalizado.",
    Callback = function() selectTheme("Roxo") end,
  })
  themes:AddButton("Voltar ao tema Exodus", function() selectTheme("Exodus") end)

  -- window actions
  local sizing = ConfigTab:AddSection("Janela")
  sizing:AddButton({
    Title = "Janela pequena",
    Description = "Usa 75% da largura e da altura iniciais.",
    Callback = function() Window:ResetSize(0.75) end,
  })
  sizing:AddButton({
    Title = "Janela normal",
    Description = "Restaura o tamanho inicial e centraliza a janela.",
    Callback = function() Window:ResetSize() end,
  })
  sizing:AddButton("Maximizar ou restaurar", function() Window:Maximize() end)
  sizing:AddButton("Alternar tela cheia", function() Window:SetFullscreen(not Window:IsFullscreen()) end)
  Window:AddInfoTab({
    Name = "Exodus UI",
    AboutTitle = "Galeria de componentes",
    About = "Use a lupa para localizar um controle. Abra as setas para comparar níveis de conteúdo e arraste o canto inferior direito para testar larguras menores.",
  })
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
end
mount()
