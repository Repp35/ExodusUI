<div align="center">
  <img src="https://raw.githubusercontent.com/Repp35/random-/main/images/Ghost_logo.png" width="160" alt="Ghost Inc.">
  <h1>Exodus UI</h1>
  <p>UI Library · Ghost Inc.</p>
  <img src="screen/ghost.png" width="840" alt="Exodus UI no tema Ghost Inc">
</div>

UI lib em Luau para executores.

## Instalação

```luau
local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"))()
```

## Test All

A cada execução e reinício, o exemplo e a biblioteca usam o mesmo commit da `main`. Se a consulta falhar, o exemplo interrompe a execução.

```luau
local http = game:GetService("HttpService")
local url = "https://api.github.com/repos/Repp35/ExodusUI/commits/main?t=" .. DateTime.now().UnixTimestampMillis
local sha = http:JSONDecode(game:HttpGet(url)).sha
assert(type(sha) == "string" and #sha == 40 and sha:match("^%x+$"), "Commit inválido")
assert(loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUI/" .. sha .. "/examples/test-all.luau")))(sha)
```

## Documentação

[API](docs/api.md) · [Exemplos](docs/examples.md) · [Ícones](docs/assets.md) · [Desenvolvimento](docs/development.md)

[Licença MIT](LICENSE) · [Licença Lucide](assets/catalog/LICENSE-Lucide.txt)
