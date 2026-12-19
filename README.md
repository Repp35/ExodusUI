# ExodusUi

UI library para Roblox, simples e direta. Um tema (`Exodus`), poucos componentes, um jeito só de fazer cada coisa.

## Uso

```lua
local ExodusUi = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
))()

local Window = ExodusUi:CreateWindow({ Title = "Exodus" })
local Tab = Window:AddTab({ Title = "Main", Icon = "exodus.home" })
local Section = Tab:AddSection("Combat")

Section:AddToggle("AutoFarm", {
    Title = "Auto Farm",
    Default = false,
    Callback = function(on) print(on) end,
})
```

Exemplo completo em [`examples/basic.luau`](examples/basic.luau). API completa em [`docs/api.md`](docs/api.md).

## Conceitos

- **Window** — `CreateWindow`, `AddTab`, `SelectTab`. Botões de baixo são FooterButtons normais: o único padrão é `minimize` (removível e trocável). **Não há botão nativo de fechar nem de reload** — fechar/reload pode dessincronizar script e UI e carregar a UI duas vezes. O script cria esses botões via `AddFooterButton` / `SetFooterButtons` / `RemoveFooterButton`, com o próprio callback (fechar via `Window:Destroy()`).
- **Não roda duas vezes** — executar o loadstring de novo destrói a instância anterior limpo (janelas, minis, notificações, conexões e `Options`) antes de criar a nova, no padrão das UIs famosas (Fluent/Rayfield). Só existe uma instância ativa por vez.
- **Elementos com estado** — `Id` como primeiro argumento, entram em `ExodusUi.Options[Id]`. Todo handle tem `Value`, `GetValue()`, `SetValue(v)`, `OnChanged(fn)`, `SetTitle(t)`, `SetVisible(b)`, `SetEnabled(b)`, `Destroy()`. O jogo sincroniza estado pela Window e por `Options` — nenhuma lógica de jogo vive na UI.
- **Tema** — só o `Exodus` na v1. `CreateTheme(name, tokens)` registra um tema, `SetTheme(name)` aplica. Logo e fonte trocam em runtime (`Window:SetLogo` / `Window:SetFont`, ou `ExodusUi:SetLogo` / `ExodusUi:SetFont` como default).
- **Assets** — `RegisterAsset(name, image, { Recolorable = true })`. Só asset branco e marcado `Recolorable` recebe a cor do tema (`AccentLight`, azul-claro quase branco). Asset colorido nunca é tingido.
- **Mini UIs e reabrir o menu** — `Window:AddMini(id, config)` cria minis flutuantes que começam ocultas e só aparecem por ação do jogador (`Show` / `Hide` / `Toggle`). Minimizar a janela (botão `minimize` ou `MinimizeKey`) mostra um botão flutuante para reabrir o menu. A maioria das outras UIs não tem isso — é um diferencial da ExodusUi.
- **Config** — `SaveConfig(name)` / `LoadConfig(name)` salvam os Values de `Options` em `<pasta>/<nome>.json` (pasta default `ExodusUi`, trocável com `SetConfigFolder`).

## dist

`dist/main.luau` é gerado — **não se edita na mão**. Rode `python3 tools/build-dist.py` para regenerar a partir de `src/` + `init.luau` (com minificação). No GitHub, a Action `.github/workflows/build-dist.yml` regenera e commita o `dist` sozinha sempre que `src/` ou `init.luau` mudam na `main`.

## O que não tem na v1

Animação, key system, analytics, vários temas e catálogo expandido. Veja [`docs/api.md`](docs/api.md).

## Licença

MIT — veja [`LICENSE`](LICENSE).
