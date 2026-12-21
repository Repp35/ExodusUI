# ExodusUi — API (v1.2)

`ExodusUi` é a instância retornada por `init.luau` ou `dist/main.luau`. Chamadas inválidas geram `warn` e são ignoradas.

## Library (`ExodusUi`)

```lua
ExodusUi.Version                  -- "1.3.0"
ExodusUi.Options                  -- { [Id] = elementHandle }

ExodusUi:CreateWindow(config)     -- -> Window
ExodusUi:CreateTheme(name, tokens) -- registra tema, não aplica
ExodusUi:SetTheme(name)           -- aplica a todas as janelas abertas -> Theme
ExodusUi:GetTheme()               -- -> Theme (nome + tokens)
ExodusUi:RegisterAsset(name, image, opts) -- opts = { Recolorable = false }
ExodusUi:SetAsset(name, image, opts)      -- troca asset já registrado
ExodusUi:GetAsset(name)           -- -> { Image, Recolorable }
ExodusUi:SetLogo(image)           -- logo default de janelas novas
ExodusUi:SetFont(font)            -- fonte default de janelas novas
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true, Channel = "corner" }) -- -> Notification
ExodusUi:SaveConfig(name)         -- salva Options em <Folder>/<name>.json -> true/false
ExodusUi:LoadConfig(name)         -- carrega e aplica; sem arquivo, não faz nada -> nº de opções aplicadas
ExodusUi:GetCatalog()             -- -> cópia do catálogo de assets (149 entradas)
ExodusUi:GetThemes()              -- -> nomes dos temas registrados, ordenados
ExodusUi:GetOption(id)            -- -> handle de Options, ou nil
ExodusUi:GetWindows()             -- -> cópia da lista de janelas abertas
ExodusUi:SetConfigFolder(folder)  -- default "ExodusUi"
ExodusUi:Destroy()                -- fecha tudo, desconecta tudo, limpa Options
```

## Window

```lua
ExodusUi:CreateWindow({
    Title = "Exodus",             -- obrigatório
    SubTitle = nil,
    Logo = nil,                   -- asset registrado ou rbxassetid://...
    Font = Enum.Font.Gotham,      -- default; inválido -> Gotham
    Theme = "Exodus",             -- tema padrão
    Size = UDim2.fromOffset(580, 460),
    TabWidth = 160,
    NavLimit = 8,                 -- botões visíveis na nav; resto rola
    FooterLimit = 4,              -- botões de baixo visíveis; resto vai pra "..."
    Animations = true,            -- false aplica o estado final sem tween
    AutoScale = true,             -- ajusta a janela ao viewport; false mantém escala 1
    Acrylic = true,               -- blur atrás (desliga se o executor não suporta)
    MinimizeKey = Enum.KeyCode.LeftControl,
    Folder = "ExodusUi",          -- pasta de config desta janela
    OnRestart = nil,              -- função chamada no Reiniciar; recebe a Window
    Resizable = true,             -- grip de resize no canto inferior direito
    Visible = false,               -- inicia mostrando apenas o lançador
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
Window:Show() / Window:Hide() / Window:Toggle()
Window:Close()                    -- encerra com transição
Window:Restart()                  -- Reiniciar: destrói e chama OnRestart, se houver
Window:Destroy()                  -- sai com fade e depois desmonta (não é imediato)
```

### FooterButtons

O cabeçalho traz `minimize`. As abas chamadas `Config` e `Info` recebem atalhos no topo. Use `Header = "Config"` ou `Header = "Info"` para associar outro título ao atalho. O rodapé alinha as ações do script à direita e rola na horizontal quando os botões não cabem — sem limite prático de quantidade (o `FooterLimit` continua controlando quantos vão para o "..."). Uma linha separa o rodapé da nav e da página.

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

Reiniciar não é nativo: o dev cria o próprio botão no rodapé, mostra o Dialog dele e chama `Window:Restart()`. `Restart()` destrói a UI e chama `OnRestart` (o script/hub inteiro, não só a interface); sem `OnRestart`, só destrói. Um botão nativo brigaria com o hub e executaria a UI 2 vezes em vez de 1. Receita:

```lua
Window:AddFooterButton({
    Id = "reload", Title = "Reiniciar", Icon = "exodus.restart",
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
```

Os handles de FooterButton oferecem `SetTitle(t)`, `SetIcon(icon)`, `SetVisible(b)`, `SetEnabled(b)` e `Destroy()`.

### Páginas padrão (Info e Config)

`AddInfoTab` e `AddConfigTab` criam as abas prontas — sem configurar cada detalhe. As duas aceitam `Extra(tab)` para adicionar seções, e usam os mesmos componentes de sempre por dentro.

```lua
local Info = Window:AddInfoTab({
    Name = "MeuHub", Version = "1.0.0",
    About = "Hub de scripts para Roblox.",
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

`AddInfoTab` cria a aba "Info" (ícone `exodus.information`, atalho na topbar) com a seção "Sobre": Display "UI" (nome), Display "Versão" e Paragraph com o texto. Defaults: nome `"ExodusUi"`, versão `ExodusUi.Version`. `AddConfigTab` cria a aba "Config" (ícone `exodus.settings`, atalho na topbar) com salvar/carregar (usa `SaveConfig`/`LoadConfig` com o `FileName`) e uma seção "Aparência" com a cor dos textos. `SaveButton = false`, `LoadButton = false` ou `Appearance = false` desliga cada padrão. O `FileName` e o `IdPrefix` são da página — crie duas páginas Config com `IdPrefix` diferente para não repetir o Id do colorpicker.

### Instância e estado

Um novo load destrói a instância anterior, incluindo janelas, minis, notificações, conexões e `Options`. `Destroy()` também limpa o registro global.

Acesse elementos com estado por `ExodusUi.Options[Id]` ou pelo handle retornado na criação.

## Tab / Section / Group / Row

```lua
Tab:AddSection(title)             -- -> Section
Tab:AddGroup({ Title, Collapsible = false, Collapsed = false }) -- -> Group
Tab:Select()
Tab:SetTitle(t) / Tab:SetIcon(icon) / Tab:SetVisible(b)
Tab:Destroy()

Section:AddToggle(id, config)     -- e todos os Add* abaixo
Section:AddRow()                  -- -> Row; elementos dentro ficam lado a lado
Section:AddPair()                 -- -> Pair; dois elementos no mesmo cartão (Left/Right)
Section:SetTitle(t) / Section:Destroy()
Section:SetFilter(query)          -- filtra títulos dos elementos diretos; "" restaura
Section:SetCollapsed(b) / Section:IsCollapsed() -- também em Group
Group:SetFilter(query) / Row:SetFilter(query)
```

`SetFilter(query)` busca trechos do título sem diferenciar maiúsculas e minúsculas, nos elementos diretos do container. Uma string vazia restaura a visibilidade registrada antes da filtragem.

`Tab:AddGroup({ Collapsible = true })` permite recolher o conteúdo ao clicar no título. `Collapsed = true` define o estado inicial nesse modo; `SetCollapsed` permite controlar o conteúdo por script.

## Par (dois componentes no mesmo cartão)

```lua
local pair = Section:AddPair()
pair.Left:AddRate("Rating", { Title = "Avaliação", Default = 4, Max = 5 })
pair.Right:AddToggle("Active", { Title = "Ativo", Default = true })
```

Algoritmo fixo, sem variação: slot esquerdo ocupa a metade esquerda do cartão (escala 0.5, −3px), slot direito a metade direita (escala 0.5, +3px); gap fixo de 6px (`CARD_GAP`) entre eles; ordem fixa (esquerdo, depois direito); altura do cartão = a do filho mais alto (`AutomaticSize` Y); UM contorno só, no cartão combinado — os componentes de dentro não têm contorno próprio (mesma regra do `AddInline`/filhos). Qualquer componente pode ir em qualquer slot, nos dois lados. O par aceita `Destroy()`; os filhos conservam ID, callbacks e estado.

## Filhos por componente

```lua
local parent = Section:AddToggle("Mode", { Title = "Modo" })
local children = parent:AddChildren()
children:AddStepper("Level", { Title = "Nível", Min = 1, Max = 5 })
parent:SetExpanded(true)
print(parent:IsExpanded())
```

`AddChildren()` retorna o mesmo container a cada chamada. `AddChildren({ AlwaysVisible = true, Parents = { outroHandle } })` cria um container sempre visível dentro do cartão do pai. O filho SEMPRE renderiza DENTRO do cartão do pai, que cresce pra baixo igual dropdown — sem variação solta: o dobrável (`^`) abre/fecha dentro do pai; o sempre visível fica sempre aberto dentro do pai. O container renderiza uma vez e expõe `AddParent(handle)` e `GetParents()` para registrar e consultar os vínculos. O contorno é UM só, no cartão combinado; os filhos não têm contorno próprio.

`AddInline()` retorna um container dentro do mesmo cartão. O toque do controle principal fica na própria área e cada controle inserido conserva ID, callbacks e estado. Use `AddChildren()` para áreas recolhíveis e `AddInline()` para controles que devem ficar disponíveis no cartão.

O chevron alterna os filhos sem alterar o valor do pai. Eles começam recolhidos. Em controles com ID, `SaveConfig` guarda a expansão junto do valor. Cada filho com estado precisa de um ID único.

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

## Mini (floating, fora da janela principal)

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
    Config = nil,                 -- true: já vem com a config padrão; ou um container (Section/Group/Tab)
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

A mini começa oculta. Use `Show()`, `Toggle()` ou um toggle ligado por `VisibleWhen`. Arraste o botão compacto ou o cabeçalho do painel com mouse ou toque. `Bind` sincroniza o valor com uma opção existente. `States` percorre os estados declarados. Com `Action = true`, o botão chama `Callback` e pode avisar o script ao pressionar e soltar através de `OnPress` e `OnRelease`.

Forma totalmente configurável: `Shape` escolhe o formato (`"pill"` é só uma das opções — retângulo bem arredondado), `Width`/`Height` mudam altura e largura, `CornerRadius` muda o quão arredondado é o canto (em px; sem ele, a forma decide: `"circle"` e `"pill"` são redondos, `"square"` usa 12px, `"panel"` usa o raio do painel). `SetCornerRadius(nil)` volta a deixar a forma decidir. `Invisible = true` some com a mini visualmente (fundo, texto, ícone e contorno) mas a hitbox continua — dá pra clicar e arrastar. `Locked = true` trava a mini no lugar: dá pra usar normalmente, só não dá pra mover enquanto o lock está ativo.

`Config = true` faz a mini já vir com a config padrão: tamanho (`Scale`, `Width`, `Height`), cor, transparência, invisível, forma (`Square`, `CornerRadius`) e trava (`Locked`) — os controles vão para um grupo na primeira aba (se ainda não há aba, vão para a primeira criada). `Config = container` põe a config no container indicado. `AddSettings` insere os mesmos ajustes na seção ou grupo indicado. As opções ficam em `Options` sob o prefixo indicado, para salvamento e carregamento com as outras preferências.

## Reabrir o menu

O lançador (botão flutuante de reabrir) fica SEMPRE visível: com o hub aberto ele fica menor e transparente; com o hub fechado volta ao tamanho e à opacidade normais. Clique nele para abrir/fechar o hub (ou arraste para mover). O conteúdo é o logo do hub, ou a primeira letra do título com `LauncherContent = "letter"`. `Window:Hide()`, o botão `minimize` e a `MinimizeKey` minimizam a janela; clique no lançador ou pressione a tecla novamente para reabrir.

## Dialog / Notify

```lua
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true, Channel = "corner" }) -- -> Notification
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } }) -- -> Dialog
Dialog:Close()
Notification.Close()              -- handle retornado por Notify
```

`Channel = "toast"` centraliza a notificação embaixo. `"corner"` usa o canto inferior direito. `Duration = 0` mantém o cartão até o fechamento manual.

`Window:Dialog` aceita `Width`, `Height` e `Build(dialog)`. Use `dialog:AddSection(title)` e `dialog:AddGroup(config)` para colocar controles da página no conteúdo rolável. IDs criados no diálogo ficam em `Options` até ele fechar. Um seletor de cor dentro do diálogo retorna ao diálogo pai.

`dialog:AddButton({ Title, Icon, Style, TextColor, KeepOpen, Validate, Callback })` aceita os estilos `"primary"`, `"secondary"` e `"danger"`. `Icon` (opcional, asset registrado) põe um ícone no botão: só ícone fica quadrado e pequeno (36x32); ícone + texto fica com o ícone ao lado do texto; só texto fica como antes. Botões excedentes rolam na horizontal. `Validate()` deve retornar verdadeiro para executar a ação. `KeepOpen` mantém o diálogo aberto depois do clique. Escape, botão B ou clique no fundo fecham o diálogo ativo. `Render(box, lifetime, dialog)` continua disponível para conteúdo com layout próprio.

Notificações e diálogos aceitam `TextColor`, `TitleColor` e `ContentColor`. Os handles oferecem `SetTitle(text)`, `SetText(text)` e `SetTextColor(color, role)`. Janela, aba, seção, grupo, componente e mini também oferecem `SetTextColor`. Omita `role` para todo o texto do elemento, ou indique o nome do texto, como `"Title"`, `"PageDescription"` ou `"ActionButton"`.

## Tema e assets

```lua
ExodusUi:CreateTheme("MeuTema", {
    Background, Surface, Accent, AccentLight, Text, TextMuted,
    Outline, Success, Warning, Error, Radius, Transparency,
})
```

O tema padrão é `Exodus`. Chaves desconhecidas e valores de tipo incompatível são ignorados. Tema controla apenas cores, transparência, blur, contornos e raios; estrutura, tamanho, fonte e lógica são independentes.

`Background` define a cor do painel; `Surface`, as superfícies; `Accent`, os destaques dos controles. Tokens específicos, como `Panel` ou `SliderFill`, têm prioridade quando fornecidos junto dos tokens semânticos.

Fontes aceitas: `Enum.Font`, `Font` e nomes `"Gotham"`, `"BuilderSans"`, `"Montserrat"` ou `"SourceSans"`. `CreateWindow({ Font })` define a fonte da janela, `Window:SetFont(font)` aplica a seus textos e controles, e `ExodusUi:SetFont(font)` define o padrão para janelas novas.

Marque apenas imagens brancas com `Recolorable = true` para receber `AccentLight`. Imagens coloridas usam `false` por padrão. Ícones monocromáticos embutidos usam `Icon`, inclusive os vetores. `exodus.emblem` é o fantasma monocromático padrão (logo da janela e do launcher). `exodus.logo` é o PNG colorido embutido, usado só quando o executor permite escrever o arquivo; sem acesso a arquivo, o lugar da logo mostra o placeholder de vetor (veja o fallback em `docs/assets.md`). `Icon` aceita nomes registrados e URLs `rbxassetid://...`.

Assets embutidos: `exodus.emblem`, `exodus.document`, `exodus.lock`, `exodus.adjust`, `exodus.globe`, `exodus.logo`, `exodus.close`, `exodus.check`, `exodus.information`, `exodus.home`, `exodus.settings`, `exodus.chevron`, `exodus.minimize`, `exodus.restart`. Catálogo opcional de 149 ícones, logo e fallback: `docs/assets.md`.
