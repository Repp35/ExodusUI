# ExodusUi v1.1 — Revisão técnica

Documento exclusivo para revisão da entrega. A referência pública está em [api.md](api.md), [examples.md](examples.md) e nos scripts de [exemplo](../examples/).

## Escopo

Base: `43d4c96`. A entrega mantém o fluxo `CreateWindow → AddTab → AddSection → elementos` e os IDs em `ExodusUi.Options`. Nenhum componente foi removido.

## Funcionalidades e API

- `AddCheckbox(id, config)`: seleção booleana compacta.
- `AddStepper(id, config)`: entrada numérica com botões de incremento e decremento.
- `Section:SetFilter`, `Group:SetFilter` e `Row:SetFilter`: busca por título nos elementos diretos.
- `SetCollapsed` e `IsCollapsed` em Section e Group; `Collapsible` e `Collapsed` na criação de grupos.
- `CreateWindow({ Animations, AutoScale })`: transições opcionais e ajuste ao viewport.
- Config com serialização de `Color3` e `Enum.KeyCode`.

`SetValue` armazena o valor normalizado. Atribuições escalares que mantêm o mesmo valor não repetem `OnChanged`. Em Keybind, `Callback` recebe a ativação booleana e `OnChanged` recebe a tecla. Essas diferenças de comportamento merecem atenção em scripts integradores.

## Acabamento visual

- Identidade Exodus em roxo e rosa, com layout de navegação lateral e rodapé.
- Transições curtas em toggles, progresso, navegação, reabertura e overlays; feedback de hover nos cards.
- Títulos com espaço reservado aos controles e truncamento.
- Listas de dropdown com altura limitada e rolagem.
- Fontes aplicadas aos textos e controles da janela.
- Atualização visual de cores, transparência, raios e assets elegíveis ao aplicar tema.

## Estrutura, performance e correções

- `src/core/scope.luau` associa conexões, callbacks de pintura e estado ao ciclo de vida do container.
- `src/core/motion.luau` gerencia tweens substituíveis e seu descarte; não usa loop por frame.
- Lifetimes liberam filhos descartados; notificações cancelam tarefas pendentes.
- Famílias de fonte resolvidas são mantidas em cache.
- Selecionar uma aba atualiza a navegação sem repintar todos os elementos.
- O gerador preserva espaços e conteúdo de strings na minificação.
- Assets coloridos usam multiplicador branco; apenas imagens registradas como recoloríveis recebem a cor do tema.
- A guarda de reload reconhece Instances do Roblox e remove GUIs órfãs.
- Fontes usam `Font.new` e enums disponíveis; montagem da janela inclui fallback para PlayerGui.

## Garantias de produto

- Reexecutar a library destrói a instância anterior.
- `minimize` é o único botão nativo; fechar e reload exigem callbacks do script.
- Tema permanece visual (cor, transparência, blur, raio); fonte é configurada separadamente. `AutoScale` ajusta o layout ao viewport e os aliases de tema mudam o efeito de `CreateTheme` — layout e tema não são totalmente independentes.
- Minis começam ocultas e são exibidas por ação explícita.
- A library desenha controles e sincroniza estado; não inclui key system, analytics ou lógica de jogo.

## Documentação e exemplos

- `docs/api.md` descreve a API disponível e seus contratos.
- `docs/examples.md` demonstra componentes, filtros, grupos, atalhos, configs e overlays.
- `examples/basic.luau` reúne um fluxo de preferências com abas e mini UI.
- `examples/showcase.luau` oferece uma demonstração para revisão como LocalScript com ModuleScripts.

## Validação

Comandos:

```sh
python3 tools/build-dist.py --check
LUAU=/caminho/para/luau python3 tools/test.py
```

A suíte cobre normalização, controles desabilitados, hold de atalhos, assets, fontes, filtros, grupos, IDs duplicados, liberação de conexões e pinturas em 100 ciclos, limpeza de Options, overlays e reload.

A compilação Luau cobre fonte, exemplos e bundle. O `dist/main.luau` é produzido exclusivamente por `tools/build-dist.py`.

## Pendências de revisão no Roblox

A suíte usa um modelo determinístico do runtime, sem renderização. Conferir no Studio:

- Aparência, legibilidade, recorte e rolagem em telas pequenas.
- Animações e interações com mouse, toque e gamepad.
- Arraste, minimizar, reabrir e mini UI.
- Config em ambiente com suporte a arquivos; blur e assets no ambiente de destino.

Não há medição de FPS, memória do motor ou benchmark entre bibliotecas nesta entrega.
