# ExodusUI

Biblioteca Luau para interfaces de experiências próprias no Roblox. Inclui janelas adaptativas, páginas, controles, Mini UIs vinculadas, diálogos, notificações e um catálogo de ícones.

## Instalação (loadstring para executor)

Código por loadstring via HttpGet, imagens via http (`rbxassetid://`). Nada de `require`, nada de instalar no Roblox Studio.

```luau
local ExodusUI = loadstring(game:HttpGet(
  "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
))()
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
- [Exemplos e roteiro de verificação](docs/examples.md)
- [Catálogo e processamento dos assets](assets/README.md)

## Build e testes

```sh
python3 tools/build-dist.py
python3 tools/build-dist.py --check
python3 tools/test.py
```

Os testes usam o Luau CLI no `PATH` ou indicado por `LUAU`. A suíte executa a fonte modular, o bundle e os três exemplos em um modelo determinístico. Use `tools/render-test-all.py` com o `r-interface` para capturar o TestAll e repetir as interações em desktop e toque. [Validação visual](docs/examples.md#validação-visual-com-r-interface)

[MIT](LICENSE)
