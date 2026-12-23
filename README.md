<div align="center">
  <img src="https://raw.githubusercontent.com/Repp35/random-/main/images/Ghost_logo.png" width="160" alt="Ghost Inc.">
  <h1>Exodus UI</h1>
  <p>UI Library · Ghost Inc.</p>
</div>

UI lib em Luau para executores, com componentes reutilizáveis, temas personalizáveis e animações. Suporta mouse, teclado, toque e gamepad.

## Instalação

```luau
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"))()
local janela = UI:CreateWindow("Áudio")
janela:AddToggle("Som", print)
janela:AddSlider("Volume", { Min = 0, Max = 100, EnabledWhen = "Som" })
```

## Documentação

[API](docs/api.md) · [Exemplos](docs/examples.md) · [Ícones](docs/assets.md) · [Desenvolvimento](docs/development.md)

[Licença MIT](LICENSE) · [Licença Lucide](assets/catalog/LICENSE-Lucide.txt)
