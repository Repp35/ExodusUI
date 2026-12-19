# ExodusUi — Exemplos

Exemplo mínimo completo em [`examples/basic.luau`](../examples/basic.luau).

## Janela + tabs + elementos

```lua
local Window = ExodusUi:CreateWindow({ Title = "Meu Jogo", NavLimit = 8 })
local Main = Window:AddTab({ Title = "Main", Icon = "exodus.home" })
local Combat = Main:AddSection("Combat")

local farm = Combat:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Default = false,
    Callback = function(on) print("AutoFarm:", on) end,
})
print(farm:GetValue())       -- false
farm:SetValue(true)          -- liga e dispara o Callback
farm:OnChanged(function(on) print("mudou:", on) end)
```

## O jogo sincroniza estado por `Options`

```lua
-- Ler o estado atual de qualquer elemento, de qualquer lugar:
local speed = ExodusUi.Options.WalkSpeed:GetValue()
-- Escrever estado (atualiza o elemento na tela e dispara OnChanged):
ExodusUi.Options.WalkSpeed:SetValue(50)
-- Reagir a mudança:
ExodusUi.Options.AutoFarm:OnChanged(function(on)
    print("AutoFarm agora:", on)
end)
```

Nenhuma lógica de jogo vive na UI: o jogo só lê/escreve `Options` e reage com `OnChanged`.

## FooterButtons: fechar e reload são do script

A UI não tem fechar/reload nativos. O script cria esses botões com o próprio callback:

```lua
Window:AddFooterButton({
    Id = "close", Title = "Close", Icon = "exodus.close",
    Callback = function() Window:Destroy() end,
})
Window:AddFooterButton({
    Id = "reload", Title = "Reload", Icon = "exodus.settings",
    Callback = function()
        -- reload do jogo aqui (recarregar o script do jogo, etc.)
        print("Reload do jogo")
    end,
})
-- Remover: Window:RemoveFooterButton("reload")
-- Trocar todos de uma vez: Window:SetFooterButtons({ {...}, {...} })
```

Só o `minimize` tem comportamento padrão quando vem sem `Callback`. `close`/`reload` sem `Callback` não fazem nada.

## Mini UI + reabrir o menu

```lua
local mini = Window:AddMini("FarmMini", {
    Title = "Farm",
    Icon = "exodus.home",
    Size = 48,
    Callback = function() print("mini clicada") end,
})
mini:Show()   -- minis começam ocultas; só aparecem por ação do jogador
mini:Hide()
mini:Toggle()
mini:SetLocked(true)
```

Minimizar a janela (`MinimizeKey`, default `LeftControl`, ou o botão `minimize`) mostra o botão flutuante de reabrir o menu. Apertar a tecla de novo (ou clicar no botão) reabre.

## Tema, logo e fonte

```lua
ExodusUi:CreateTheme("Roxo", { Accent = Color3.fromRGB(180, 120, 255) })
ExodusUi:SetTheme("Roxo")

ExodusUi:RegisterAsset("logo", "rbxassetid://123456789", { Recolorable = true })
ExodusUi:SetLogo("logo")            -- default das janelas novas
Window:SetLogo("logo")              -- troca em runtime
Window:SetFont(Enum.Font.Gotham)    -- fonte inválida cai para Gotham
```

## Config salva

```lua
ExodusUi:SaveConfig("default")   -- salva Options em ExodusUi/default.json
ExodusUi:LoadConfig("default")   -- carrega e aplica; sem arquivo, não faz nada
ExodusUi:SetConfigFolder("MeuJogo")
```

## Notify e Dialog

```lua
ExodusUi:Notify({ Title = "Pronto", Content = "Carregado.", Duration = 5 })
local dialog = Window:Dialog({
    Title = "Confirmar",
    Content = "Resetar as configurações?",
    Buttons = {
        { Title = "Sim", Callback = function() print("reset") end },
        { Title = "Não" },
    },
})
-- dialog:Close()
```

## Addon opcional (native)

```lua
-- O addon vive em src/addons/native.luau (carregue como ModuleScript):
local Native = require(script.Parent.src.addons.native)
local ability = Native.createAbilityButton(parent, {
    Title = "Auto Click",
    State = "off",
    Callback = function(on) print(on) end,
})
local lock = Native.createMouseLock({ Key = Enum.KeyCode.F })
```

O addon não vai no `dist/main.luau` — só carrega se o usuário pedir.
