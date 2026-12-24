# Exodus UI — Desenvolvimento

| Caminho | Responsabilidade |
| --- | --- |
| `init.luau` | API pública e ciclo da biblioteca |
| `src/core` | Ambiente, conexões, animações, atalhos e perfis |
| `src/foundation` | Medidas, distribuição dos controles, estado e expansão |
| `src/theme` | Paletas, registro de imagens e cache |
| `src/elements/base.luau` | Cartões, estado comum, eventos e ciclo de vida dos componentes |
| `src/elements` | Entradas, ações, seleção, dropdown, conteúdo e dados |
| `src/ui/elements.luau` | Registro das fábricas usadas pela API de abas |
| `src/ui/viewport.luau` | Arraste, limites, escala, maximização e redimensionamento |
| `src/ui/pages.luau` | Páginas prontas de configuração e informações |
| `src/ui` | Janela, navegação, abas, minis e diálogos |
| `src/addons` | Módulos opcionais fora do bundle |
| `examples` | Exemplos executáveis |
| `dist/main.luau` | Pacote distribuído, gerado pelo build |

## Como alterar um controle

`Layout.stack` organiza páginas, seções, grupos e listas. Por padrão, a distância entre itens também define as margens da lista. O conteúdo mantém sua altura natural. `Expand` anima o recorte dessa altura com um tween de tamanho. A altura natural volta a ser automática no fim da abertura. A seta gira separadamente. Evite percorrer os filhos a cada quadro.

Use `Pointer.activate` para botões e `Pointer.dismissible` para dispensar superfícies abertas com um toque externo. A decisão ocorre ao soltar. Um movimento que alcança o limite continua sendo arraste mesmo se voltar ao ponto inicial. `Controls.drag` aplica o mesmo limite às janelas. Sliders, seletores de cor e redimensionamento usam `Pointer.drag` para permitir ajustes finos.

`Layout.bind` distribui o título, a descrição, a seta e os controles conforme a largura disponível. A medida usa coordenadas locais, antes da escala da janela. `Layout.column` divide o espaço das linhas descontando os intervalos. Em pares, o contorno pertence ao cartão externo.

Vincule eventos com `Lifetime:connect` e registre a limpeza com `Lifetime:onDestroy`. Use `motion:to` para animar uma propriedade. `motion:fade` aplica a opacidade diretamente a textos, imagens, fundos e contornos. O parâmetro `step` permite sincronizar a altura ou a escala com o fade. As durações ficam em `Motion.Duration`.

## Testes locais

```sh
python3 tools/build-dist.py
LUAU=/caminho/para/luau python3 tools/test.py
```

Os testes executam o pacote minificado com um modelo de eventos do Roblox. A suíte simula a entrada quadro a quadro, mede as bordas em listas verticais e inverte uma expansão em andamento. Também verifica o catálogo, o exemplo completo e a correspondência do pacote com o código-fonte.

## Validação visual

1. Abra `examples/test-all.luau`. Confira a entrada desde o primeiro quadro, o contorno das estrelas e a margem do último filho antes e depois de recolher a lista.
2. Abra `examples/showcase.luau` com cache vazio e depois com cache preenchido. Confira se os ícones mantêm tamanho e cor.
3. Alterne entre Exodus, Dark e Light. Confira rótulos, seleção, campos, diálogos e minis.
4. Arraste a janela até cada borda, solte e gire o aparelho. Confira se a barra de título e a mini continuam acessíveis.
5. Procure “saída” com o cartão de áudio fechado. Selecione o resultado e confira a expansão e a rolagem.
6. Feche o seletor de cor dentro de um diálogo e destrua a janela durante a abertura. Confira se há contornos soltos.
7. Salve um perfil, marque o carregamento automático e execute novamente. Teste as teclas com um campo em foco e com um controle conectado.

O modelo local não mede FPS, contraste, tempo de rede ou renderização de vídeo e objetos 3D.
