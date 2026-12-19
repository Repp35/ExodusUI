# ExodusUi — API (v1)

Resumo da especificação. Library é o singleton retornado por `init.luau` / `dist/main.luau`. Nomes em inglês, estilo Fluent/Linoria. Um nome por componente, sem aliases. Erro de uso (id duplicado, valor fora do range, asset desconhecido) dá `warn` e ignora a chamada — nunca quebra a janela.

## Library (`ExodusUi`)

```lua
ExodusUi.Version                  -- "1.0.0"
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
ExodusUi:Notify({ Title, Content, Duration = 5, Icon })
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
    Theme = "Exodus",             -- default; só 1 tema vem na v1
    Size = UDim2.fromOffset(580, 460),
    TabWidth = 160,
    NavLimit = 8,                 -- botões visíveis na nav; resto rola
    FooterLimit = 4,              -- botões de baixo visíveis; resto vai pra "..."
    Acrylic = true,               -- blur atrás (desliga se o executor não suporta)
    MinimizeKey = Enum.KeyCode.LeftControl,
    Folder = "ExodusUi",          -- pasta de config desta janela
    Visible = true,
})

Window:AddTab({ Title, Icon, Description }) -- -> Tab (botão da nav + página)
Window:SelectTab(tab | index)
Window:SetNavLimit(n)
Window:AddFooterButton({ Title, Icon, Callback }) -- -> FooterButton
Window:SetFooterButtons({ {...}, {...} })         -- substitui todos os de baixo
Window:RemoveFooterButton(id)
Window:SetLogo(image)
Window:SetFont(font)
Window:AddMini(id, config)      -- -> Mini
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } }) -- -> Dialog
Window:Show() / Window:Hide() / Window:Toggle()
Window:Destroy()
```

### FooterButtons: só `minimize` por padrão — sem fechar/reload nativos

O único botão de baixo criado por padrão é `minimize` — esconde a janela e mostra o botão flutuante de reabrir o menu. Ele é um FooterButton normal: dá pra remover, trocar título/ícone e mudar o callback via `SetFooterButtons` / `AddFooterButton` / `RemoveFooterButton`. Não existe botão fixo escondido fora da API.

**A library NÃO cria botão nativo de fechar nem de reload**: um fechar/reload embutido pode dessincronizar script e UI e carregar a UI duas vezes. O script cria esses botões via `AddFooterButton`, com o próprio callback:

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

Só o `minimize` tem comportamento padrão quando vem sem `Callback` num `SetFooterButtons`. `close`/`reload` sem `Callback` não fazem nada — o script precisa passar o dele.

### A UI não roda duas vezes

Executar o loadstring de novo **destrói a instância anterior limpo** antes de criar a nova — janelas, minis, notificações, conexões e `Options` — no padrão das UIs famosas (Fluent/Rayfield: a instância anterior é destruída no reload, e o Rayfield ainda remove a interface anterior do CoreGui). A library se registra em `getgenv().ExodusUi` (fallback `_G`) e, no load, destrói a instância registrada e remove qualquer ScreenGui órfão chamado `ExodusUi`. Só existe uma instância ativa por vez. `ExodusUi:Destroy()` fecha tudo e limpa o registro; uma instância destruída não cria mais janelas.

### O jogo se conecta pela Window e por `Options`

Nenhuma lógica de jogo vive dentro da UI. O jogo lê e escreve estado pelos handles (`Value` / `SetValue` / `OnChanged`) e por `ExodusUi.Options[Id]`, e reage a mudanças com `OnChanged`.

## Tab / Section / Group / Row

```lua
Tab:AddSection(title)             -- -> Section
Tab:AddGroup({ Title })           -- -> Group (mesmos Add* da Section)
Tab:Select()
Tab:SetTitle(t) / Tab:SetIcon(icon) / Tab:SetVisible(b)
Tab:Destroy()

Section:AddToggle(id, config)     -- e todos os Add* abaixo
Section:AddRow()                  -- -> Row; elementos dentro ficam lado a lado
Section:SetTitle(t) / Section:Destroy()
```

## Elementos

Todo handle tem: `Value`, `GetValue()`, `SetValue(v)`, `OnChanged(fn)`, `SetTitle(t)`, `SetVisible(b)`, `SetEnabled(b)`, `Destroy()`. `Callback` na criação e `OnChanged` depois fazem a mesma coisa.

```lua
-- Com estado (Id obrigatório, entram em ExodusUi.Options)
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

Extras por tipo: `Dropdown:SetValues(values)`; `Keybind:GetState()`; `Colorpicker:SetTransparency(t)`; `Slider:SetRange(min, max)`.

## Mini (floating, fora da janela principal)

```lua
Window:AddMini(id, {
    Title, Icon,
    Size = 48,
    Shape = "circle",             -- só "circle" na v1
    Transparency = 0,
    Movable = true,
    Locked = false,
    Callback,                     -- ao clicar
})
Mini:Show() / Mini:Hide() / Mini:Toggle()
Mini:SetPosition(udim2) / Mini:SetSize(n) / Mini:SetTransparency(n)
Mini:SetLocked(b) / Mini:Destroy()
```

Toda mini começa **oculta** e só aparece por ação do jogador. Não existe mini visível por padrão.

## Reabrir o menu

Minimizar a janela — pelo botão `minimize`, pela `MinimizeKey` (default `LeftControl`) ou por `Window:Hide()` — mostra um botão flutuante com o título da janela. Clicar nele (ou apertar a `MinimizeKey` de novo) reabre o menu. É um diferencial da ExodusUi: a maioria das outras UIs não tem UI de reabrir.

## Dialog / Notify

```lua
ExodusUi:Notify({ Title, Content, Duration = 5, Icon })
Window:Dialog({ Title, Content, Buttons = { { Title, Callback } } })
Dialog:Close()
```

## Tema e assets

```lua
ExodusUi:CreateTheme("MeuTema", {
    Background, Surface, Accent, AccentLight, Text, TextMuted,
    Outline, Success, Warning, Error, Radius, Transparency,
})
```

Tema muda só o visual. Chave desconhecida é ignorada. V1 envia só o tema `Exodus`.

Asset é registrado com `Recolorable` (default `false`). Só asset branco e marcado `Recolorable = true` recebe a cor do tema (`ImageColor3 = Theme.AccentLight`, azul-claro quase branco), aplicada no apply do tema. `Icon` aceita nome de asset registrado (`"exodus.home"`) ou `rbxassetid://...`. Assets embutidos: `exodus.logo`, `exodus.close`, `exodus.check`, `exodus.information`, `exodus.home`, `exodus.settings`, `exodus.chevron`, `exodus.minimize`.

## O que NÃO entra na v1

Animação de UI, key system, analytics, vários temas, catálogo expandido, localização, pacote de ícones externo, módulos do hub.
