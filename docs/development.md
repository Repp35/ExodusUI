# Desenvolvimento

| Caminho | Responsabilidade |
| --- | --- |
| `init.luau` | API pública e ciclo da biblioteca |
| `src/core` | Ambiente, conexões, animações, atalhos e perfis |
| `src/foundation` | Medidas, distribuição dos controles, estado e expansão |
| `src/theme` | Paletas, registro de imagens e cache |
| `src/ui` | Janela, navegação, controles, minis e diálogos |
| `src/addons` | Integrações opcionais |
| `examples` | Exemplos executáveis |
| `dist/main.luau` | Pacote gerado pelo build |

## Como alterar um controle

Use as medidas de `spec.luau`. O cartão básico soma título, descrição e duas margens verticais. `Layout.labels` reserva a largura do controle, `Layout.field` reposiciona campos em cartões estreitos e `Layout.column` divide a largura descontando os intervalos. Em pares, o contorno pertence ao cartão externo.

Vincule eventos com `Lifetime:connect` e registre a limpeza com `Lifetime:onDestroy`. Use `Motion:to` para animar uma propriedade e `Motion.reveal` para uma superfície. Em transições com escala própria, sincronize os contornos com `Motion.edges`.

## Testes locais

```sh
python3 tools/build-dist.py
LUAU=/caminho/para/luau python3 tools/test.py
```

Os testes executam o pacote minificado com um modelo de eventos do Roblox. Verificam também o catálogo, o exemplo completo e a correspondência do pacote com o código-fonte.

## Validação no executor

1. Abra `examples/showcase.luau` com cache vazio e depois com cache preenchido. Confira se os ícones mantêm tamanho e cor.
2. Alterne entre Exodus, Dark e Light. Confira rótulos, seleção, campos, diálogos e minis.
3. Arraste a janela até cada borda, solte e gire o aparelho. Confira se a barra de título e a mini continuam acessíveis.
4. Procure “saída” com o cartão de áudio fechado. Selecione o resultado e confira a expansão e a rolagem.
5. Feche o seletor de cor dentro de um diálogo e destrua a janela durante a abertura. Confira se há contornos soltos.
6. Salve um perfil, marque o carregamento automático e execute novamente. Teste as teclas com um campo em foco e com um controle conectado.

O modelo local não mede FPS, contraste, tempo de rede ou renderização de vídeo e objetos 3D.
