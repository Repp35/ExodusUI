# Assets e catálogo

Assets da ExodusUi: os embutidos (vetor, mais o logo PNG) e o catálogo opcional
de 149 ícones do pacote de rework. Nada do catálogo é carregado por
padrão: cada entrada só passa a existir na UI quando o desenvolvedor
registra o próprio `rbxassetid://`.

## Assets padrão (embutidos)

| Nome | Tipo | Uso |
|---|---|---|
| `exodus.emblem` | vetor (fantasma monocromático) | fantasma vetorial; fallback do logo |
| `exodus.logo` | PNG colorido (`assets/ghost-logo.png`, via HttpGet) | logo padrão da janela; veja [Logo](#logo) |
| `exodus.close` | vetor | fechar |
| `exodus.check` | vetor | confirmar |
| `exodus.information` | vetor | info (mesmo asset na sidebar e na topbar) |
| `exodus.home` | vetor | aba inicial |
| `exodus.settings` | vetor | configurações |
| `exodus.chevron` | vetor | expandir/recolher |
| `exodus.minimize` | vetor | minimizar |
| `exodus.restart` | vetor | reiniciar |
| `exodus.lock` | vetor | cadeado do bloqueio |
| `exodus.document` | vetor | documento |
| `exodus.adjust` | vetor | ajuste |
| `exodus.globe` | vetor | globo/web |

Marque só imagens brancas com `Recolorable = true`: elas recebem
`AccentLight` no apply do tema. Imagens coloridas usam `false`.
`Icon` aceita nome registrado ou `rbxassetid://...` direto.

## Catálogo

149 ícones do pacote, organizados por finalidade, com identificadores
estáveis (`exodus.catalog.<nome>`). O catálogo é só uma tabela de
registro em `src/theme/assets.luau` (`CATALOG`, lida por
`Assets.catalog()`): o `AssetId` vem vazio porque não há `rbxassetid`
publicado para esses PNGs. O desenvolvedor sobe o PNG no Roblox e
preenche o próprio ID no registro — nenhum ID foi inventado aqui.

### Como registrar e usar

```luau
-- Um asset:
ExodusUi:RegisterAsset("exodus.catalog.home", "rbxassetid://123456789")

-- Vários de uma vez (só os que você subiu):
local MEUS_ASSETS = {
  ["exodus.catalog.home"] = "rbxassetid://123456789",
  ["exodus.catalog.search"] = "rbxassetid://987654321",
}
for id, assetId in pairs(MEUS_ASSETS) do
  ExodusUi:RegisterAsset(id, assetId, { Recolorable = true })
end

-- Uso: qualquer lugar que aceita Icon.
Tab:AddSection("Principal")
Section:AddButton({ Title = "Início", Icon = "exodus.catalog.home" })
```

`Recolorable = true` só para os ícones brancos (quase todos — veja a
coluna na tabela). Os coloridos (`correct`, `wrong`) usam `false`.
Registrar o mesmo ID de novo só troca a imagem; não duplica nada.

### navegacao (11)

Navegação — ir, voltar, localizar

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.arrow` | arrow.png | sim |
| `exodus.catalog.arrow2` | arrow2.png | sim |
| `exodus.catalog.arrow3` | arrow3.png | sim |
| `exodus.catalog.back` | back.png | sim |
| `exodus.catalog.chevron` | chevron.png | sim |
| `exodus.catalog.chevron_arrow` | chevron_arrow.png | sim |
| `exodus.catalog.home` | home.png | sim |
| `exodus.catalog.location` | location.png | sim |
| `exodus.catalog.pin` | pin.png | sim |
| `exodus.catalog.route` | route.png | sim |
| `exodus.catalog.search` | search.png | sim |

### acoes (20)

Ações — criar, editar, apagar, executar

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.ban` | ban.png | sim |
| `exodus.catalog.commands` | commands.png | sim |
| `exodus.catalog.delete` | delete.png | sim |
| `exodus.catalog.double_check` | double_check.png | sim |
| `exodus.catalog.edit` | edit.png | sim |
| `exodus.catalog.forbidden` | forbidden.png | sim |
| `exodus.catalog.hammer` | hammer.png | sim |
| `exodus.catalog.hrench2` | hrench2.png | sim |
| `exodus.catalog.link` | link.png | sim |
| `exodus.catalog.minus` | minus.png | sim |
| `exodus.catalog.paint` | paint.png | sim |
| `exodus.catalog.pause` | pause.png | sim |
| `exodus.catalog.play` | play.png | sim |
| `exodus.catalog.plus` | plus.png | sim |
| `exodus.catalog.power` | power.png | sim |
| `exodus.catalog.reload` | reload.png | sim |
| `exodus.catalog.save` | save.png | sim |
| `exodus.catalog.slash` | slash.png | sim |
| `exodus.catalog.textc` | textc.png | sim |
| `exodus.catalog.wand` | wand.png | sim |

### status (29)

Status e feedback — alerta, certo/errado, bloqueio, tempo

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.alert` | alert.png | sim |
| `exodus.catalog.boost` | boost.png | sim |
| `exodus.catalog.calendar` | calendar.png | sim |
| `exodus.catalog.clock` | clock.png | sim |
| `exodus.catalog.correct` | correct.png | não |
| `exodus.catalog.deslike` | deslike.png | sim |
| `exodus.catalog.early_developer` | early_developer.png | sim |
| `exodus.catalog.fire` | fire.png | sim |
| `exodus.catalog.flag` | flag.png | sim |
| `exodus.catalog.heart` | heart.png | sim |
| `exodus.catalog.heart2` | heart2.png | sim |
| `exodus.catalog.information` | information.png | sim |
| `exodus.catalog.interrogation` | interrogation.png | sim |
| `exodus.catalog.king` | king.png | sim |
| `exodus.catalog.like` | like.png | sim |
| `exodus.catalog.lock` | lock.png | sim |
| `exodus.catalog.question` | question.png | sim |
| `exodus.catalog.reaction` | reaction.png | sim |
| `exodus.catalog.reaction_add` | reaction_add.png | sim |
| `exodus.catalog.shield` | shield.png | sim |
| `exodus.catalog.shield_star` | shield_star.png | sim |
| `exodus.catalog.sparkles` | sparkles.png | sim |
| `exodus.catalog.star` | star.png | sim |
| `exodus.catalog.thunder` | thunder.png | sim |
| `exodus.catalog.time` | time.png | sim |
| `exodus.catalog.unlock` | unlock.png | sim |
| `exodus.catalog.verified` | verified.png | sim |
| `exodus.catalog.warn` | warn.png | sim |
| `exodus.catalog.wrong` | wrong.png | não |

### comunicacao (18)

Comunicação — mensagem, voz, anúncio

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.announcement` | announcement.png | sim |
| `exodus.catalog.announcement2` | announcement2.png | sim |
| `exodus.catalog.cast` | cast.png | sim |
| `exodus.catalog.double_speech` | double_speech.png | sim |
| `exodus.catalog.headset` | headset.png | sim |
| `exodus.catalog.headset_muted` | headset_muted.png | sim |
| `exodus.catalog.listening_music` | listening_music.png | sim |
| `exodus.catalog.mail2` | mail2.png | sim |
| `exodus.catalog.message` | message.png | sim |
| `exodus.catalog.microphone` | microphone.png | sim |
| `exodus.catalog.microphone_muted` | microphone_muted.png | sim |
| `exodus.catalog.music` | music.png | sim |
| `exodus.catalog.sound` | sound.png | sim |
| `exodus.catalog.speech` | speech.png | sim |
| `exodus.catalog.speech2` | speech2.png | sim |
| `exodus.catalog.speech3` | speech3.png | sim |
| `exodus.catalog.voice` | voice.png | sim |
| `exodus.catalog.voice_lock` | voice_lock.png | sim |

### midia (19)

Mídia e diversão — jogos, prêmios, ideias

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.bulb` | bulb.png | sim |
| `exodus.catalog.controller` | controller.png | sim |
| `exodus.catalog.diamond` | diamond.png | sim |
| `exodus.catalog.gift` | gift.png | sim |
| `exodus.catalog.gift2` | gift2.png | sim |
| `exodus.catalog.giveaway` | giveaway.png | sim |
| `exodus.catalog.infinity` | infinity.png | sim |
| `exodus.catalog.leaf` | leaf.png | sim |
| `exodus.catalog.light` | light.png | sim |
| `exodus.catalog.light_on` | light_on.png | sim |
| `exodus.catalog.moon` | moon.png | sim |
| `exodus.catalog.planet` | planet.png | sim |
| `exodus.catalog.robot` | robot.png | sim |
| `exodus.catalog.rocket` | rocket.png | sim |
| `exodus.catalog.science` | science.png | sim |
| `exodus.catalog.solar_system` | solar_system.png | sim |
| `exodus.catalog.sword` | sword.png | sim |
| `exodus.catalog.swords` | swords.png | sim |
| `exodus.catalog.trophy` | trophy.png | sim |

### comercio (19)

Comércio e pagamento — moeda, loja, compra

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.bag` | bag.png | sim |
| `exodus.catalog.bank` | bank.png | sim |
| `exodus.catalog.basket` | basket.png | sim |
| `exodus.catalog.card` | card.png | sim |
| `exodus.catalog.cardbox` | cardbox.png | sim |
| `exodus.catalog.cart` | cart.png | sim |
| `exodus.catalog.coin` | coin.png | sim |
| `exodus.catalog.coupon` | coupon.png | sim |
| `exodus.catalog.dollar` | dollar.png | sim |
| `exodus.catalog.donation` | donation.png | sim |
| `exodus.catalog.donation2` | donation2.png | sim |
| `exodus.catalog.picpay` | picpay.png | sim |
| `exodus.catalog.pix` | pix.png | sim |
| `exodus.catalog.pushin_pay` | pushin_pay.png | sim |
| `exodus.catalog.receipt` | receipt.png | sim |
| `exodus.catalog.store` | store.png | sim |
| `exodus.catalog.ticket` | ticket.png | sim |
| `exodus.catalog.truck` | truck.png | sim |
| `exodus.catalog.wallet` | wallet.png | sim |

### arquivos (5)

Arquivos e documentos

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.chart` | chart.png | sim |
| `exodus.catalog.dir` | dir.png | sim |
| `exodus.catalog.embed` | embed.png | sim |
| `exodus.catalog.folder` | folder.png | sim |
| `exodus.catalog.image` | image.png | sim |

### pessoas (7)

Pessoas e comunidade

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.group` | group.png | sim |
| `exodus.catalog.member` | member.png | sim |
| `exodus.catalog.members` | members.png | sim |
| `exodus.catalog.partner` | partner.png | sim |
| `exodus.catalog.relations` | relations.png | sim |
| `exodus.catalog.role` | role.png | sim |
| `exodus.catalog.student` | student.png | sim |

### sistema (10)

Sistema e ajustes — config, rede, dispositivo

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.cloud` | cloud.png | sim |
| `exodus.catalog.colors` | colors.png | sim |
| `exodus.catalog.config` | config.png | sim |
| `exodus.catalog.mobile` | mobile.png | sim |
| `exodus.catalog.settings` | settings.png | sim |
| `exodus.catalog.settings2` | settings2.png | sim |
| `exodus.catalog.web` | web.png | sim |
| `exodus.catalog.website` | website.png | sim |
| `exodus.catalog.wifi` | wifi.png | sim |
| `exodus.catalog.wifi2` | wifi2.png | sim |

### marcas (10)

Marcas de terceiros — só para identificar o serviço

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.git` | git.png | sim |
| `exodus.catalog.github` | github.png | sim |
| `exodus.catalog.javascript` | javascript.png | sim |
| `exodus.catalog.php` | php.png | sim |
| `exodus.catalog.python` | python.png | sim |
| `exodus.catalog.telegram` | telegram.png | sim |
| `exodus.catalog.typescript` | typescript.png | sim |
| `exodus.catalog.typescript2` | typescript2.png | sim |
| `exodus.catalog.vscode` | vscode.png | sim |
| `exodus.catalog.whatsapp` | whatsapp.png | sim |

### marca (1)

Marca Exodus — fantasma

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.ghost` | ghost.png | sim |


## Logo

O logo padrão é a imagem do fantasma (`exodus.logo`): o PNG do pacote
(`assets/ghost-logo.png`, 512x398, 146.335 bytes — versão comprimida da
original `branding/ghost-logo.png`, 1422x1106, ver a seção Compressão
abaixo). A biblioteca baixa o PNG do GitHub raw via HttpGet, salva na
pasta `ExodusUi` do executor e reutiliza o arquivo (cache em
`src/theme/icons.luau` — só baixa uma vez). Sem HttpGet/writefile/
getcustomasset (ex.: no Studio) ou sem rede, o logo cai para o fantasma
vetorial (`exodus.emblem`): a UI nunca quebra por falta do logo.

Para trocar o logo (sem inventar ID — use o seu):

```luau
-- Para todas as janelas novas:
ExodusUi:SetLogo("rbxassetid://SEU_ID")

-- Só numa janela:
ExodusUi:CreateWindow({ Title = "Meu Hub", Logo = "rbxassetid://SEU_ID" })

-- Ou redefina o asset exodus.logo:
ExodusUi:RegisterAsset("exodus.logo", "rbxassetid://SEU_ID")
```

Para voltar ao fantasma vetorial, passe `"exodus.emblem"` como logo.

## Carregamento sob demanda e reutilização

- O catálogo não carrega nada por padrão: nenhuma imagem é baixada
  até o desenvolvedor registrar e usar um asset.
- O Roblox baixa cada `rbxassetid://` uma vez e reutiliza em todos os
  `ImageLabel` que usam o mesmo ID — não há download repetido.
- O registro guarda uma entrada por nome; registrar de novo substitui.
- O logo (`exodus.logo`) é escrito uma vez na pasta `ExodusUi` do executor
  e reutilizado (cache em `src/theme/icons.luau`).

## Fallback

| Caso | Comportamento |
|---|---|
| Nome desconhecido em `Icon` | `warn` no output e placeholder de vetor ("imagem") no lugar do ícone; a UI não quebra |
| Entrada do catálogo sem `AssetId` registrado | Não existe no registro: mesmo caso acima (warn + placeholder) |
| `rbxassetid://` inválido ou inexistente | O Roblox não sinaliza falha no `ImageLabel`: o espaço fica em branco, mas o layout continua intacto e nada quebra |
| `exodus.logo` sem HttpGet/arquivo | fantasma vetorial (`exodus.emblem`) no lugar da imagem |

Para validar um ID antes de registrar:

```luau
local ContentProvider = game:GetService("ContentProvider")
local ok = pcall(function()
  ContentProvider:PreloadAsync({ "rbxassetid://SEU_ID" })
end)
if ok then
  ExodusUi:RegisterAsset("exodus.catalog.home", "rbxassetid://SEU_ID")
end
```

## Animados

O Roblox não suporta GIF nem WebP animado em `ImageLabel` — por
isso o WebP animado do pacote (64 frames) ficou fora do catálogo.
Para animar um ícone, use um spritesheet PNG (vários frames numa
imagem só) com `ImageRectOffset`/`ImageRectSize`, ou um `VideoFrame`
para vídeo. Isso não está implementado na biblioteca.

## Compressão

Originais intactos no pacote; cópias comprimidas em
`hidden_files/asset-catalog/compressed/` (só referência para upload,
nada vai para o `dist`).

| Conjunto | Antes | Depois | Redução |
|---|---|---|---|
| 149 ícones selecionados | 1.105.830 bytes | 325.182 bytes | -70,6% |
| Logo `ghost-logo.png` | 1.257.369 bytes | 146.335 bytes | -88,4% |
| Total | 2.363.199 bytes | 471.517 bytes | -80,1% |

Método: resize para 128 px no lado maior (o uso real é 16–28 px),
ícones brancos em LA (luminância + alpha, sem perda — são branco
puro) e os coloridos em RGBA, `optimize` + nível máximo. Nenhum
original foi alterado. Detalhe por arquivo em
`hidden_files/asset-catalog/compression.csv`.

## Excluídos do catálogo (10 de 159)

| Arquivo | Motivo |
|---|---|
| `1509690800538390691 (1).webp` | WebP animado (64 frames); sem suporte no Roblox |
| `blue.png`, `gold.png`, `gray.png`, `green.png`, `red.png` | Círculos sólidos de cor (swatches), sem desenho de ícone |
| `less18.png`, `more18.png` | Marcadores de idade, sem uso numa biblioteca de UI genérica |
| `men.png`, `women.png` | Pictogramas de gênero, sem uso pertinente na biblioteca |

## Proveniência

Os PNGs vieram do pacote de rework sem informação de licença — a
origem parece um pack de emojis de Discord. Antes de usar num projeto
comercial, confirme a licença de cada arquivo. Os da categoria
`marcas` (GitHub, Python, WhatsApp, Pix etc.) são marcas de terceiros:
use só para identificar o serviço, nunca como marca própria.
