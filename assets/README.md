# Recursos visuais

## Marca e ícones

A marca padrão `exodus.logo` é o fantasma em vetor (mesmo desenho da logo), desenhado localmente — sem download, sem base64, sem `EditableImage`. Para usar a logo PNG, suba `ghost-logo.png` no Roblox e associe o ID com `ui:SetAsset("exodus.logo", "rbxassetid://...")`. `WindowConfig.Logo`, `ui:SetLogo` e `window:SetLogo` aceitam um nome registrado ou uma imagem da experiência.

Os ícones padrão usam traços do Lucide 0.468.0 convertidos em `Path2D`. A mesma família cobre navegação, ações, estados e controles. Os traços seguem a cor do tema e são desenhados localmente ao montar o controle. Use `ui:GetAssetNames()` para consultar o catálogo instalado. [Licença dos ícones](LUCIDE-LICENSE.txt)

`exodus.activity` é um ícone em vetor. Atlas animado só funciona com imagem registrada por `rbxassetid://` e descritor `Animation` (veja abaixo). `Animate = false` e a preferência por movimento reduzido mantêm o primeiro quadro do atlas. A biblioteca só avança os quadros enquanto o recurso está visível.

## Imagens da experiência

```luau
ui:RegisterAsset("projeto.marca", "rbxassetid://123456789", { Recolorable = false })
ui:RegisterAsset("projeto.animacao", "rbxassetid://123456790", {
  Fallback = "rbxassetid://123456791",
  Animation = { FrameSize = Vector2.new(24, 24), Columns = 8, FrameCount = 32, FPS = 16 },
})
```

Os 158 PNGs de `assets/optional/` conservam os nomes, as dimensões e os pixels fornecidos. Importe na experiência apenas os arquivos que pretende usar e registre os IDs com um prefixo próprio. `RegisterAsset` armazena os metadados. A imagem é solicitada quando um componente a usa, com uma solicitação compartilhada por URI na instância. O prefixo `exodus.` é reservado ao catálogo nativo. `SetAsset` permite substituir um recurso explicitamente. `Fallback` aceita uma segunda URI fornecida pela experiência. Use `Recolorable = true` para uma imagem monocromática receber a cor de destaque.

## Proveniência e tamanhos

Os arquivos em `assets/` são fonte/referência e **não** são carregados pela biblioteca: `ghost-logo.png` (logo da marca, 3.764 B) e `activity.png` (27.747 B) ficam no repo como arquivos, e os 158 PNGs de `optional/` são um catálogo opcional — importe na experiência só os que for usar e registre os IDs.

```sh
python3 tools/build-icons.py /caminho/para/lucide-0.468.0/icons
python3 tools/build-dist.py
```

O conversor SVG usa `svgpathtools`. O build do código Luau e a suíte utilizam as saídas já geradas.
