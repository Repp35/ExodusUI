<div align="center">
  <img src="assets/ghost-logo.png" width="100" alt="Exodus">
  <h1>Exodus UI</h1>
  <p>UI Library · Ghost Inc.</p>
</div>

UI lib em Luau com componentes reutilizáveis, temas personalizáveis e animações. Suporta mouse, teclado, toque e gamepad.

## Instalação

No Roblox Studio, copie o conteúdo de [`dist/main.luau`](dist/main.luau) para um ModuleScript chamado `ExodusUI` em `ReplicatedStorage`.

Em um LocalScript:

```luau
local ExodusUI = require(game:GetService("ReplicatedStorage"):WaitForChild("ExodusUI"))

local window = ExodusUI:CreateWindow("Exodus")
window:AddToggle("Exemplo", print)
```

## Documentação

[API](docs/api.md) · [Exemplos](docs/examples.md) · [Ícones](docs/assets.md) · [Desenvolvimento](docs/development.md)

[Licença MIT](LICENSE) · [Licença Lucide](assets/catalog/LICENSE-Lucide.txt)
