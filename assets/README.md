# Recursos visuais

## Marca, ícones e atlas

A marca padrão `exodus.logo` reproduz o fantasma fornecido no briefing. `WindowConfig.Logo`, `ui:SetLogo` e `window:SetLogo` aceitam um nome registrado ou uma imagem da experiência.

Os ícones padrão usam traços do Lucide 0.468.0 convertidos em `Path2D`. A mesma família cobre navegação, ações, estados e controles. Os traços seguem a cor do tema e são desenhados localmente ao montar o controle. Use `ui:GetAssetNames()` para consultar o catálogo instalado. [Licença dos ícones](LUCIDE-LICENSE.txt)

`exodus.activity` usa um atlas PNG com os 64 quadros originais de 44 × 44 px e duração total de 1,92 s. `Animate = false` e a preferência por movimento reduzido mantêm o primeiro quadro do mesmo atlas. A biblioteca só avança os quadros enquanto o recurso está visível.

A marca e o atlas usam os pixels de `ghost-logo.png` e `activity.png` comprimidos com Zstandard. A biblioteca decodifica cada imagem no primeiro uso e compartilha sua textura na instância. Se `EditableImage` estiver indisponível, o lançador exibe o rótulo **Menu** e continua interativo. Para exibir a mesma marca nessa condição, importe `ghost-logo.png` na experiência e associe o ID com `ui:SetAsset("exodus.logo", "rbxassetid://...")`. [Documentação de EditableImage](https://create.roblox.com/docs/reference/engine/classes/EditableImage)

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

| Saída | Origem no ZIP fornecido | Antes | PNG otimizado |
| --- | --- | ---: | ---: |
| `ghost-logo.png` | `branding/ghost-logo.png` | 1.257.369 B | 3.764 B |
| `activity.png` | WebP animado em `assets/` | 99.152 B | 27.747 B |
| `optional/` | 158 PNGs em `assets/` | 1.159.781 B | 630.010 B |

A geração preserva os originais. A marca é dimensionada para 144 × 112 px. A marca e o atlas usam paleta com alfa. Os PNGs opcionais usam compressão sem perda.

```sh
python3 tools/build-assets.py /caminho/para/o/pacote-descompactado
python3 tools/build-icons.py /caminho/para/lucide-0.468.0/icons
python3 tools/build-dist.py
```

O gerador de imagens usa Pillow, `zopfli` e `zstandard`. O conversor SVG usa `svgpathtools`. O build do código Luau e a suíte utilizam as saídas já geradas.
