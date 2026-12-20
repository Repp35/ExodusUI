# ExodusUi — API (v1.1)

`ExodusUi` é a instância retornada por `init.luau` ou `dist/main.luau`. Chamadas inválidas geram `warn` e são ignoradas.

## Library (`ExodusUi`)

```lua
ExodusUi.Version                  -- "1.1.0"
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
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true })
ExodusUi:SaveConfig(name)         -- salva Options em <Folder>/<name>.json
ExodusUi:LoadConfig(name)         -- carrega e aplica; sem arquivo, não faz nada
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
    Visible = true,
})

Window:AddTab({ Title, Icon, Description }) -- -> Tab (botão da nav + página)
Window:SelectTab(tab | index)
Window:SetNavLimit(n)
Window:AddFooterButton({ Id, Title, Icon, Callback }) -- -> FooterButton
Window:SetFooterButtons({ {...}, {...} })         -- substitui todos os de baixo
Window:RemoveFooterButton(id)
Window:SetLogo(image)
Window:SetFont(font)
Window:AddMini(id, config)      -- -> Mini
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } }) -- -> Dialog
Window:Show() / Window:Hide() / Window:Toggle()
Window:Destroy()
```

### FooterButtons

`minimize` é o único botão padrão. Use a API de FooterButtons para adicionar, substituir ou remover botões.

```lua
Window:AddFooterButton({
    Id = "close", Title = "Close", Icon = "exodus.close",
    Callback = function() Window:Destroy() end,
})
Window:AddFooterButton({
    Id = "reload", Title = "Reload", Icon = "exodus.settings",
    Callback = function() print("reload do jogo") end,
})
```

Apenas `minimize` possui callback padrão. Outros botões precisam de um `Callback`.

Os handles de FooterButton oferecem `SetTitle(t)`, `SetIcon(icon)`, `SetVisible(b)`, `SetEnabled(b)` e `Destroy()`.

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
Section:SetTitle(t) / Section:Destroy()
Section:SetFilter(query)          -- filtra títulos dos elementos diretos; "" restaura
Section:SetCollapsed(b) / Section:IsCollapsed() -- também em Group
Group:SetFilter(query) / Row:SetFilter(query)
```

`SetFilter(query)` busca trechos do título sem diferenciar maiúsculas e minúsculas, nos elementos diretos do container. Uma string vazia restaura a visibilidade registrada antes da filtragem.

`Tab:AddGroup({ Collapsible = true })` permite recolher o conteúdo ao clicar no título. `Collapsed = true` define o estado inicial nesse modo; `SetCollapsed` permite controlar o conteúdo por script.

## Elementos

Todo handle tem: `Value`, `GetValue()`, `SetValue(v)`, `OnChanged(fn)`, `SetTitle(t)`, `SetVisible(b)`, `SetEnabled(b)`, `Destroy()`. `Callback` na criação e `OnChanged` depois recebem o valor normalizado quando ele muda. Em `Keybind`, `Callback` recebe o estado booleano de ativação; `OnChanged` recebe a tecla. Valores numéricos são limitados e ajustados ao passo antes de entrar em `Options`. Destruir um container remove seus elementos de `Options`.

```lua
-- Com estado (Id obrigatório, entram em ExodusUi.Options)
Section:AddCheckbox(id,  { Title, Description, Default = false, Callback })
Section:AddStepper(id,   { Title, Default = 0, Min, Max, Step = 1, Callback })
Section:AddToggle(id,    { Title, Description, Default = false, Callback })
Section:AddSlider(id,    { Title, Default = 0, Min = 0, Max = 100, Step = 1, Suffix, Callback })
Section:AddInput(id,     { Title, Default = "", Placeholder = "", Callback })
Section:AddNumber(id,    { Title, Default = 0, Min, Max, Step = 1, Callback })
Section:AddDropdown(id,  { Title, Values = {}, Default, Multi = false, Callback })
Section:AddSegmented(id, { Title, Values = {}, Default, Callback })
Section:AddRate(id,      { Title, Default = 0, Max = 5, Callback })
Section:AddColorpicker(id, { Title, Default = Color3.new(1,1,1), Transparency = 0, Callback })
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
```

Config salva valores simples, seleções múltiplas, cores (`Color3`) e teclas (`Enum.KeyCode`). Sem suporte a arquivos, `SaveConfig` retorna `false` e `LoadConfig` retorna `0`.

Extras por tipo: `Dropdown:SetValues(values)`; `Keybind:GetState()`; `Colorpicker:SetTransparency(t)` / `GetTransparency()`; `Slider:SetRange(min, max)`.

## Mini (floating, fora da janela principal)

```lua
Window:AddMini(id, {
    Title, Icon,
    Size = 48,
    Shape = "circle",             -- formato circular
    Transparency = 0,
    Movable = true,
    Locked = false,
    Callback,                     -- ao clicar
})
Mini:Show() / Mini:Hide() / Mini:Toggle()
Mini:SetPosition(udim2) / Mini:SetSize(n) / Mini:SetTransparency(n)
Mini:SetLocked(b) / Mini:IsLocked() / Mini:Destroy()
```

Minis começam ocultas. Use `Show()` ou `Toggle()` para exibi-las.

## Reabrir o menu

`Window:Hide()`, o botão `minimize` e a `MinimizeKey` exibem o botão flutuante de reabertura. Clique nele ou pressione a tecla novamente para reabrir.

## Dialog / Notify

```lua
ExodusUi:Notify({ Title, Content, Duration = 5, Icon, Animations = true })
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } })
Dialog:Close()
Notification.Close()              -- handle retornado por Notify
```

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

Asset é registrado com `Recolorable` (default `false`). Só asset branco e marcado `Recolorable = true` recebe a cor do tema (`ImageColor3 = Theme.AccentLight`, azul-claro quase branco), aplicada no apply do tema. `Icon` aceita nome de asset registrado (`"exodus.home"`) ou `rbxassetid://...`. Assets embutidos: `exodus.logo`, `exodus.close`, `exodus.check`, `exodus.information`, `exodus.home`, `exodus.settings`, `exodus.chevron`, `exodus.minimize`.
