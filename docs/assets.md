# Assets e catálogo

Assets da ExodusUi: os embutidos (vetor, mais o logo PNG) e o catálogo opcional
de 149 ícones do pacote de rework. O catálogo baixa os PNGs do repo
(GitHub raw, `assets/catalog/<arquivo>`) quando uma entrada é usada e
não tem `rbxassetid://` registrado — sem rede ou sem o arquivo no repo,
o ícone cai no placeholder de vetor e a UI nunca quebra. Registrar o
próprio `rbxassetid://` continua tendo precedência.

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
| `exodus.lock` | PNG do catálogo (`lock.png`) com fallback vetor | cadeado do bloqueio |
| `exodus.document` | vetor | documento |
| `exodus.adjust` | vetor | ajuste |
| `exodus.globe` | vetor | globo/web |

Marque só imagens brancas com `Recolorable = true`: elas recebem
`AccentLight` no apply do tema. Imagens coloridas usam `false`.
`Icon` aceita nome registrado ou `rbxassetid://...` direto.

## Catálogo

149 ícones do pacote, organizados por finalidade, com identificadores
estáveis (`exodus.catalog.<nome>`). O catálogo é uma tabela de
registro em `src/theme/assets.luau` (`CATALOG`, lida por
`Assets.catalog()`): o `AssetId` vem vazio porque não há `rbxassetid`
publicado para esses PNGs. Sem `rbxassetid` registrado, a entrada
baixa o PNG do repo (GitHub raw, `assets/catalog/<arquivo>`) na
primeira vez que é usada: a biblioteca baixa via HttpGet, salva na
pasta `ExodusUi` do executor e reutiliza o arquivo (cache em
`src/theme/icons.luau` — só baixa uma vez). Sem HttpGet/writefile/
getcustomasset (ex.: no Studio), sem rede, ou com o arquivo ainda
não no repo, o ícone cai no placeholder de vetor e a UI nunca quebra.
O desenvolvedor pode subir o PNG no Roblox e preencher o próprio ID
no registro — nenhum ID foi inventado aqui — e o `rbxassetid`
registrado continua tendo precedência sobre o download.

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

### navegacao (10)

Navegação — ir, voltar, localizar

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.arrow` | arrow.png | sim |
| `exodus.catalog.arrow2` | arrow2.png | sim |
| `exodus.catalog.arrow3` | arrow3.png | sim |
| `exodus.catalog.back` | back.png | sim |
| `exodus.catalog.chevron` | chevron_arrow.png | sim |
| `exodus.catalog.home` | home.png | sim |
| `exodus.catalog.location` | location.png | sim |
| `exodus.catalog.pin` | pin.png | sim |
| `exodus.catalog.route` | route.png | sim |
| `exodus.catalog.search` | search.png | sim |
### acoes (21)

Ações — criar, editar, apagar, executar

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.ban` | ban.png | sim |
| `exodus.catalog.code` | chevron.png | sim |
| `exodus.catalog.wrench` | config.png | sim |
| `exodus.catalog.delete` | delete.png | sim |
| `exodus.catalog.double_check` | double_check.png | sim |
| `exodus.catalog.edit` | edit.png | sim |
| `exodus.catalog.forbidden` | forbidden.png | sim |
| `exodus.catalog.tools` | hammer.png | sim |
| `exodus.catalog.wrench2` | hrench2.png | sim |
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
| `exodus.catalog.hashtag` | textc.png | sim |
| `exodus.catalog.wand` | wand.png | sim |
### status (28)

Status e feedback — alerta, certo/errado, bloqueio, tempo

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.alert` | alert.png | sim |
| `exodus.catalog.boost` | boost.png | sim |
| `exodus.catalog.calendar` | calendar.png | sim |
| `exodus.catalog.clock` | clock.png | sim |
| `exodus.catalog.correct` | correct.png | não |
| `exodus.catalog.dislike` | deslike.png | sim |
| `exodus.catalog.early_developer` | early_developer.png | sim |
| `exodus.catalog.fire` | fire.png | sim |
| `exodus.catalog.flag` | flag.png | sim |
| `exodus.catalog.heart` | heart.png | sim |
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
| `exodus.catalog.bell` | warn.png | sim |
| `exodus.catalog.wrong` | wrong.png | não |
### comunicacao (20)

Comunicação — mensagem, voz, anúncio

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.announcement` | announcement.png | sim |
| `exodus.catalog.announcement2` | announcement2.png | sim |
| `exodus.catalog.cast` | cast.png | sim |
| `exodus.catalog.double_speech` | double_speech.png | sim |
| `exodus.catalog.headset` | headset.png | sim |
| `exodus.catalog.headset_muted` | headset_muted.png | sim |
| `exodus.catalog.heart_chat` | heart2.png | sim |
| `exodus.catalog.listening_music` | listening_music.png | sim |
| `exodus.catalog.mail` | mail2.png | sim |
| `exodus.catalog.message` | message.png | sim |
| `exodus.catalog.microphone` | microphone.png | sim |
| `exodus.catalog.microphone_muted` | microphone_muted.png | sim |
| `exodus.catalog.music` | music.png | sim |
| `exodus.catalog.mention` | role.png | sim |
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
| `exodus.catalog.box` | cardbox.png | sim |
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
### pessoas (6)

Pessoas e comunidade

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.group` | group.png | sim |
| `exodus.catalog.member` | member.png | sim |
| `exodus.catalog.members` | members.png | sim |
| `exodus.catalog.partner` | partner.png | sim |
| `exodus.catalog.relations` | relations.png | sim |
| `exodus.catalog.student` | student.png | sim |
### sistema (10)

Sistema e ajustes — config, rede, dispositivo

| Id | Arquivo | Recolorable |
|---|---|---|
| `exodus.catalog.cloud` | cloud.png | sim |
| `exodus.catalog.colors` | colors.png | sim |
| `exodus.catalog.apps` | commands.png | sim |
| `exodus.catalog.mobile` | mobile.png | sim |
| `exodus.catalog.settings` | settings.png | sim |
| `exodus.catalog.settings2` | settings2.png | sim |
| `exodus.catalog.web` | web.png | sim |
| `exodus.catalog.website` | website.png | sim |
| `exodus.catalog.wifi` | wifi.png | sim |
| `exodus.catalog.wifi_alert` | wifi2.png | sim |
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
