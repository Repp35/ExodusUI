# ExodusUi

Biblioteca de interfaces em Luau para executores com suporte a teclado, mouse, controle e toque.

```luau
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"))()
local window = UI:CreateWindow({ Title = "Exodus" })
local page = window:AddTab({ Title = "Início", Icon = "exodus.home" })
local sound = page:AddSection("Áudio")
sound:AddToggle("Enabled", { Title = "Ativar som", Default = true })
sound:AddSlider("Volume", { Title = "Volume", Min = 0, Max = 100, EnabledWhen = "Enabled" })
window:AddConfigTab()
```

O endereço acima acompanha a `main`. Para manter uma integração na mesma versão, substitua `main` pelo SHA do commit que você testou.

- [API](docs/api.md) e [exemplos por recurso](docs/examples.md)
- [Demonstração com pesquisa, gráfico, mini e componente próprio](examples/showcase.luau)
- [Catálogo de PNGs](docs/assets.md)
- [Estrutura, testes e validação visual](docs/development.md)

O carregamento usa `loadstring` e `HttpGet`. PNGs locais precisam de `writefile` e `getcustomasset` ou `getsynasset`. Sem imagem disponível, o espaço do ícone fica vazio. Perfis usam arquivos JSON na pasta configurada.

[Licença MIT](LICENSE) · [Licença dos ícones Lucide](assets/catalog/LICENSE-Lucide.txt)
