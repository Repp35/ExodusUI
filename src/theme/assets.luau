--!optimize 2
-- Assets da ExodusUi (B7): RegisterAsset / SetAsset / GetAsset.
-- Regra do Recolorable: so asset branco marcado com Recolorable = true
-- recebe Theme.AccentLight (azul-claro quase branco), e so no apply do
-- tema. Asset colorido ou sem a flag nunca e tingido.
-- Icon aceita nome registrado ("exodus.home") ou "rbxassetid://...".
-- Catálogo (docs/assets.md): tabela CATALOG abaixo. Uma entrada do
-- catálogo sem rbxassetid registrado baixa o PNG do repo (GitHub raw,
-- `assets/catalog/<File>`) e usa o arquivo do executor — ver
-- `Icons.resolveCatalog`. Um rbxassetid registrado via RegisterAsset
-- continua tendo precedência. Sem rede/arquivo, o ícone cai no
-- placeholder de vetor e a UI nunca quebra.

local Theme = require(script.Parent.theme)
local Icons = require(script.Parent.icons)

local Assets = {}

local registry = {}

-- Assets embutidos: todos vetores, exceto o logo (PNG do pacote,
-- baixado via HttpGet; ver src/theme/icons.luau).
local BUILTIN = {
  ["exodus.logo"] = { Image = "logo", Recolorable = false, Builtin = true },
  ["exodus.close"] = { Image = "close", Recolorable = true, Builtin = true },
  ["exodus.check"] = { Image = "check", Recolorable = true, Builtin = true },
  ["exodus.information"] = { Image = "information", Recolorable = true, Builtin = true },
  ["exodus.home"] = { Image = "assists", Recolorable = true, Builtin = true },
  ["exodus.settings"] = { Image = "settings", Recolorable = true, Builtin = true },
  ["exodus.chevron"] = { Image = "chevron", Recolorable = true, Builtin = true },
  ["exodus.minimize"] = { Image = "minimize", Recolorable = true, Builtin = true },
  ["exodus.restart"] = { Image = "restart", Recolorable = true, Builtin = true },
}

BUILTIN["exodus.emblem"] = { Image = "emblem", Recolorable = true }
-- O cadeado usa o lock.png do catálogo (File "lock.png"); sem o PNG
-- (sem rede, arquivo ainda não no repo), cai para o vetor desenhado
-- em createIcon. O `Catalog` aqui liga o builtin à entrada do catálogo.
BUILTIN["exodus.lock"] = { Image = "lock", Recolorable = true, Catalog = "exodus.catalog.lock" }
BUILTIN["exodus.document"] = { Image = "document", Recolorable = true }
BUILTIN["exodus.adjust"] = { Image = "adjust", Recolorable = true }
BUILTIN["exodus.globe"] = { Image = "globe", Recolorable = true }
for name, entry in pairs(BUILTIN) do
  registry[name] = { Image = entry.Image, Recolorable = entry.Recolorable, Builtin = true, Catalog = entry.Catalog }
end

-- Catálogo de assets do pacote (docs/assets.md). Tabela de REGISTRO:
-- cada entrada tem um identificador estável, o arquivo original do
-- pacote, a finalidade e o AssetId (vazio até o desenvolvedor subir o
-- PNG no Roblox e preencher com o próprio rbxassetid://). Sem AssetId
-- registrado, a entrada baixa o PNG do repo (GitHub raw,
-- `assets/catalog/<File>`) na primeira vez que é usada — ver
-- `Assets.resolveImage`. Ícones brancos aceitam Recolorable = true
-- (recebem AccentLight no apply do tema); os coloridos usam false.
-- Não embutir PNG nem base64 aqui.
local CATALOG = {
  { Id = "exodus.catalog.alert", File = "alert.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.announcement", File = "announcement.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.announcement2", File = "announcement2.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.arrow", File = "arrow.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.arrow2", File = "arrow2.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.arrow3", File = "arrow3.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.back", File = "back.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bag", File = "bag.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.ban", File = "ban.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bank", File = "bank.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.basket", File = "basket.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.boost", File = "boost.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bulb", File = "bulb.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.calendar", File = "calendar.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.card", File = "card.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.box", File = "cardbox.png", Category = "comercio", Recolorable = true, AssetId = "" }, -- era exodus.catalog.cardbox
  { Id = "exodus.catalog.cart", File = "cart.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cast", File = "cast.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.chart", File = "chart.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.code", File = "chevron.png", Category = "acoes", Recolorable = true, AssetId = "" }, -- era exodus.catalog.chevron
  { Id = "exodus.catalog.chevron", File = "chevron_arrow.png", Category = "navegacao", Recolorable = true, AssetId = "" }, -- era exodus.catalog.chevron_arrow
  { Id = "exodus.catalog.clock", File = "clock.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cloud", File = "cloud.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.coin", File = "coin.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.colors", File = "colors.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.apps", File = "commands.png", Category = "sistema", Recolorable = true, AssetId = "" }, -- era exodus.catalog.commands
  { Id = "exodus.catalog.wrench", File = "config.png", Category = "acoes", Recolorable = true, AssetId = "" }, -- era exodus.catalog.config
  { Id = "exodus.catalog.controller", File = "controller.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.correct", File = "correct.png", Category = "status", Recolorable = false, AssetId = "" },
  { Id = "exodus.catalog.coupon", File = "coupon.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.delete", File = "delete.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dislike", File = "deslike.png", Category = "status", Recolorable = true, AssetId = "" }, -- era exodus.catalog.deslike
  { Id = "exodus.catalog.diamond", File = "diamond.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dir", File = "dir.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dollar", File = "dollar.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.donation", File = "donation.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.donation2", File = "donation2.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.double_check", File = "double_check.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.double_speech", File = "double_speech.png", Category = "comunicacao", Recolorable = true, AssetId = "" }, -- DUPLICATA de message.png (mesmo desenho); remover = 148 entradas
  { Id = "exodus.catalog.early_developer", File = "early_developer.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.edit", File = "edit.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.embed", File = "embed.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.fire", File = "fire.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.flag", File = "flag.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.folder", File = "folder.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.forbidden", File = "forbidden.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.ghost", File = "ghost.png", Category = "marca", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.gift", File = "gift.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.gift2", File = "gift2.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.git", File = "git.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.github", File = "github.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.giveaway", File = "giveaway.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.group", File = "group.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.tools", File = "hammer.png", Category = "acoes", Recolorable = true, AssetId = "" }, -- era exodus.catalog.hammer
  { Id = "exodus.catalog.headset", File = "headset.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.headset_muted", File = "headset_muted.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.heart", File = "heart.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.heart_chat", File = "heart2.png", Category = "comunicacao", Recolorable = true, AssetId = "" }, -- era exodus.catalog.heart2
  { Id = "exodus.catalog.home", File = "home.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wrench2", File = "hrench2.png", Category = "acoes", Recolorable = true, AssetId = "" }, -- era exodus.catalog.hrench2
  { Id = "exodus.catalog.image", File = "image.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.infinity", File = "infinity.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.information", File = "information.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.interrogation", File = "interrogation.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.javascript", File = "javascript.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.king", File = "king.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.leaf", File = "leaf.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.light", File = "light.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.light_on", File = "light_on.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.like", File = "like.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.link", File = "link.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.listening_music", File = "listening_music.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.location", File = "location.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.lock", File = "lock.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.mail", File = "mail2.png", Category = "comunicacao", Recolorable = true, AssetId = "" }, -- era exodus.catalog.mail2
  { Id = "exodus.catalog.member", File = "member.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.members", File = "members.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.message", File = "message.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.microphone", File = "microphone.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.microphone_muted", File = "microphone_muted.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.minus", File = "minus.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.mobile", File = "mobile.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.moon", File = "moon.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.music", File = "music.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.paint", File = "paint.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.partner", File = "partner.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.pause", File = "pause.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.php", File = "php.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.picpay", File = "picpay.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.pin", File = "pin.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.pix", File = "pix.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.planet", File = "planet.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.play", File = "play.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.plus", File = "plus.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.power", File = "power.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.pushin_pay", File = "pushin_pay.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.python", File = "python.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.question", File = "question.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.reaction", File = "reaction.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.reaction_add", File = "reaction_add.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.receipt", File = "receipt.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.relations", File = "relations.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.reload", File = "reload.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.robot", File = "robot.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.rocket", File = "rocket.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.mention", File = "role.png", Category = "comunicacao", Recolorable = true, AssetId = "" }, -- era exodus.catalog.role
  { Id = "exodus.catalog.route", File = "route.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.save", File = "save.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.science", File = "science.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.search", File = "search.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.settings", File = "settings.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.settings2", File = "settings2.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.shield", File = "shield.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.shield_star", File = "shield_star.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.slash", File = "slash.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.solar_system", File = "solar_system.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.sound", File = "sound.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.sparkles", File = "sparkles.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.speech", File = "speech.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.speech2", File = "speech2.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.speech3", File = "speech3.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.star", File = "star.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.store", File = "store.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.student", File = "student.png", Category = "pessoas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.sword", File = "sword.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.swords", File = "swords.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.telegram", File = "telegram.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.hashtag", File = "textc.png", Category = "acoes", Recolorable = true, AssetId = "" }, -- era exodus.catalog.textc
  { Id = "exodus.catalog.thunder", File = "thunder.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.ticket", File = "ticket.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.time", File = "time.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.trophy", File = "trophy.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.truck", File = "truck.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.typescript", File = "typescript.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.typescript2", File = "typescript2.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.unlock", File = "unlock.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.verified", File = "verified.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.voice", File = "voice.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.voice_lock", File = "voice_lock.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.vscode", File = "vscode.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wallet", File = "wallet.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wand", File = "wand.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bell", File = "warn.png", Category = "status", Recolorable = true, AssetId = "" }, -- era exodus.catalog.warn
  { Id = "exodus.catalog.web", File = "web.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.website", File = "website.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.whatsapp", File = "whatsapp.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wifi", File = "wifi.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wifi_alert", File = "wifi2.png", Category = "sistema", Recolorable = true, AssetId = "" }, -- era exodus.catalog.wifi2
  { Id = "exodus.catalog.wrong", File = "wrong.png", Category = "status", Recolorable = false, AssetId = "" },
}

-- Índice do catálogo por Id, para o resolveImage e o applyRecolor.
local CATALOG_BY_ID = {}
for _, entry in ipairs(CATALOG) do
  CATALOG_BY_ID[entry.Id] = entry
end


function Assets.register(name, image, opts)
  if type(name) ~= "string" or name == "" then
    warn("[ExodusUi] RegisterAsset precisa de um nome.")
    return nil
  end
  if type(image) ~= "string" or image == "" then
    warn("[ExodusUi] RegisterAsset('" .. name .. "') precisa de uma imagem.")
    return nil
  end
  opts = opts or {}
  registry[name] = {
    Image = image,
    Recolorable = opts.Recolorable == true,
    Builtin = false,
  }
  return registry[name]
end

function Assets.set(name, image, opts)
  local entry = registry[name]
  if not entry then
    warn("[ExodusUi] SetAsset: asset desconhecido '" .. tostring(name) .. "'.")
    return nil
  end
  if type(image) == "string" and image ~= "" then
    entry.Image = image
    entry.Builtin = false
    entry.Recolorable = false
  end
  if type(opts) == "table" and opts.Recolorable ~= nil then
    entry.Recolorable = opts.Recolorable == true
  end
  return entry
end

function Assets.get(name)
  local entry = registry[name]
  if not entry then
    return nil
  end
  return { Image = entry.Image, Recolorable = entry.Recolorable }
end

function Assets.isRegistered(name)
  return registry[name] ~= nil
end

-- Devolve uma cópia do catálogo (tabela CATALOG). Só leitura: não
-- registra nada nem carrega nenhuma imagem. O desenvolvedor registra
-- as entradas que quiser com RegisterAsset(id, "rbxassetid://...").
function Assets.catalog()
  local out = {}
  for i, entry in ipairs(CATALOG) do
    out[i] = {
      Id = entry.Id,
      File = entry.File,
      Category = entry.Category,
      Recolorable = entry.Recolorable,
      AssetId = entry.AssetId,
    }
  end
  return out
end

-- Resolve um Icon para a string de imagem do Roblox.
-- Retorna nil quando o nome nao e registrado nem rbxassetid.
function Assets.resolveImage(icon)
  if type(icon) ~= "string" or icon == "" then
    return nil
  end
  if string.sub(icon, 1, 13) == "rbxassetid://" or string.sub(icon, 1, 11) == "rbxasset://" then
    return icon
  end
  local entry = registry[icon]
  if not entry then
    -- Entrada do catálogo sem rbxassetid registrado: baixa o PNG do
    -- repo (GitHub raw) e usa o arquivo do executor. Sem rede/arquivo,
    -- devolve nil e createIcon desenha o placeholder (a UI nunca
    -- quebra). Um rbxassetid registrado via RegisterAsset cai no
    -- `entry` acima e continua tendo precedência.
    local catalogEntry = CATALOG_BY_ID[icon]
    if catalogEntry then
      return Icons.resolveCatalog(catalogEntry.File)
    end
    warn("[ExodusUi] Asset desconhecido: '" .. icon .. "'.")
    return nil
  end
  if entry.Image == "logo" then
    return Icons.resolveLogo()
  end
  if entry.Catalog then
    -- Builtin com PNG no catálogo (ex.: exodus.lock -> lock.png):
    -- tenta o PNG do repo primeiro; sem ele, cai para o vetor
    -- (o `entry.Builtin` abaixo devolve nil).
    local catalogEntry = CATALOG_BY_ID[entry.Catalog]
    if catalogEntry then
      local path = Icons.resolveCatalog(catalogEntry.File)
      if path then
        return path
      end
    end
  end
  if entry.Builtin then
    -- Vetor embutido (close / check / information / lock / assists /
    -- settings / chevron / minimize / restart / emblem / ...): nao tem
    -- string de imagem; createIcon desenha com Frames.
    return nil
  end
  return entry.Image
end

-- Aplica a cor do tema num ImageLabel, so se o asset for Recolorable.
-- Asset colorido ou sem a flag mantem a cor original. Entrada do
-- catálogo sem registro usa o Recolorable da tabela CATALOG.
function Assets.applyRecolor(imageLabel, icon)
  if not imageLabel or type(icon) ~= "string" then
    return
  end
  local entry = registry[icon] or CATALOG_BY_ID[icon]
  if entry and entry.Recolorable then
    imageLabel.ImageColor3 = entry.Builtin and Theme.current.Icon or Theme.current.AccentLight
  else
    imageLabel.ImageColor3 = Color3.new(1,1,1)
  end
end

-- Cria um icone dentro de `parent`, respeitando o Recolorable.
-- Nomes embutidos de vetor (close/check/information) usam Icons.create.
function Assets.createIcon(parent, icon, properties)
  properties = properties or {}
  if type(icon) ~= "string" or icon == "" then
    return nil
  end
  local entry = registry[icon]
  local builtinName = entry and entry.Image or nil
  if builtinName == "close" or builtinName == "check" or builtinName == "information" then
    local vector = Icons.create(parent, builtinName, properties)
    vector:SetAttribute("ExodusVector", icon)
    return vector
  end
  local image = Assets.resolveImage(icon)
  -- Vetor embutido (globe, emblem, adjust, document, restart e os
  -- demais sem imagem): desenha com Frames. Os nomes listados sao
  -- sempre vetor e nem passam por arquivo.
  -- Dois nomes NÃO estão na lista, de propósito: "lock" e o caminho
  -- "rbxasset://" (getcustomasset). O cadeado tenta o lock.png do
  -- catálogo; quando o PNG baixa, `image` não é nil e o ImageLabel é
  -- usado — sem o PNG, `not image` é true e o vetor é desenhado
  -- (fallback). E o `rbxasset://` existia para os fallbacks dos PNGs
  -- base64 (removidos); hoje o único caminho com esse prefixo vindo
  -- de um builtin é o getcustomasset (logo e lock baixados) — e esse
  -- caminho TEM que virar ImageLabel, não vetor. Com o teste, o logo
  -- PNG e o lock PNG seriam engolidos pelo vetor mesmo depois de
  -- baixados (o mock do teste devolve "rbxasset://" .. path).
  if entry and entry.Builtin and (not image or builtinName == "globe" or builtinName == "emblem" or builtinName == "adjust" or builtinName == "document" or builtinName == "restart") then
    local vector = Instance.new("Frame")
    vector.BackgroundTransparency = 1
    vector.Name = "Icon"
    vector.Size = UDim2.fromScale(1,1)
    vector:SetAttribute("ExodusVector", icon)
    local function line(x,y,width,height,angle,ring)
      local part = Instance.new("Frame")
      part.AnchorPoint = Vector2.new(.5,.5)
      part.Position = UDim2.fromScale(x,y)
      part.Size = UDim2.fromScale(width,height)
      part.Rotation = angle or 0
      part.BackgroundColor3 = Theme.current.Icon
      part.BorderSizePixel = 0
      part.Parent = vector
      local radius = Instance.new("UICorner")
      radius.CornerRadius = UDim.new(.5,0)
      radius.Parent = part
      if ring then
        part.BackgroundTransparency = 1
        local stroke = Instance.new("UIStroke")
        stroke.Color = Theme.current.Icon
        stroke.Thickness = 1.5
        stroke.Parent = part
      end
      return part
    end
    if builtinName == "assists" then
      line(.31,.3,.56,.11,-38)
      line(.69,.3,.56,.11,38)
      line(.21,.65,.11,.48)
      line(.79,.65,.11,.48)
      line(.5,.86,.66,.11)
    elseif builtinName == "document" then
      line(.5,.5,.68,.88,0,true)
      line(.5,.38,.4,.08)
      line(.5,.54,.4,.08)
      line(.44,.7,.28,.08)
    elseif builtinName == "adjust" then
      line(.61,.29,.58,.09)
      line(.39,.71,.58,.09)
      line(.24,.29,.23,.23,0,true)
      line(.76,.71,.23,.23,0,true)
    elseif builtinName == "settings" then
      line(.5,.5,.64,.64,0,true)
      line(.5,.5,.24,.24,0,true)
      for i=0,7 do
        local r = i*math.pi/4
        line(.5+.39*math.cos(r),.5+.39*math.sin(r),.19,.12,i*45)
      end
    elseif builtinName == "globe" then
      line(.5,.5,.86,.86,0,true)
      line(.5,.5,.36,.86,0,true)
      line(.5,.5,.86,.08)
    elseif builtinName == "chevron" then
      line(.33,.5,.49,.12,42)
      line(.67,.5,.49,.12,-42)
    elseif builtinName == "minimize" then
      line(.5,.5,.72,.12)
    elseif builtinName == "restart" then
      -- Seta circular (reiniciar): arco aberto em segmentos + ponta de
      -- seta no vao (topo direito), estilo Lucide "rotate-cw". O vao
      -- deixa claro que e uma seta circular, nao um circulo. Vetor,
      -- como o close/check/information — nada de base64 nem rbxassetid.
      local r = 0.34
      for i = 0, 9 do
        local deg = 45 + i * 30
        local rad = math.rad(deg)
        line(0.5 + r * math.cos(rad), 0.5 + r * math.sin(rad), 0.19, 0.08, deg + 90)
      end
      -- Ponta de seta no vao, apontando para a direita (sentido horario).
      line(0.74, 0.16, 0.30, 0.10, 45)
      line(0.74, 0.30, 0.30, 0.10, -45)
    elseif builtinName == "lock" then
      -- Cadeado (Lucide "lock"): arco + corpo arredondado + fechadura.
      -- Fallback do lock.png do catálogo: só desenha quando o PNG não
      -- baixou (sem rede, arquivo ainda não no repo). O arco e um anel
      -- cuja base fica escondida atras do corpo, entao vira um arco. A
      -- fechadura usa a cor do painel (como o rosto do fantasma), para
      -- parecer um buraco no corpo. Vetor, branco, para receber a cor
      -- do tema (Recolorable = true).
      line(.5, .30, .42, .42, 0, true)
      line(.5, .70, .62, .42, 0)
      local function hole(x, y, width, height)
        local mark = line(x, y, width, height, 0)
        mark.BackgroundColor3 = Theme.current.Panel
        mark:SetAttribute("Hole", true)
      end
      hole(.5, .66, .10, .10)
      hole(.5, .76, .07, .12)
    else
      -- Monochrome ghost silhouette. The original full-color PNG stays untinted.
      line(.46,.43,.7,.7)
      line(.46,.61,.76,.4,-12)
      line(.24,.75,.29,.28)
      line(.48,.8,.28,.28)
      line(.73,.73,.26,.28)
      line(.17,.56,.29,.2,-30)
      line(.8,.42,.3,.22,30)
      local function face(x,y,width,height,angle)
        local mark = line(x,y,width,height,angle)
        mark.BackgroundColor3 = Theme.current.Panel
        mark:SetAttribute("Face",true)
      end
      face(.32,.41,.13,.055,10)
      face(.32,.44,.13,.055,-22)
      face(.53,.36,.08,.12,-18)
      face(.46,.54,.17,.11,-18)
    end
    vector.Parent = parent
    return vector
  end
  if not image then
    -- Fallback: asset sem imagem resolvida (nome desconhecido, entrada
    -- do catálogo sem AssetId registrado, ou logo sem acesso a arquivo).
    -- Em vez de devolver nil e deixar o botão vazio, desenha um
    -- placeholder de vetor ("imagem") com a cor do tema: a UI nunca
    -- quebra por asset inválido. O placeholder carrega os atributos
    -- ExodusAsset (nome pedido) e ExodusPlaceholder (true).
    local holder = Instance.new("Frame")
    holder.Name = "Icon"
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.Position = UDim2.fromScale(0.5, 0.5)
    holder.Size = UDim2.fromOffset(18, 18)
    holder.ZIndex = parent.ZIndex + 1
    for key, value in pairs(properties) do
      pcall(function()
        holder[key] = value
      end)
    end
    local tint = Theme.current.Icon
    local outline = Instance.new("UIStroke")
    outline.Color = tint
    outline.Thickness = 1
    outline.Parent = holder
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 3)
    corner.Parent = holder
    local sun = Instance.new("Frame")
    sun.AnchorPoint = Vector2.new(0.5, 0.5)
    sun.Position = UDim2.fromScale(0.3, 0.32)
    sun.Size = UDim2.fromOffset(4, 4)
    sun.BackgroundColor3 = tint
    sun.BorderSizePixel = 0
    sun.Parent = holder
    local sunCorner = Instance.new("UICorner")
    sunCorner.CornerRadius = UDim.new(0.5, 0)
    sunCorner.Parent = sun
    local function seg(x, y, w, angle)
      local part = Instance.new("Frame")
      part.AnchorPoint = Vector2.new(0.5, 0.5)
      part.Position = UDim2.fromScale(x, y)
      part.Size = UDim2.fromScale(w, 0.09)
      part.Rotation = angle
      part.BackgroundColor3 = tint
      part.BorderSizePixel = 0
      part.Parent = holder
      local c = Instance.new("UICorner")
      c.CornerRadius = UDim.new(0.5, 0)
      c.Parent = part
    end
    seg(0.35, 0.68, 0.42, -38)
    seg(0.68, 0.68, 0.5, 38)
    holder:SetAttribute("ExodusAsset", icon)
    holder:SetAttribute("ExodusPlaceholder", true)
    holder.Parent = parent
    return holder
  end
  local label = Instance.new("ImageLabel")
  label.Name = "Icon"
  label.BackgroundTransparency = 1
  label.BorderSizePixel = 0
  label.Image = image
  label.ScaleType = Enum.ScaleType.Fit
  label.AnchorPoint = Vector2.new(0.5, 0.5)
  label.Position = UDim2.fromScale(0.5, 0.5)
  label.Size = UDim2.fromOffset(18, 18)
  label.ZIndex = parent.ZIndex + 1
  for key, value in pairs(properties) do
    pcall(function()
      label[key] = value
    end)
  end
  Assets.applyRecolor(label, icon)
  label:SetAttribute("ExodusAsset", icon)
  label.Parent = parent
  return label
end

return Assets
