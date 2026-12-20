# Exemplos da ExodusUI

Instale a biblioteca em `ReplicatedStorage.ExodusUi.init` conforme o [README](../README.md). Execute cada exemplo como LocalScript em `StarterPlayerScripts`. Eles criam instâncias independentes da biblioteca.

| Arquivo | Demonstração |
| --- | --- |
| [basic.luau](../examples/basic.luau) | Filtro de títulos, preferências, controles básicos, grupo avançado, Mini e notificação. |
| [showcase.luau](../examples/showcase.luau) | Controles de preferência, tintas, progresso, conteúdo estático, atalhos e diálogo. |
| [test-all.luau](../examples/test-all.luau) | Catálogo completo, pares e linhas, filhos aninhados, quatro formas de Mini, vínculo e visibilidade, atlas, armazenamento, Info dinâmica, resize, confirmações e reinício. |

## Salvar e carregar preferências

Um provedor recebe JSON da biblioteca. O exemplo completo usa memória no cliente. Para persistir entre sessões, conecte um provedor da experiência e valide a operação no servidor.

```luau
local values = {}
ui:SetStorage({
  Save = function(_, folder, name, json)
    values[folder .. "/" .. name] = json
    return true
  end,
  Load = function(_, folder, name)
    return values[folder .. "/" .. name]
  end,
})
ui:SaveConfig("preferencias")
ui:LoadConfig("preferencias")
```

## Vincular a Mini e alterar conteúdo

```luau
local toggle = section:AddToggle("Audio", { Title = "Áudio", Default = true })
local mini = window:AddMini("Audio", { Title = "Áudio", Bind = toggle, Visible = true })
local info = window:GetPage("Info"):AddSection("Sessão")
local note = info:AddDisplay({ Title = "Estado", Content = "Pronto", Icon = "exodus.information" })

local unsubscribe = toggle:Subscribe(function(value)
  note:SetValue(value and "Áudio ligado" or "Áudio desligado")
end)
window:Own(unsubscribe)
mini:SetState(false)
```

## Validação visual com r-interface

Execute o renderizador com o conteúdo de fontes do Roblox Studio. O roteiro monta o `examples/test-all.luau` com a fonte modular, executa entradas temporizadas e salva PNGs e árvores de layout por cenário. A sequência de transições registra cada quadro e seus estados de layout.

```sh
python3 tools/render-test-all.py --renderer /caminho/para/r-interface \
  --content /caminho/para/o/conteudo-do-roblox --output /caminho/para/as-capturas
```

Use `--case 06-celular` para repetir apenas o caso de toque em retrato. Use `--no-png` para obter as árvores, sem renderizar imagens.

## Roteiro de validação no Studio

1. Execute o TestAll com **Play**. Abra pelo fantasma, recolha e reabra rapidamente. Acione Fechar e Reiniciar, primeiro cancelando. Depois confirme e confira que o reinício deixa somente o lançador da nova instância.
2. Em **Fim da página**, expanda o grupo aninhado, adicione o último item e role até ele. Remova o item com o grupo aberto. Redimensione durante uma expansão. Confira a margem inferior, a reação do canvas e o espaçamento entre o filho bloqueado e o sempre visível.
3. Compare as avaliações com 5, 12 e 20 estrelas. Alterne a largura do painel. Confira as margens acima e abaixo da grade e se ela ocupa a largura antes de quebrar a próxima linha.
4. Abra **Cor**. Arraste matiz e opacidade até os extremos, edite o HEX, cancele e aplique. A ponta opaca deve usar a cor selecionada e a outra deve mostrar o quadriculado. Compare os contornos dos botões em **Confirmar** e no seletor.
5. Teste a Mini quadrada, a pílula vinculada e o painel manual. Verifique que o estado vinculado muda nos dois lugares e que o clique no painel manual move somente o botão. Arraste uma Mini para trás do painel e abra dropdowns e modais.
6. No emulador de dispositivos, teste mouse e toque em retrato e paisagem. Faça um arraste imediato pela borda, depois pressione sem mover e faça resize. Abra os mesmos modais perto das bordas e com descrições longas. Teste Escape e foco por gamepad quando disponível.
7. Use as ferramentas do Studio para comparar tempo de montagem e de frame, contagem de instâncias e recursos após ciclos de reinício. Teste o catálogo com as APIs de imagem ativadas e desativadas e com um ID de imagem sem acesso.

O addon `ui.Native` exporta `createAbilityButton(parent, config)` e `createMouseLock(config)`. Use `window:Own(handle)` para vinculá-los à duração da janela. O botão suporta `SetState` e `IsOn`. O mouse lock suporta `SetEnabled` e `IsEnabled` e restaura o comportamento anterior ao sair.
