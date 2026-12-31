# Exodus UI — API

`ExodusUi` é a instância da biblioteca distribuída em `dist/main.luau`. Nos exemplos, `UI` também representa essa instância. Os IDs dos controles com estado são únicos por instância, inclusive entre janelas.

## Biblioteca (`ExodusUi`)

```lua
ExodusUi.Version                  -- versão da biblioteca
ExodusUi.Options                  -- { [Id] = elementHandle }

ExodusUi:CreateWindow(config)     -- -> Window
ExodusUi:CreateTheme(name, tokens) -- registra tema, não aplica
ExodusUi:SetAccent(color)         -- Color3 ou nil para restaurar a cor principal do tema atual
ExodusUi:SetTheme(name)           -- aplica um tema registrado a todas as janelas
ExodusUi:SetTheme({ Base = cor }) -- gera e aplica uma paleta diretamente
ExodusUi:GetTheme()               -- -> Theme (nome + tokens)
ExodusUi:RegisterAsset(name, image, opts) -- opts = { Recolorable = false }
ExodusUi:SetAsset(name, image, opts)      -- troca asset já registrado
ExodusUi:GetAsset(name)           -- -> { Image, Recolorable }
ExodusUi:SetLogo(image)           -- logo default de janelas novas
ExodusUi:SetFont(font)            -- fonte default de janelas novas
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true, Channel = "corner" }) -- -> Notification
ExodusUi:SaveConfig(name)         -- salva Options em <Folder>/<name>.json -> true/false
ExodusUi:LoadConfig(name)         -- carrega e aplica; sem arquivo, não faz nada -> nº de opções aplicadas
ExodusUi:GetCatalog()             -- -> cópia do catálogo de assets (181 entradas)
ExodusUi:GetThemes()              -- -> nomes dos temas registrados, ordenados
ExodusUi:GetOption(id)            -- -> handle de Options, ou nil
ExodusUi:GetWindows()             -- -> cópia da lista de janelas abertas
ExodusUi:SetConfigFolder(folder)  -- default "ExodusUi"
ExodusUi:Destroy()                -- fecha tudo, desconecta tudo, limpa Options
```

## Perfis

`SaveConfig` e `LoadConfig` trabalham com a pasta definida por `SetConfigFolder`. A pasta é compartilhada por todas as janelas da instância. Use nomes de perfil como `casa`, `audio-2` ou `perfil_1`. Não inclua o caminho nem a extensão.

| Chamada | Resultado |
| --- | --- |
| `UI:ListConfigs()` | Nomes em ordem alfabética. Requer `listfiles`. |
| `UI:DuplicateConfig(origem, destino)` | Cria uma cópia sem sobrescrever outro perfil. |
| `UI:RenameConfig(origem, destino)` | Copia, remove o original e atualiza o perfil automático. |
| `UI:DeleteConfig(nome)` | Exclui o JSON. Requer `delfile`. |
| `UI:SetAutoloadConfig(nome)` | Guarda o perfil inicial. Passe `nil` para desativar. |
| `UI:GetAutoloadConfig()` | Nome escolhido ou `nil`. |
| `UI:LoadAutoloadConfig()` | Aplica o perfil aos controles já criados. |
| `UI:ExportConfig()` e `UI:ImportConfig(json)` | Exporta os valores atuais ou aplica uma string JSON. |
| `UI:ResetConfig()` | Restaura os controles que permitem reset. |

A cor principal é independente por tema e dura até encerrar a sessão. A opção **Cor principal** fica em **Config → Aparência**. Para personalizar apenas um controle, use `Accent` na criação ou `controle:SetAccent(cor)`. Isso funciona em Toggle, Checkbox, Slider, Dropdown, Segmented, RateSelector, Rate, Keybind e ProgressBar. Use `controle:SetAccent(nil)` para voltar a seguir o tema.

```luau
ExodusUi:SetAccent(Color3.fromRGB(40, 98, 215))
local destaque = tab:AddToggle("Detalhes", { Title = "Detalhes", Accent = Color3.fromRGB(10, 152, 92) })
destaque:SetAccent(nil)
```

Use `IgnoreConfig = true` para excluir um controle da persistência. Em `AddConfigTab`, use `Profiles = false` para ocultar a gestão de perfis ou `Minis = true` para incluir os ajustes globais das minis.

## Janela (`Window`)

```luau
local janela = ExodusUi:CreateWindow("Preferências")
local som = janela:AddToggle("Som", print)
som:AddChildren({ Expanded = true }):AddSlider("Volume", { Max = 100 })
janela:AddButton("Silenciar", function() som:SetValue(false) end)
```

### Nome e logo

```lua
local janela = ExodusUi:CreateWindow({ Title = "Meu hub", Logo = true })
janela:SetLogo("rbxassetid://123") -- uma imagem para todos os temas
janela:SetLogo({
    Default = true,                 -- Ghost integrado nos demais temas
    Kawaii = "rbxassetid://456",    -- imagem própria
    ["Ghost Inc"] = "MinhaLogo",   -- asset registrado
    Claro = false,                  -- sem imagem
})
```

`Logo`, `Window:SetLogo` e `ExodusUi:SetLogo` aceitam os mesmos formatos. O último define o padrão das próximas janelas. Use `false` para ocultar a imagem mesmo quando houver um padrão global. Sem `Default`, só aparecem as imagens dos temas indicados. A opção `true` usa a arte original em Ghost Inc, a versão neutra em Claro e Escuro e a ilustração alternativa em Kawaii.

`CreateWindow()` começa sem título e sem logo. Sem imagem, o botão de reabrir mostra ☰. A janela aceita um título ou uma tabela. Para uma tela simples, use os métodos `Add*` diretamente na janela. A primeira chamada cria a aba Geral e uma seção sem título. Em uma aba, os mesmos métodos criam uma seção sem título quando necessário.

Em controles com estado, o ID também serve como título quando você omite `Title`. Passe a função diretamente como segundo argumento ou use a tabela com `Callback`. Também vale `janela:AddToggle({ Id = "Audio", Title = "Som" })`. Para manter os perfis ao renomear controles, defina IDs estáveis e únicos.

```lua
ExodusUi:CreateWindow({
    Title = "",                   -- opcional
    SubTitle = nil,
    Logo = nil,                   -- herda a configuração da biblioteca
    Font = Enum.Font.Gotham,      -- default; inválido -> Gotham
    Theme = "Ghost Inc",             -- nome ou tabela com Base, Variation e Contrast
    Size = UDim2.fromOffset(580, 460),
    TabWidth = 160,
    NavLimit = 8,                 -- botões visíveis na nav; resto rola
    FooterLimit = 4,              -- botões de baixo visíveis; resto vai pra "..."
    Animations = true,            -- false aplica o estado final sem tween
    IntroDuration = 0.4,          -- duração da entrada em segundos
    AutoScale = true,             -- ajusta a janela ao viewport; false mantém escala 1
    Acrylic = true,               -- vidro e desfoque conforme suporte do cliente
    MinimizeKey = Enum.KeyCode.LeftControl,
    Folder = "ExodusUi",          -- pasta compartilhada pela instância
    OnRestart = nil,              -- função chamada no Reiniciar; recebe a Window
    Resizable = true,             -- grip de resize no canto inferior direito
    Visible = false,               -- true abre o painel automaticamente
    LauncherShape = "square",      -- "square" (48x48), "circle" (48x48) ou "pill" (72x48)
    LauncherContent = "logo",      -- "logo" (logo do hub) ou "letter" (1ª letra do título)
    TextColor = nil,               -- Color3 opcional para os textos da janela
    TitleColor = nil,
    DescriptionColor = nil,
})

Window:AddTab({ Title, Icon, Description, Header }) -- -> Tab (botão da nav + página)
Window:SelectTab(tab | index)
Window:SetNavLimit(n)
Window:AddFooterButton({ Id, Title, Icon, Callback }) -- -> FooterButton
Window:SetFooterButtons({ {...}, {...} })         -- substitui todos os de baixo
Window:RemoveFooterButton(id)
Window:SetLogo(image)
Window:SetFont(font)
Window:SetTextColor(color, role)
Window:AddMini(id, config)      -- -> Mini
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } }) -- -> Dialog
Window:AddInfoTab(config)       -- -> Tab (página padrão Info; veja abaixo)
Window:AddConfigTab(config)     -- -> Tab (página padrão Config; veja abaixo)
Window:GetTab(title)            -- -> Tab pelo título ou Header, ou nil
Window:GetTabs()                -- -> cópia das abas da janela
Window:IsMinimized()            -- -> true quando a janela está minimizada
Window:SetTitle(t) / Window:SetSubTitle(t)  -- título e subtítulo em runtime
Window:SetSize(size)            -- redimensiona (UDim2); o fit recalcula a escala
Window:Center() / Window:ResetSize()
Window:Maximize() / Window:Restore() / Window:IsMaximized()
Window:SetFullscreen(true) / Window:IsFullscreen()
Window:Show() / Window:Hide() / Window:Toggle()
Window:Close()                    -- encerra com transição
Window:Restart()                  -- Reiniciar: destrói e chama OnRestart, se houver
Window:Destroy()                  -- sai com fade e depois desmonta (não é imediato)
```

### Janela e interação

A janela usa a base de 840 × 520 no PC e no celular. No celular, o tamanho inicial ocupa até 78% de cada dimensão da tela e os componentes recebem 24% de escala extra. Um tamanho explícito substitui esse limite inicial. Um clique duplo no título alterna entre maximizar e restaurar.

Arraste o canto inferior direito para ajustar cada eixo separadamente. Na diagonal, a largura e a altura mudam juntas. Maximizar e entrar em tela cheia preservam a escala dos controles. As abas centralizam o conteúdo com largura máxima de 440 unidades. O dropdown e a lista aberta têm a mesma largura, até 160 unidades. Use `window:ResetSize()` para restaurar a janela inicial ou `window:ResetSize(0.75)` para a versão compacta. Use `Resizable = false` para ocultar a alça. `MoveBands = true` habilita faixas para mover a janela. `SmoothDrag = false` desativa a suavização do movimento. `SetViewportMode` é um alias de `SetFullscreen`.

### Montagem, busca e atalhos

O painel inicia recolhido por padrão. O launcher e as minis marcadas como visíveis aparecem após a montagem; os estados dos controles permanecem ativos. Com `Visible = true`, o fade inicial usa `IntroDuration` e começa depois da construção dos componentes. A minimização e a reabertura têm duração própria. O painel tem prioridade sobre as minis e o lançador da janela.

- `Build = function(window) ... end` agrupa a criação dos controles. `Autoload = true` aplica o perfil ao terminar a montagem.
- Durante a montagem, a criação de controles pode ceder um quadro a cada seis chamadas ou após 3 ms de trabalho, entre chamadas.
- `EnterDelay` define a espera inicial em segundos. Use `DeferMount = true` e `window:Mount()` quando precisar aguardar dados externos.
- `window:Destroy()` fecha com animação. `UI:Destroy()` aguarda as janelas antes de liberar o estado compartilhado. `UI:Destroy(true)` encerra imediatamente.
- `AllowOffscreen` aceita `false` (retorna à tela ao soltar), `"partial"` (mantém parte da janela acessível) ou `true` (padrão da janela, das minis e do botão de reabrir). Em Aparência, “Manter interfaces na tela” ativa o retorno inclusive para minis já criadas. Uma mini com `AllowOffscreen` explícito mantém sua própria opção. Ao reabrir uma janela totalmente fora da tela, ela volta ao centro. Use `window:SetAllowOffscreen(valor)` e `window:Fit()` em runtime.
- `window:OpenSearch()` abre a pesquisa. `Search = false` remove a lupa. `window:Search("volume")` retorna itens com `Title`, `Tab`, `Handle` e `Select()`. A busca usa título, descrição, ID e `Aliases`.
- `window:BindAction(id, tecla, callback, modo)` vincula uma ação sem criar um cartão. Os modos são `Press`, `Hold` e `Toggle`. Remova com `window:UnbindAction(id)`. Aceita `Enum.KeyCode` e `Enum.UserInputType.MouseButton1`, `MouseButton2` ou `MouseButton3`.
- `tab:AddSubTab({Title = "Avançado"})` cria uma página vinculada à aba pai na barra lateral.

### Botões do rodapé

O cabeçalho oferece pesquisa, minimizar e fechar. As abas com `Header = "Config"` ou `Header = "Info"` recebem atalhos. O rodapé aceita botões do script.

```lua
Window:AddFooterButton({
    Id = "close", Title = "Close", Icon = "exodus.close",
    Callback = function() Window:Destroy() end,
})
Window:AddFooterButton({
    Id = "recarregar", Title = "Recarregar", Icon = "exodus.settings",
    Callback = function() print("recarregar o jogo") end,
})
```

Apenas `minimize` possui callback padrão. Outros botões precisam de um `Callback`.

`Window:Restart()` fecha a janela e chama `OnRestart`, caso definido. O botão de reiniciar é opcional e pode ser adicionado ao rodapé:

```lua
Window:AddFooterButton({
    Id = "reload", Title = "Reiniciar", Icon = "exodus.restart",
    Callback = function()
        Window:Dialog({
            Title = "Reiniciar",
            Content = "Reiniciar a interface?",
            Buttons = {
                { Title = "Cancelar", Style = "secondary" },
                { Title = "Reiniciar", Style = "primary", Callback = function() Window:Restart() end },
            },
        })
    end,
})
```

Os handles de FooterButton oferecem `SetTitle(t)`, `SetIcon(icon)`, `SetVisible(b)`, `SetEnabled(b)` e `Destroy()`.

### Páginas padrão (Info e Config)

`AddInfoTab` e `AddConfigTab` criam as abas prontas — sem configurar cada detalhe. As duas aceitam `Extra(tab)` para adicionar seções, e usam os mesmos componentes de sempre por dentro.

```lua
local Info = Window:AddInfoTab({
    Name = "MeuProjeto", Version = "1.0.0",
    About = "Painel de preferências.",
    Extra = function(tab) tab:AddSection("Links"):AddButton({ Title = "Discord", Callback = function() end }) end,
})
Info:SetInfoVersion("1.1.0")     -- atualiza o Display de versão em tempo real
Info:SetInfoAbout("Novo texto.") -- idem para o texto
Info:SetInfoName("OutroNome")

local Config = Window:AddConfigTab({
    FileName = "preferences",     -- default "default"
    IdPrefix = "Config",          -- prefixo do colorpicker de texto ("Config.TextColor")
    OnSave = function(ok) print("salvou:", ok) end,
    OnLoad = function(count) print("carregadas:", count) end,
})
```

`AddInfoTab` cria a aba "Info" (ícone `exodus.information`, atalho na topbar) com a seção "Sobre": Display "UI" (nome), Display "Versão" e Paragraph com o texto. Defaults: nome `"ExodusUi"`, versão `ExodusUi.Version`. `AddConfigTab` cria a aba "Config" (ícone `exodus.settings`, atalho na topbar) com salvar/carregar (usa `SaveConfig`/`LoadConfig` com o `FileName`) e uma seção "Aparência" com a cor principal, a opção de restaurá-la e a cor dos textos. `SaveButton = false`, `LoadButton = false` ou `Appearance = false` desliga cada padrão. O `FileName` e o `IdPrefix` são da página — crie duas páginas Config com `IdPrefix` diferente para não repetir o Id do colorpicker.

### Instância e estado

Um novo load destrói a instância anterior, incluindo janelas, minis, notificações, conexões e `Options`. `Destroy()` também limpa o registro global.

Acesse elementos com estado por `ExodusUi.Options[Id]` ou pelo handle retornado na criação.

## Tab / Section / Group / Row

```lua
Tab:AddPage({ Title, Description, Position = "After" }) -- -> Page (sem botão na sidebar)
Tab:GetPages()                    -- -> páginas internas em ordem visual
Tab:AddSection(title)             -- -> Section
Tab:AddGroup({ Title, Collapsible = false, Collapsed = false }) -- -> Group
Tab:Select()
Tab:SetTitle(t) / Tab:SetDescription(t) / Tab:SetIcon(icon) / Tab:SetVisible(b)
Tab:Destroy()

Section:AddToggle(id, config)     -- e todos os Add* abaixo
Section:AddRow()                  -- -> Row; elementos dentro ficam lado a lado
Section:AddPair()                 -- -> Pair; dois elementos no mesmo cartão (Left/Right)
Section:SetTitle(t) / Section:Destroy()
Section:SetFilter(query)          -- filtra títulos dos elementos diretos; "" restaura
Section:SetCollapsed(b) / Section:IsCollapsed() -- também em Group
Group:SetFilter(query) / Row:SetFilter(query)
```

`AddSubPage` também chama `AddPage`. Para criar colunas de controles, use `local row = tab:AddRow()`, depois `row:AddSection("Entrada")` e `row:AddSection("Saída")`. Seções e grupos também aceitam subseções e grupos aninhados.

Uma página interna tem o mesmo cabeçalho e métodos de controles de uma aba e usa a rolagem da aba principal. `Position = "Before"` coloca a página antes do conteúdo principal; `"After"` (padrão) coloca depois. Várias páginas são empilhadas na ordem de criação. Use `Page:SetPosition("Before")` para mover, `Page:Select()` para ir até ela, ou `Page:AddPage(...)` para aninhar outra página. `Window:GetTabs()` continua retornando apenas as abas da sidebar.

```lua
local geral = Window:AddTab("Geral")
geral:AddToggle("Ativar")
local audio = geral:AddPage({ Title = "Áudio", Description = "Preferências de som" })
audio:AddSlider("Volume", { Min = 0, Max = 100 })
local info = geral:AddPage({ Title = "Informações", Position = "Before" })
info:AddLabel("Bem-vindo!")
```

`SetFilter(query)` busca trechos do título sem diferenciar maiúsculas e minúsculas, nos elementos diretos do container. Uma string vazia restaura a visibilidade registrada antes da filtragem.

`Tab:AddGroup({ Collapsible = true })` permite recolher o conteúdo ao clicar no título. `Collapsed = true` define o estado inicial nesse modo; `SetCollapsed` permite controlar o conteúdo por script.

## Par (dois componentes no mesmo cartão)

```lua
local pair = Section:AddPair()
pair.Left:AddRate("Rating", { Title = "Avaliação", Default = 4, Max = 5 })
pair.Right:AddToggle("Active", { Title = "Ativo", Default = true })
```

O par divide a largura entre os dois controles com o mesmo intervalo usado nos cartões. Em áreas estreitas os controles ficam um abaixo do outro. O par usa um contorno e cada controle mantém ID e estado próprios.

## Filhos por componente

```lua
local parent = Section:AddToggle("Modo")
parent:AddChildren({ Expanded = true }):AddStepper("Nível", { Min = 1, Max = 5 })
parent:AddChildren({ AlwaysVisible = true }):AddToggle("Avisos")
```

`AddChildren()` cria uma lista recolhível. `Expanded = true` inicia essa lista aberta. `SetExpanded(valor)` e `IsExpanded()` controlam o estado depois da criação. A expansão é apenas visual e não é salva no perfil. O perfil guarda somente os valores dos controles; arquivos antigos continuam restaurando esses valores, sem reabrir filhos.

`AlwaysVisible = true` mantém a lista visível quando a seta fecha. Para compartilhar vínculos, use `Parents = { outroHandle }`, `AddParent(handle)` e `GetParents()`. `AddInline()` insere controles antes da lista recolhível.

Cada chamada devolve a lista existente daquele tipo. Todas usam o mesmo layout e cada controle mantém seu próprio ID e callback.

## Elementos

Todo handle tem: `Value`, `GetValue()`, `SetValue(v)`, `OnChanged(fn)`, `SetTitle(t)`, `SetDescription(t)`, `SetVisible(b)`, `SetEnabled(b)`, `Destroy()`. `SetDescription(t)` troca a descrição (só funciona quando o componente foi criado com `Description`). `Callback` na criação e `OnChanged` depois recebem o valor normalizado quando ele muda. Em `Keybind`, `Callback` recebe o estado booleano de ativação; `OnChanged` recebe a tecla. Valores numéricos são limitados e ajustados ao passo antes de entrar em `Options`. Destruir um container remove seus elementos de `Options`.

```lua
-- Com estado (Id obrigatório, entram em ExodusUi.Options)
Section:AddCheckbox(id,  { Title, Description, Default = false, Callback })
Section:AddStepper(id,   { Title, Default = 0, Min, Max, Step = 1, Callback })
Section:AddToggle(id,    { Title, Description, Default = false, Callback })
Section:AddSlider(id,    { Title, Default = 0, Min = 0, Max = 100, Step = 1, Suffix, Callback })
Section:AddInput(id,     { Title, Default = "", Placeholder = "", Callback })
Section:AddNumber(id,    { Title, Default = 0, Min, Max, Step = 1, Callback })
Section:AddDropdown(id,  { Title, Values = {}, Default, Multi = false, Callback })
Section:AddSegmented(id, { Title, Values = { "Hold", "Toggle", "Auto" }, Labels = { Hold = "Segurar" }, Colors = { Hold = Color3.fromRGB(0, 170, 255) }, Default, Callback })
Section:AddRateSelector(id, { Title, Modes = {
    { Value = "CPS", Option = "RatePerSecond" },
    { Value = "MS", Option = "RateInterval" },
    { Value = "Auto", ReadOnly = true },
}, Default, Callback })
Section:AddRate(id,      { Title, Default = 0, Max = 5, Callback }) -- Max de 1 a 20; com muitas estrelas elas quebram pra baixo e o cartão cresce
Section:AddColorpicker(id, { Title, Default = Color3.fromRGB(233,240,255), Transparency = 0, Callback })
Section:AddKeybind(id,   { Title, Default = Enum.KeyCode.Unknown, Mode = "Toggle", Callback })
Section:AddReadout(id,   { Title, Default = "" })
Section:AddProgressBar(id, { Title, Default = 0, Min = 0, Max = 100 })

-- Sem estado
Section:AddButton({ Title, Description, Icon, Callback })  -- Callback obrigatório
Section:AddLabel({ Text })
Section:AddParagraph({ Title, Content })
Section:AddDisplay({ Title, Content, Icon })
Section:AddAlert({ Title, Content, Type = "info" })        -- "info" | "warn" | "error"
Section:AddDivider()
Section:AddImage({ Title, Image, Size })                   -- Image: asset registrado ou "rbxassetid://..."; Size: UDim2
Section:AddSpacer({ Height = 12 })                        -- espaço vazio, sem texto nem estado
```

Os controles com estado aceitam `Locked = true`, `SetLocked(bool)` e `IsLocked()`. Bloqueado, o componente inteiro fica coberto por uma camada cinza com o cadeado centralizado — sem interação no controle principal. Filhos continuam visíveis e disponíveis, e scripts podem restaurar o valor por `SetValue()`.

O dropdown fecha por clique fora da lista ou por Escape, igual ao modal de cor.

`AddSegmented` aceita duas, três ou mais opções. `Labels` renomeia os botões sem mudar os valores; `Colors` pinta cada botão. `AddRateSelector` associa cada modo editável ao ID de um valor numérico em `Options`. Use `ReadOnly` em modos sem valor editável. Os nomes dos modos são livres.

Config salva valores simples, seleções múltiplas, cores (`Color3`) e teclas (`Enum.KeyCode`). Sem suporte a arquivos, `SaveConfig` retorna `false` e `LoadConfig` retorna `0`.

Clicar no cartão de cor abre o seletor HSV. Edite o hexadecimal `#RRGGBB` ou a opacidade e confirme com Aplicar. Cancelar, Escape e clique fora descartam a edição. A transparência é o inverso da opacidade e integra a config.

`handle:Subscribe(fn)` acompanha um valor de `Options` e retorna uma função para cancelar a inscrição.

Extras por tipo: `Dropdown:SetValues(values)`; `Keybind:GetState()`; `Colorpicker:SetTransparency(t)` / `GetTransparency()`; `Slider:SetRange(min, max)`.

### Composição e estado

Use `VisibleWhen = "Enabled"` ou `EnabledWhen = {Id = "Mode", Equals = "Manual"}` nos controles. `Not = true` inverte a condição. O controle de origem pode ser criado depois. `handle:Reset()` restaura o valor inicial.

`AddInput` aceita `Live = true` e `Validate = function(texto) return true end`. O dropdown aceita `Searchable = true` e `DisabledValues = {"Opção"}`. Em `AddKeybind`, clique no botão e pressione uma tecla, botão do mouse ou do controle. Escape cancela a captura.

| Método da seção | Opções extras |
| --- | --- |
| `AddRadio(id, config)` | `Values`, `Default` e `Callback`. Uma escolha por vez. |
| `AddChart(id, config)` | `Samples` de 2 a 128, `Min`, `Max`, `Color`, `Height` e `Default` como lista de números. Use `chart:Push(valor)`. |
| `AddViewport(id, config)` | `Default` recebe um Model ou BasePart clonável. `Camera` aceita CFrame. |
| `AddVideo(id, config)` | `Default` recebe o endereço de um vídeo autorizado. `Volume`, `Playing` e `Looped` controlam a reprodução. |
| `AddPassthrough(id, config)` | `Instance` recebe um GuiObject clonável. O clone fica em `handle.Content`. |
| `AddCustom(id, config)` | `Type` escolhe uma fábrica registrada. `Build` aceita uma fábrica local. |

Registre uma fábrica com `UI:RegisterComponent(nome, factory)`. Ela recebe `api` e `config`, monta os objetos em `api.Body` e pode devolver uma função `render(valor, tema)`. Use `api.Handle:SetValue(valor)`, `api.Motion:to(objeto, propriedades)` e `api.Lifetime:connect(sinal, callback)`. Veja [o exemplo executável](../examples/showcase.luau).

### Traduções

Registre tabelas com `UI:RegisterLocale("pt", {volume = "Volume"})`. Use `TitleKey` e `DescriptionKey` nos cartões e `TitleKey` nas abas. `UI:SetLocale("pt")` atualiza os textos vinculados. Para textos livres use `UI:Translate(chave, original)`.

## Mini

```lua
Window:AddMini(id, {
    Title, Icon,
    Shape = "square",             -- "square", "circle", "pill" ou "panel"
    Size = 48, Scale = 1,         -- Scale de 0.5 a 2
    Width = nil, Height = nil, Position = nil,
    CornerRadius = nil,           -- raio do canto em px; sem ele, a forma decide
    Invisible = false,            -- invisível visualmente, mas segue clicável
    Square = false, Transparency = 0, Color = nil, TextColor = nil,
    Movable = true, Locked = false, Acrylic = true,
    Bind = nil, VisibleWhen = nil, Default = false,
    States = nil,                 -- { { Value, Text, Color } }
    Action = false, ActionText = nil, OnPress = nil, OnRelease = nil,
    OnDragEnd = nil,              -- chamado com a posição ao soltar o arrastar
    Config = true,                -- false: sem toggle automático; ou um container (Section/Group/Tab)
    ConfigSettings = true,        -- false: só toggle, sem os filhos padrão
    Callback,                     -- executado após ativar
})
Mini:Show() / Mini:Hide() / Mini:Toggle()
Mini:SetPosition(udim2) / Mini:SetSize(n) / Mini:SetDimensions(w, h)
Mini:SetScale(n) / Mini:SetSquare(b) / Mini:SetTransparency(n)
Mini:SetShape(shape) / Mini:GetShape() -- "square" | "circle" | "pill" | "panel"
Mini:SetCornerRadius(n) / Mini:SetInvisible(b) / Mini:IsInvisible()
Mini:SetColor(color, state) / Mini:SetTextColor(color, role)
Mini:SetText(t) / Mini:SetEnabled(b) / Mini:IsEnabled()
Mini:SetState(v) / Mini:GetState()
Mini:SetLocked(b) / Mini:IsLocked() / Mini:IsDragging() / Mini:Destroy()
Mini:AddSettings(container, prefix)
```

A mini começa oculta e o controle é ON/OFF por padrão. Use o toggle de visibilidade, `Show()`, `Toggle()` ou um toggle ligado por `VisibleWhen`. Arraste o botão compacto ou o cabeçalho do painel com mouse ou toque. `Bind` sincroniza o valor com uma opção existente. `States` percorre os estados declarados. Com `Action = true`, o botão chama `Callback` e pode avisar o script ao pressionar e soltar através de `OnPress` e `OnRelease`.

- `Shape` define o formato: `circle`, `pill`, `square` ou `panel`.
- `Width` e `Height` definem as dimensões; `CornerRadius` define o raio dos cantos em pixels. Sem valor explícito, o raio segue o formato: `circle` e `pill` arredondados, `square` com 12 px e `panel` com o raio do painel. `SetCornerRadius(nil)` restaura esse padrão.
- `Invisible = true` oculta a mini, mas mantém a área interativa.
- `Locked = true` impede o arraste sem desativar os controles.

Por padrão, `Config = true` cria um toggle na seção Minis da primeira aba, inclusive para minis de ação. Passe um container em `Config` para escolher o local, ou `Config = false` para não criar o toggle automaticamente. Os ajustes são agrupados em Tamanho, Forma e cor, e Posição e visibilidade. Ficam em `mini.ConfigChildren`; `ConfigSettings = false` desativa os filhos padrão. Use `AlwaysVisible = true` para deixá-los expostos e `BuildSettings = function(children, mini) ... end` para acrescentar opções. `mini:AddSettings(section)` continua disponível para inserir apenas os ajustes.

`UI:SetMiniDefaults(config)` define os padrões de criação. `window:SetMiniDefaults(config)` restringe os padrões à janela. `window:SetMinis({Locked = true, Scale = 1.2})` altera as existentes. Use `window.Minis[id]` para acessar uma mini e `mini:IsVisible()` para consultar a visibilidade.

## Reabrir o menu

O lançador aparece na montagem e fica atrás do painel quando aberto. Ao minimizar, ele volta ao tamanho e à opacidade normais. Arraste para mover e toque para alternar a janela. Use `LauncherContent = "letter"` para exibir a inicial do título. O botão de minimizar, `Window:Hide()` e `MinimizeKey` também recolhem a janela.

## Dialog / Notify

```lua
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true, Channel = "corner" }) -- -> Notification
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } }) -- -> Dialog
Dialog:Close()
Notification.Close()              -- handle retornado por Notify
```

Os canais `toast` e `corner` compartilham a pilha inferior direita. O canal `bubble` exibe uma bolha retangular ajustada ao texto, centralizada a 24 px da borda inferior, que fecha ao tocar. Também há `banner` (topo) e `left` (inferior esquerdo). `Type` aceita `info`, `success`, `warning` ou `error`. `Callback` responde ao toque no cartão. `Duration = 0` mantém o cartão até o fechamento manual.

`Window:Dialog` aceita `Width`, `Height` e `Build(dialog)`. Use `dialog:AddSection(title)` e `dialog:AddGroup(config)` para colocar controles da página no conteúdo rolável. IDs criados no diálogo ficam em `Options` até ele fechar. Um seletor de cor dentro do diálogo retorna ao diálogo pai.

`dialog:AddButton({ Title, Icon, Style, TextColor, KeepOpen, Validate, Callback })` aceita os estilos `"primary"`, `"secondary"` e `"danger"`. `Icon` (opcional, asset registrado) põe um ícone no botão: só ícone fica quadrado e pequeno (36x32); ícone + texto fica com o ícone ao lado do texto; só texto fica como antes. Botões excedentes rolam na horizontal. `Validate()` deve retornar verdadeiro para executar a ação. `KeepOpen` mantém o diálogo aberto depois do clique. Escape, botão B ou clique no fundo fecham o diálogo ativo. `Render(box, lifetime, dialog)` continua disponível para conteúdo com layout próprio.

Notificações e diálogos aceitam `TextColor`, `TitleColor` e `ContentColor`. Os handles oferecem `SetTitle(text)`, `SetText(text)` e `SetTextColor(color, role)`. Janela, aba, seção, grupo, componente e mini também oferecem `SetTextColor`. Omita `role` para todo o texto do elemento, ou indique o nome do texto, como `"Title"`, `"PageDescription"` ou `"ActionButton"`.

## Tema e assets

A forma curta gera as cores a partir de uma base. O tema vale para todas as janelas da biblioteca.

```lua
local janela = ExodusUi:CreateWindow({
    Title = "Exodus",
    Theme = { Base = Color3.fromRGB(18, 16, 28) },
})
janela:AddToggle("Mostrar detalhes", function(ativo) print(ativo) end)
ExodusUi:SetTheme({ Base = Color3.fromRGB(246, 246, 246), Variation = Color3.fromRGB(83, 50, 165) })
```

Sem `Name`, a paleta direta usa o nome `Personalizado`. Para registrar uma paleta e ativá-la depois, use a forma abaixo.

```lua
ExodusUi:CreateTheme("MeuTema", {
    Base = Color3.fromRGB(18, 16, 28),
    Variation = Color3.fromRGB(178, 145, 255),
    Contrast = Color3.fromRGB(245, 240, 255), -- opcional
})
ExodusUi:SetTheme("MeuTema")
```

`Base` gera as superfícies e `Variation` define os destaques. A UI usa `Contrast` quando a relação de contraste com o fundo chega a 4,5 para 1. A UI prioriza o texto do tema e ajusta fundos intermediários para manter a leitura. Em fundos de contraste invertido, usa a cor inversa da paleta quando disponível ou escolhe preto ou branco. Ícones recoloríveis acompanham o texto nos botões e abas selecionadas. É possível sobrescrever tokens individuais.

Os temas incluídos são `Ghost Inc` (padrão), `Kawaii`, `Claro` e `Escuro`. Os nomes antigos `Exodus`, `Ghost`, `Dark` e `Light` continuam aceitos. Com `Logo = true`, o Ghost troca de imagem conforme a paleta e a arte Kawaii usa PNGs em `assets/themes`. Uma logo personalizada é preservada.

Com `Acrylic = true`, a janela tenta usar `UIBlur`. Sem suporte nativo, o painel mantém a transparência do tema sem projetar vidro na câmera. O tema Exodus usa 10% de transparência. Use `Acrylic = false` para desligar o efeito.

A projeção experimental exige `CameraGlass = true`. Nesse modo, o Studio prioriza o efeito nativo e o jogo usa a câmera. Use `NativeBlur = true` para priorizar o efeito nativo ou `NativeBlur = false` para forçar a projeção. Em alguns aparelhos, o vidro pode produzir reflexos sem desfoque visível.

A projeção desfoca o cenário 3D. Outras interfaces 2D e a ilustração do tema permanecem nítidas. No tema, `Blur.Strength` (0 a 1) controla a intensidade da projeção e `Blur.Transparency` reduz o efeito. A projeção pode atingir objetos muito próximos da câmera e interagir com efeitos do jogo, sem alterar suas propriedades. A renderização depende do dispositivo.

Chaves desconhecidas e valores de tipo incompatível são ignorados. Tema controla apenas cores, transparência, blur, contornos e raios; estrutura, tamanho, fonte e lógica são independentes.

`Background` define a cor do painel; `Surface`, as superfícies; `Accent`, os destaques dos controles. Tokens específicos, como `Panel` ou `SliderFill`, têm prioridade quando fornecidos junto dos tokens semânticos.

Fontes aceitas: `Enum.Font`, `Font` e nomes `"Gotham"`, `"BuilderSans"`, `"Montserrat"` ou `"SourceSans"`. `CreateWindow({ Font })` define a fonte da janela, `Window:SetFont(font)` aplica a seus textos e controles, e `ExodusUi:SetFont(font)` define o padrão para janelas novas.

Os ícones padrão usam PNGs. Filhos, grupos e menus usam a mesma seta em PNG. Sem imagem disponível, o ícone fica ausente. `Icon` aceita nomes registrados, entradas do [catálogo](assets.md) e URLs `rbxassetid://...`. Para imagens brancas, use `Recolorable = true` para aplicar `AccentLight`. Imagens coloridas mantêm a cor original.

### Bolha com título e descrição

`Notify({ Channel = "bubble", Stacked = true, Title = "Phantom Ball", Content = "Exodus Hub" })`
exibe título e descrição em linhas separadas, com altura recalculada ao
redimensionar ou chamar `SetTitle`/`SetText`. Sem `Stacked`, a bolha mantém
sua apresentação compacta em uma linha.
