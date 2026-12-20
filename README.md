# ExodusUI

Biblioteca Luau para interfaces de experiências próprias no Roblox. Inclui janelas adaptativas, páginas, controles, Mini UIs vinculadas, diálogos, notificações e um catálogo de ícones.

## Instalação no Roblox Studio

1. Crie uma pasta `ExodusUi` em `ReplicatedStorage`. Instale `init.luau` como o ModuleScript `init`, com a árvore `src/` ao lado. Cada arquivo Luau de `src/` vira um ModuleScript com o nome do arquivo sem extensão.
2. Para usar a distribuição em arquivo único, instale o conteúdo de `dist/main.luau` no ModuleScript `init`. Os dois formatos expõem a mesma API.
3. Em um LocalScript, importe a biblioteca e monte a janela. O painel começa recolhido e o lançador o abre.

```luau
local ExodusUI = require(game:GetService("ReplicatedStorage").ExodusUi.init)
local ui = ExodusUI.new()

ui:CreateWindow({
  Title = "Preferências",
  Build = function(window)
    local page = window:AddTab({ Title = "Geral", Icon = "exodus.home" })
    local section = page:AddSection("Áudio")
    local enabled = section:AddToggle("Sound", { Title = "Som", Default = true })
    section:AddSlider("Volume", { Title = "Volume", Default = 60, Suffix = "%" })
    window:AddMini("Sound", { Title = "Som", Bind = enabled, Visible = true })
  end,
})
```

`Build(window, ui)` também é a receita usada por **Reiniciar**. Para abrir a janela por código após montar os controles, chame `window:Show()`.

- [API e migração](docs/api.md)
- [Exemplos e roteiro de verificação no Studio](docs/examples.md)
- [Catálogo e processamento dos assets](assets/README.md)

## Build e testes

```sh
python3 tools/build-dist.py
python3 tools/build-dist.py --check
python3 tools/test.py
```

Os testes usam o Luau CLI no `PATH` ou indicado por `LUAU`. A suíte executa a fonte modular, o bundle e os três exemplos em um modelo determinístico. Use `tools/render-test-all.py` com o `r-interface` para capturar o TestAll e repetir as interações em desktop e toque. [Validação visual](docs/examples.md#validação-visual-com-r-interface)

[MIT](LICENSE)
