# Rework da ExodusUI 1.3

Implementado no checkout de `Repp35/ExodusUi` a partir da revisão `27936498c848315d6e13c4ae0f21a2eb0badd166`. Os casos do briefing foram usados como regressões, junto com problemas encontrados na auditoria dos módulos de interface, estado, assets e distribuição.

## Mudanças e evidências

| Requisito | Implementação | Verificação |
| --- | --- | --- |
| Mini UIs, requisitos 6.1 e 6.2 | Compacta quadrada de 48 × 48 px com raio de 13 px. O painel grande anima apenas o botão pressionado. Arraste, formas explícitas, aparência e visibilidade continuam configuráveis. | Pressionamento do painel no renderizador e contratos de geometria, cancelamento de gesto e vínculo no modelo. |
| Seletor de cor, requisito 6.3 | Trilha quadriculada com gradiente alfa da cor selecionada. Prévia, cursor, HEX e porcentagem usam o mesmo rascunho. Aplicar confirma cor e transparência numa operação. | Extremos 0% e 100%, confirmação, cancelamento e emissão única exercitados. |
| Filhos, avançados e rolagem, requisitos 6.4 a 6.6, 6.9 e 6.10 | Corpo medido independentemente da altura animada. Expansão e hitboxes compartilhadas. Superfícies internas com contraste próprio, sem contorno de bloqueio. Padding final incluído no canvas. Bloqueios próprio e herdado têm fontes distintas. | Inspeção renderizada de filhos bloqueados e compartilhados, rolagem por toque e inserção de avaliação com 20 estrelas. A suíte exercita remoção e reversão da expansão. |
| Modais e estrelas, requisitos 6.7 e 6.8 | Shell com conteúdo rolável e faixa de ações acolchoada. Grade de estrelas usa toda a largura útil, quebra conforme a largura e reserva a margem inferior. | Contratos da faixa de ações, modais aninhados, grade larga e estreita e margem final. |
| Camadas e ciclo de vida, requisitos 6.11 a 6.14 | Famílias de ScreenGui montadas no `PlayerGui`, com auxiliares abaixo do painel e popovers e modais acima. Info usa o mesmo ícone nas duas posições. Fechar e Reiniciar usam a Confirm Box na topbar. A janela monta recolhida. Reiniciar aguarda a saída e a limpeza antes de criar outra instância. | Camadas, cancelamento, reversão de abertura, limpeza imediata durante transição e ausência de raízes antigas na remontagem verificados no modelo. |
| Estado, API, responsividade e desempenho | IDs, temas, assets e overlays por instância. Visibilidade e filtro independentes. Dropdowns e segmentados atualizam opções no lugar. Gestos rastreiam um ponteiro e resize começa após retenção sem deslocamento. O relógio de sprites só fica ligado quando há sprites visíveis. | Casos de estado, entradas repetidas, múltiplos toques simulados, navegação compacta, 100 ciclos de criação e remoção, assinaturas, descarte e relógio compartilhado. |

## Compatibilidade

- O ponto de entrada recomendado é um ModuleScript cliente. `Visible = true` da versão anterior migra para `window:Show()` após a montagem. O novo tamanho é adaptado pela área segura e pelos limites da janela.
- Para reiniciar sem perder as páginas da aplicação, a biblioteca usa `Build(window, ui)` ou um handler explícito. Sem receita para reconstruir as janelas, o botão permanece desabilitado até registrar o handler. `Destroy(true)` mantém um caminho síncrono para desmontagem do host.
- A persistência usa um provedor `Save/Load`, com leitura do formato JSON anterior. O acabamento acrílico é um gradiente de superfície. A marca padrão usa a imagem do fantasma comprimida. Se `EditableImage` estiver indisponível, o botão continua interativo com o rótulo **Menu**.

## Validação executada

- `python3 tools/build-dist.py --check` passou. A minificação reduz o código agregado de 333.564 para 273.830 bytes antes do cabeçalho. A distribuição completa passa de 260.702 para 274.877 bytes e incorpora os pixels comprimidos da marca e do atlas de 64 quadros.
- `LUAU=<luau> python3 tools/test.py` passou executando os módulos-fonte e o bundle. Os três exemplos rodaram nas duas modalidades. A suíte cobre registro de IDs, controles, stack e canvas, estados, animações, modais, camadas, gestos, assets, armazenamento e limpeza.
- `luau-compile --null` passou para os módulos, exemplos, suíte e distribuição. A análise `luau-lsp` com definições Roblox e mapa Rojo passou sem diagnósticos de código. `git diff --check` também passou.
- A logo passou de 1.257.369 para 3.764 bytes e o atlas de atividade de 99.152 para 27.747 bytes. Os 158 PNGs opcionais passaram de 1.159.781 para 630.010 bytes e foram conferidos pixel a pixel. [Catálogo](../assets/README.md)
- A experiência TestAll em `.rbxlx` foi gerada com Rojo e os ModuleScripts e LocalScript foram conferidos contra o checkout.
- O `r-interface` 0.32.0 executou o TestAll em desktop de 1.000 × 740 px, toque em retrato de 390 × 844 px e toque em paisagem de 844 × 390 px. As capturas foram inspecionadas e as árvores registraram a faixa de ações dos modais, a pilha de sobreposições, a mudança de orientação da navegação após redimensionar e o estado recolhido após reiniciar. A sequência de 14 quadros verificou a reversão de abrir, recolher e reabrir.

A validação visual foi executada no emulador `r-interface`. Medições de frame e memória em dispositivos reais dependem de uma sessão do Roblox Studio. [Exemplos e roteiro](examples.md)
