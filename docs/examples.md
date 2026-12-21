# ExodusUi — Exemplos

Exemplo completo em [`examples/basic.luau`](../examples/basic.luau). Demonstração de componentes em [`examples/showcase.luau`](../examples/showcase.luau).

[Teste completo](../examples/test-all.luau) com as abas Teste, Universal, Config e Info. No Studio, coloque o LocalScript em `examples` e o ModuleScript `main` em `dist`, sob a mesma pasta em `StarterPlayerScripts`.

## Window, Tabs e elementos

```lua
local ExodusUi = loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"))()
local Window = ExodusUi:CreateWindow({
    Title = "Exodus",
    SubTitle = "Preferências",
    Font = "BuilderSans",
    Animations = true,
    AutoScale = true,
})
local Main = Window:AddTab({ Title = "Geral", Icon = "exodus.home", Description = "Preferências de uso" })
local Controls = Main:AddSection("Preferências")

Controls:AddCheckbox("Enabled", { Title = "Habilitado", Default = true })
Controls:AddStepper("Amount", { Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2 })
Controls:AddSlider("Volume", { Title = "Volume", Default = 60, Min = 0, Max = 100, Suffix = "%" })
Controls:AddDropdown("Quality", { Title = "Qualidade", Values = { "Baixa", "Média", "Alta" }, Default = "Alta" })
```

`Animations = false` aplica os estados sem transições. `AutoScale` ajusta a escala da janela ao viewport.

## Options

```lua
local enabled = ExodusUi.Options.Enabled:GetValue()
ExodusUi.Options.Enabled:OnChanged(function(value)
    print("Habilitado:", value)
end)
ExodusUi.Options.Enabled:SetValue(false)

-- Mesma coisa por acesso: GetOption devolve o handle, GetWindows as janelas.
local toggle = ExodusUi:GetOption("Enabled")
local windows = ExodusUi:GetWindows()
```

Os controles numéricos armazenam o valor limitado ao intervalo e ajustado ao passo. `OnChanged` recebe o valor normalizado quando ele muda; `Input` confirma o texto ao perder o foco.

## Filtro e grupos recolhíveis

```lua
local Search = Main:AddSection("Busca")
Search:AddInput("Search", {
    Title = "Filtrar",
    Placeholder = "Título do componente…",
    Callback = function(query) Controls:SetFilter(query) end,
})

local Advanced = Main:AddGroup({
    Title = "Avançado",
    Collapsible = true,
    Collapsed = true,
})
Advanced:AddNumber("Limit", { Title = "Limite", Default = 10, Min = 1, Max = 100 })
-- Advanced:SetCollapsed(false)
-- Controls:SetFilter("")
```

O filtro busca títulos dos elementos diretos. Deixe o campo de busca em outra seção para mantê-lo visível.

## Filhos e seletor de cor

```lua
local children = ExodusUi.Options.Enabled:AddChildren()
children:AddColorpicker("Tint", { Title = "Cor", Default = Color3.fromRGB(143, 113, 247) })
children:AddToggle("Details", { Title = "Detalhes" })
```

Abra a seta à esquerda de Habilitado e clique em Cor. Aplicar confirma a cor e a opacidade. Cancelar preserva os valores salvos.

Para manter o controle no mesmo cartão, use `ExodusUi.Options.Enabled:AddInline():AddColorpicker("InlineTint", { Title = "Cor" })`.

## Atalhos

```lua
local shortcut = Controls:AddKeybind("Shortcut", {
    Title = "Atalho",
    Default = Enum.KeyCode.F,
    Mode = "Hold",
    Callback = function(active) print("Ativo:", active) end,
})
shortcut:OnChanged(function(key) print("Tecla:", key.Name) end)
```

`Mode = "Hold"` acompanha pressionar e soltar; `"Toggle"` alterna o estado ao pressionar.

## FooterButtons

`minimize` é o único botão padrão. Botões de fechar e reload pertencem ao script. Reiniciar não é nativo: o script cria o botão, mostra o Dialog e chama `Window:Restart()`. O `Restart()` destrói a UI e chama `OnRestart` (passado no `CreateWindow`) — o reload do script/hub:

```lua
Window:AddFooterButton({
    Id = "close", Title = "Fechar", Icon = "exodus.close",
    Callback = function() Window:Destroy() end,
})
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
-- Window:RemoveFooterButton("reload")
```

## Mini UI e reabrir o menu

```lua
Controls:AddToggle("ShowPanel", { Title = "Mostrar painel" })
local mini = Window:AddMini("Quick", {
    Title = "Habilitado",
    Shape = "panel",
    Bind = "Enabled",
    VisibleWhen = "ShowPanel",
    Callback = function(active) print(active) end,
})
-- mini:Hide()
mini:AddSettings(Advanced, "QuickMini")
-- mini:SetLocked(true)
```

Minis começam ocultas. `Window:Hide()` e `minimize` exibem o botão de reabertura. Clique nele ou use `MinimizeKey` (padrão `LeftControl`) para reabrir.

## Tema, assets e fonte

```lua
ExodusUi:CreateTheme("Roxo", { Accent = Color3.fromRGB(180, 120, 255) })
ExodusUi:SetTheme("Roxo")
Window:SetFont("SourceSans")
ExodusUi:SetFont("BuilderSans") -- padrão das janelas novas
```

Tema controla o visual; fonte e layout são configurados separadamente. Para usar uma imagem branca, registre seu ID válido com `RegisterAsset(nome, imagem, { Recolorable = true })`. Imagens coloridas usam `Recolorable = false`, o padrão.

## Config salva

```lua
ExodusUi:SetConfigFolder("MeuProjeto")
local saved = ExodusUi:SaveConfig("preferences")
local count = ExodusUi:LoadConfig("preferences")
```

A config reúne os valores de `Options`, incluindo cores e teclas. O ambiente precisa oferecer suporte a arquivos.

## Páginas padrão (Info e Config)

```lua
local Info = Window:AddInfoTab({
    Name = "MeuHub", Version = "1.0.0",
    About = "Hub de scripts para Roblox.",
})
-- Info:SetInfoVersion("1.1.0")

local Config = Window:AddConfigTab({
    FileName = "preferences",
    OnSave = function(ok) print("salvou:", ok) end,
    OnLoad = function(count) print("carregadas:", count) end,
    Extra = function(tab)
        tab:AddSection("Links"):AddButton({ Title = "Discord", Callback = function() end })
    end,
})
-- Window:GetTab("Info") -- acha a aba pelo título ou pelo Header
-- Window:GetTabs()      -- todas as abas
```

`AddInfoTab` já traz nome, versão e texto; `AddConfigTab` já traz salvar/carregar e a cor dos textos. `Extra(tab)` adiciona seções, e `SaveButton = false`, `LoadButton = false` ou `Appearance = false` desliga cada padrão da Config.

## Notify e Dialog

```lua
local notification = ExodusUi:Notify({
    Title = "Exodus",
    Content = "Preferências disponíveis.",
    Channel = "toast",
    Duration = 5,
    Animations = true,
})
-- notification.Close()

local dialog = Window:Dialog({
    Title = "Confirmar",
    Content = "Aplicar os valores padrão?",
    Buttons = {
        { Title = "Aplicar", Callback = function() ExodusUi.Options.Amount:SetValue(4) end },
        { Title = "Cancelar" },
    },
})
-- dialog:Close()

Window:Dialog({
    Title = "Aparência", Height = 380,
    Build = function(editor)
        local section = editor:AddSection("Menu")
        section:AddColorpicker("Dialog.Text", {
            Title = "Cor do texto",
            Callback = function(color) Window:SetTextColor(color) end,
        })
    end,
})
```

## Addon opcional (native)

```lua
local Native = require(script.Parent.src.addons.native)
local ability = Native.createAbilityButton(parent, {
    Title = "Ação",
    State = "off",
    Callback = function(on) print(on) end,
})
local lock = Native.createMouseLock({ Key = Enum.KeyCode.F })
```

O addon é carregado como ModuleScript e não faz parte de `dist/main.luau`.
