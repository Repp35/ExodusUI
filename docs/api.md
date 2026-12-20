# ExodusUI 1.3

## Biblioteca e instalação

Use `require` em um LocalScript de uma experiência própria. O módulo retorna uma instância padrão e expõe `ExodusUI.new(options?)` para criar instâncias independentes. Cada instância tem seus próprios registros de opções, temas, assets e overlays. A API de entrada exporta os tipos Luau `RuntimeConfig`, `WindowConfig`, `StorageProvider`, `AssetOptions`, `AssetAnimation` e `ValueHandle<T>`.

| Método ou campo | Contrato |
| --- | --- |
| `ui:CreateWindow(config?)` | Retorna a janela montada e inicialmente recolhida. |
| `ui.Options[id]`, `ui.Version` | Handle de um controle registrado e versão da biblioteca. Cada ID é único dentro de uma instância. |
| `ui:CreateTheme(name, tokens)`, `ui:SetTheme(name)`, `ui:GetTheme()` | Registra um tema, aplica à instância e lê os tokens ativos. |
| `ui:RegisterAsset(name, image, options?)`, `ui:SetAsset(name, image?, options?)`, `ui:GetAsset(name)`, `ui:GetAssetNames()` | Registra aliases próprios, consulta o catálogo e atualiza os usos de um nome. O registro carrega a imagem no primeiro uso. O prefixo `exodus.` é reservado. Use `SetAsset` para uma substituição explícita. |
| `ui:SetLogo(asset?)`, `ui:SetFont(font)` | Defaults das próximas janelas. `nil` na logo restaura a marca padrão. |
| `ui:Notify(config)` | Abre notificação no canto ou toast. |
| `ui:SetStorage(provider?)`, `ui:SetConfigFolder(folder)` | Configura o armazenamento e o namespace das preferências. |
| `ui:SaveConfig(name?)`, `ui:LoadConfig(name?)` | Salva o JSON de preferências e aplica os valores aceitos. Retornos `boolean` e contagem, respectivamente. |
| `ui:Restart(build?)` | Encerra a instância e executa a função com uma nova instância. Sem função explícita, usa as receitas `Build` de todas as janelas atuais. Retorna se iniciou uma operação. |
| `ui:Destroy(immediate?)` | Encerra com transição. Use `true` para limpeza síncrona quando a experiência ou o host já está desmontando a interface. |

O construtor aceita `Animations`, `ReducedMotion` e `Storage`. Chamadas de criação com parâmetros inválidos ou IDs em uso podem retornar `nil` e emitir `warn`. Em uma mudança de valor rejeitada, `SetValue` retorna `false`.

## Janela e páginas

```luau
local window = ui:CreateWindow({
  Title = "Exodus", SubTitle = "Preferências",
  Size = UDim2.fromOffset(580, 460),
  MinSize = Vector2.new(350, 260), MaxSize = Vector2.new(1100, 850),
  TabWidth = 160, NavLimit = 8, FooterLimit = 4,
  Theme = "Exodus", Font = "BuilderSans", Logo = "exodus.logo",
  LauncherShape = "square", LauncherContent = "logo",
  Animations = true, ReducedMotion = false, Resizable = true, Acrylic = true,
  MinimizeKey = Enum.KeyCode.LeftControl,
  DefaultPages = { Info = true, Config = true },
  Build = function(window, ui)
    window:AddTab({ Title = "Geral", Description = "Preferências", Icon = "exodus.home" })
  end,
})
```

A interface respeita a área segura do `PlayerGui`. Em janelas estreitas a navegação passa para uma faixa horizontal. Arraste pelo título ou pela borda. Na borda, mantenha o ponteiro parado para entrar em resize. `Resizable = false` desativa as áreas de resize. `MinimizeKey = false` desativa o atalho. `ReducedMotion = true` ou `Animations = false` aplica os estados finais sem tween. A preferência de movimento reduzido do Roblox também é respeitada. `Acrylic` controla o acabamento translúcido da superfície.

| Método | Contrato |
| --- | --- |
| `Show()`, `Hide()`, `Toggle()`, `IsOpen()` | Controlam a abertura e o recolhimento, preservando os controles. |
| `Close()`, `Destroy(immediate?)` | Encerram esta janela e seus recursos. |
| `RequestClose()`, `RequestRestart()` | Abrem a confirmação das ações da topbar. Fechar encerra a instância. Reiniciar usa `Build` ou o handler de reinício. |
| `SetRestartHandler(fn?)` | Define `function(nextUi)` para reconstruir as janelas quando o cliente usa montagem imperativa. `OnRestart` aceita a mesma função na criação. |
| `SetTitle(text)`, `SetDescription(text)`, `SetLogo(asset)`, `SetFont(font)`, `SetTextColor(color, role?)` | Atualizam a apresentação da janela. |
| `SetSize(size)`, `SetPosition(position)` | Ajustam a dimensão e a posição do centro da janela dentro da área segura. |
| `AddTab(config)`, `SelectTab(tabOuIndex)`, `GetPage(idOuTítulo)`, `SetNavLimit(n)` | Criam e localizam páginas, selecionam a página ativa e limitam quantas abas a navegação exibe antes de rolar. |
| `AddFooterButton(config)`, `SetFooterButtons(list)`, `RemoveFooterButton(id)` | Gerenciam ações opcionais do rodapé. Ações excedentes ficam no menu de overflow. |
| `AddMini(id, config)`, `Dialog(config)`, `Confirm(config)`, `Own(resource)` | Criam auxiliares ou registram um recurso com `Destroy` ou `Disconnect` para limpeza junto da janela. |

`window.Instance` é o painel. `window.Gui` é o ScreenGui principal. As Mini UIs, o lançador e os overlays possuem hosts próprios. Para alterar a ordem das páginas use `tab:SetOrder(n)`, e para atualizar a apresentação use `SetTitle`, `SetDescription`, `SetIcon`, `SetVisible` e `SetTextColor`. A página Info compartilha o mesmo asset com o atalho da topbar.

`DefaultPages = false` desabilita Info e Config. Uma página pode ser desabilitada individualmente ou receber uma função `function(page, window, ui)` que acrescenta conteúdo. Abas próprias com `Header = "Info"` ou `Header = "Config"` assumem o lugar do padrão. As páginas padrão são disponibilizadas depois do `Build` da janela. O botão Reiniciar fica disponível quando existe uma receita para cada janela da instância ou um handler explícito.

Os botões do rodapé recebem `Id`, `Title`, `Icon`, `Style`, `Callback` e oferecem `SetTitle`, `SetIcon`, `SetVisible`, `SetEnabled` e `Destroy`.

## Contêineres e filhos

`tab:AddSection(titleOuConfig)` e `tab:AddGroup(config)` retornam contêineres. `config` aceita `Title`, `Collapsible`, `Collapsed` e `TextColor`. Use `SetCollapsed` e `IsCollapsed` para controle por código. Use `SetTitle`, `SetOrder`, `SetVisible` e `Destroy` para mutações.

`container:AddRow()` agrupa controles numa linha adaptativa. `container:AddPair()` retorna `Left` e `Right` num cartão com contorno compartilhado, com empilhamento em larguras estreitas. `SetFilter(query)` pesquisa os títulos dos itens diretos e preserva a visibilidade solicitada no item.

`handle:AddChildren({ Expanded = true })` cria filhos recolhíveis, com `SetExpanded` e `IsExpanded`. `AddChildren({ AlwaysVisible = true, Parents = {...} })` cria filhos sempre visíveis dentro do cartão principal. `GetParents` e `AddParent` descrevem os vínculos adicionais. `AddInline()` acrescenta uma faixa de controles no mesmo cartão. O bloqueio herdado afeta os filhos recolhíveis e preserva o bloqueio próprio de cada filho.

## Controles

| Criação | Principais opções |
| --- | --- |
| `AddToggle(id, config)`, `AddCheckbox(id, config)` | `Default` booleano e `Callback(value)`. |
| `AddSlider(id, config)`, `AddNumber(id, config)`, `AddStepper(id, config)` | `Min`, `Max`, `Step`, `Default`. O slider também suporta `Suffix` e `SetRange(min, max)`. |
| `AddInput(id, config)` | `Default` e `Placeholder`. |
| `AddDropdown(id, config)`, `AddSegmented(id, config)` | `Values`, `Default` e `SetValues(values)`. Dropdown aceita `Multi`. Segmented aceita `Labels` e `Colors` por valor. |
| `AddRateSelector(id, config)` | `Modes = { { Value, Label?, Option?, ReadOnly?, Min?, Max?, Color? } }`. `Option` aponta ao ID de um controle numérico. `SetModes(modes)` troca as opções. |
| `AddRate(id, config)` | `Max` de 1 a 20 e `Default` de 0 a `Max`. |
| `AddColorpicker(id, config)` | `Default` de tipo `Color3`, `Transparency` de 0 a 1, `SetTransparency(t)` e `GetTransparency()`. `SetValue(color, t?)` aplica cor e transparência em uma única alteração. |
| `AddKeybind(id, config)` | `Default` de tipo `Enum.KeyCode`, `Mode = "Hold" \| "Toggle"`, `Callback(active)` e `GetState()`. |
| `AddReadout(id, config)`, `AddProgressBar(id, config)` | `Default`. O progresso aceita `Min`, `Max` e `Suffix`. |
| `AddButton(config)` | `Title`, `Description`, `Icon` e `Callback` obrigatório. `SetIcon` e `SetCallback` atualizam o botão. |
| `AddLabel(config)`, `AddParagraph(config)`, `AddDisplay(config)`, `AddAlert(config)` | `Text` no Label. `Title`, `Content`, `Icon` e `SetValue(text)` nos cartões de conteúdo. Alert aceita `Type = "info" \| "warn" \| "error"`. |
| `AddImage(config)` | `Title`, `Image`, `Size`, `Animate` e `SetImage(asset)`. |
| `AddDivider()`, `AddSpacer(config)` | Separador e espaço. Spacer aceita `Height` e `SetHeight(px)`. |

Use `Title`, `Description`, `Color`, `TextColor`, `TitleColor`, `DescriptionColor` e `Locked` nos componentes que apresentam esses atributos. Handles disponibilizam `Instance`, `Kind`, `SetTitle`, `SetDescription` onde há descrição, `SetOrder`, `SetVisible`, `SetTextColor` e `Destroy`. `Remove()` executa a saída do cartão antes da limpeza. Controles de entrada também têm `SetEnabled` e `SetLocked`.

`Value` e `GetValue()` leem o valor. Alterações via `SetValue` e interações emitem `OnChanged(fn)` e as assinaturas de `Subscribe(fn)` após uma mudança aceita. `OnChanged` devolve o handle. `Subscribe` devolve a função de remoção da inscrição. O callback recebe o valor novo e o anterior. Mudanças equivalentes de seleção múltipla são deduplicadas. A lista é somente leitura e segue a ordem de `Values`. Durante a notificação, uma nova escrita no mesmo handle é rejeitada para evitar reentrada. Use `task.defer` se precisar agendar outra alteração.

## Mini UIs

```luau
local mini = window:AddMini("audio", {
  Title = "Som", Bind = "Sound", VisibleWhen = "ShowQuickControls",
  Shape = "square", Size = 48, CornerRadius = 13,
  Position = UDim2.fromOffset(16, 96), Movable = true,
})
```

`Bind` e `VisibleWhen` aceitam um ID já criado ou o handle correspondente. A Mini compartilha o valor da opção vinculada, com feedback local. Para uma Mini autônoma use `Default` ou uma lista `States = { { Value, Text?, Color? } }`. Use `Action = true` para um botão de ação com `Callback`, `OnPress` e `OnRelease`. Formatos `square`, `pill`, `circle` e `panel` seguem disponíveis. `Visible = true` pode abrir a Mini junto do lançador.

Operações disponíveis incluem `Show`, `Hide`, `Toggle`, `SetVisible`, `GetState`, `SetState`, `SetTitle`, `SetIcon` na Mini compacta de ação, `SetColor`, `SetTextColor`, `SetPosition`, `SetSize`, `SetDimensions`, `SetScale`, `SetCornerRadius`, `SetSquare`, `SetTransparency`, `SetInvisible`, `SetLocked`, `SetEnabled` e `Destroy`. `SetInvisible` preserva a hitbox. `Config = true` ou `mini:AddSettings(container, prefix?)` cria controles de aparência e posição.

## Diálogos, notificações e recursos

`window:Dialog({ Title, Content, Width, Height, Buttons, Build })` monta um shell rolável. `Build(dialog)` pode chamar `dialog:AddSection` e `dialog:AddGroup`. IDs do diálogo existem enquanto ele estiver montado. `dialog:AddButton({ Title, Icon, Style, Validate, KeepOpen, Callback })` aceita `primary`, `secondary` e `danger`. Use `RenderBody(body, scope, dialog)` para montar conteúdo próprio na região rolável. `Render(box, scope, dialog)` continua disponível para composição manual.

`window:Confirm({ Title, Content, Accept, Cancel, Danger, Callback })` executa o callback ao aceitar. Escape, ButtonB e clique no fundo fecham o diálogo ativo. `ui:Notify({ Title, Content, Duration, Icon, Type, Channel })` aceita `Channel = "corner" | "toast"`. Notificações e diálogos oferecem `SetTitle`, `SetText`, `SetTextColor` e `Close`.

Os tokens semânticos incluem `Background`, `Surface`, `NestedElement`, `Accent`, `Text`, `TextMuted`, `Outline`, `FocusRing`, `RadiusTable` e `TransparencyTable`. Tokens específicos têm prioridade sobre seus aliases. Consulte [a documentação do catálogo](../assets/README.md) para logo, atlas, cores e fallback.

## Migração da 1.2

| Uso anterior | Uso atual |
| --- | --- |
| Executar a distribuição remotamente | Instale o ModuleScript e use `require` no cliente. |
| `Visible = true` e `AutoScale` | A janela monta recolhida em layout adaptativo. Use `Show()` para abri-la por código. |
| Fechar e Reiniciar adicionados ao rodapé pelo exemplo | Use as ações da topbar. Forneça `Build` ou `SetRestartHandler` para reconstrução. |
| `Destroy()` imediato | `Destroy()` anima a saída. Use `Destroy(true)` quando precisar de desmontagem síncrona. |
| Novo carregamento automático via registro global | Use `ui:Restart(build)` para a troca sequencial, ou `ExodusUI.new()` para uma instância independente. |
| Configuração em pasta local de executor | Implemente `Save(self, folder, name, json)` e `Load(self, folder, name)` em um provedor. É possível importar JSONs antigos pelo provedor. |
| Mini vinculada com formato de pílula implícito | A forma compacta padrão é quadrada arredondada. Use `Shape = "pill"` para a forma anterior. |
