--!strict
--!optimize 2
-- [[ assets ]]

local Depth = require(script.Parent.depth)
local Theme = require(script.Parent.theme)
local Icons = require(script.Parent.icons)
local Assets = {}
local instances = setmetatable({}, { __mode = "k" })
local foregrounds = setmetatable({}, { __mode = "k" })

-- asset subscribers
local function refresh(name, image)
  for label, key in pairs(instances) do
    if key == name and label.Parent then
      label.Image = image
      Assets.applyRecolor(label, name)
    end
  end
end

-- built-in assets
local registry = {
  ["exodus.logo"] = { Image = "ghost-logo.png", Recolorable = false, Builtin = true },
  ["exodus.close"] = { Image = "x.png", Recolorable = true, Builtin = true },
  ["exodus.check"] = { Image = "check.png", Recolorable = true, Builtin = true },
  ["exodus.information"] = { Image = "information.png", Recolorable = true, Builtin = true },
  ["exodus.home"] = { Image = "home.png", Recolorable = true, Builtin = true },
  ["exodus.settings"] = { Image = "settings.png", Recolorable = true, Builtin = true },
  ["exodus.chevron"] = { Image = "chevron-down.png", Recolorable = true, Builtin = true },
  ["exodus.minimize"] = { Image = "minus.png", Recolorable = true, Builtin = true },
  ["exodus.restart"] = { Image = "reload.png", Recolorable = true, Builtin = true },
  ["exodus.emblem"] = { Image = "ghost.png", Recolorable = true, Builtin = true },
  ["exodus.lock"] = { Image = "lock.png", Recolorable = true, Builtin = true },
  ["exodus.document"] = { Image = "file-text.png", Recolorable = true, Builtin = true },
  ["exodus.adjust"] = { Image = "sliders-horizontal.png", Recolorable = true, Builtin = true },
  ["exodus.globe"] = { Image = "web.png", Recolorable = true, Builtin = true },
  ["exodus.overflow"] = { Image = "ellipsis.png", Recolorable = true, Builtin = true },
  ["exodus.rating-outline"] = { Image = "rating-star-outline.png", Recolorable = true, Builtin = true, Local = true },
  ["exodus.rating-fill"] = { Image = "rating-star-fill.png", Recolorable = true, Builtin = true, Local = true },
  ["exodus.resize"] = { Image = "move-diagonal-2.png", Recolorable = true, Builtin = true },
}

-- icon catalog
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
  { Id = "exodus.catalog.box", File = "cardbox.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cart", File = "cart.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cast", File = "cast.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.chart", File = "chart.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.code", File = "chevron.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.chevron", File = "chevron_arrow.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.clock", File = "clock.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cloud", File = "cloud.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.coin", File = "coin.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.colors", File = "colors.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.apps", File = "commands.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wrench", File = "config.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.controller", File = "controller.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.correct", File = "correct.png", Category = "status", Recolorable = false, AssetId = "" },
  { Id = "exodus.catalog.coupon", File = "coupon.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.delete", File = "delete.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dislike", File = "deslike.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.diamond", File = "diamond.png", Category = "midia", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dir", File = "dir.png", Category = "arquivos", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.dollar", File = "dollar.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.donation", File = "donation.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.donation2", File = "donation2.png", Category = "comercio", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.double_check", File = "double_check.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.double_speech", File = "double_speech.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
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
  { Id = "exodus.catalog.tools", File = "hammer.png", Category = "acoes", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.headset", File = "headset.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.headset_muted", File = "headset_muted.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.heart", File = "heart.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.heart_chat", File = "heart2.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.home", File = "home.png", Category = "navegacao", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wrench2", File = "hrench2.png", Category = "acoes", Recolorable = true, AssetId = "" },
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
  { Id = "exodus.catalog.mail", File = "mail2.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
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
  { Id = "exodus.catalog.mention", File = "role.png", Category = "comunicacao", Recolorable = true, AssetId = "" },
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
  { Id = "exodus.catalog.hashtag", File = "textc.png", Category = "acoes", Recolorable = true, AssetId = "" },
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
  { Id = "exodus.catalog.bell", File = "warn.png", Category = "status", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.web", File = "web.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.website", File = "website.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.whatsapp", File = "whatsapp.png", Category = "marcas", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wifi", File = "wifi.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wifi_alert", File = "wifi2.png", Category = "sistema", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.wrong", File = "wrong.png", Category = "status", Recolorable = false, AssetId = "" },
  { Id = "exodus.catalog.x", File = "x.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.check", File = "check.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.chevron-down", File = "chevron-down.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.file-text", File = "file-text.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.sliders-horizontal", File = "sliders-horizontal.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.ellipsis", File = "ellipsis.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.move-diagonal-2", File = "move-diagonal-2.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.star-outline", File = "star-outline.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.crosshair", File = "crosshair.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.target", File = "target.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.gauge", File = "gauge.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.activity", File = "activity.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.keyboard", File = "keyboard.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.mouse", File = "mouse.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.monitor", File = "monitor.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.eye", File = "eye.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.eye-off", File = "eye-off.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.camera", File = "camera.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bell-outline", File = "bell.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bell-off", File = "bell-off.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.clipboard", File = "clipboard.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.copy", File = "copy.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.download", File = "download.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.upload", File = "upload.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.refresh-cw", File = "refresh-cw.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.layers", File = "layers.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.map", File = "map.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.compass", File = "compass.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.cpu", File = "cpu.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.terminal", File = "terminal.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.funnel", File = "funnel.png", Category = "interface", Recolorable = true, AssetId = "" },
  { Id = "exodus.catalog.bookmark", File = "bookmark.png", Category = "interface", Recolorable = true, AssetId = "" },
}

-- catalog index
local CATALOG_BY_ID = {}
for _, entry in ipairs(CATALOG) do
  CATALOG_BY_ID[entry.Id] = entry
end

-- assets / register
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
  refresh(name, image)
  return registry[name]
end

-- assets / set
function Assets.set(name, image, opts)
  local entry = registry[name]
  if not entry and CATALOG_BY_ID[name] then return Assets.register(name, image, opts) end
  if not entry then
    warn("[ExodusUi] SetAsset: asset desconhecido '" .. tostring(name) .. "'.")
    return nil
  end
  if type(image) == "string" and image ~= "" then
    entry.Image = image
    entry.Builtin = false
    entry.Recolorable = false
  end
  if type(opts) == "table" and opts.Recolorable ~= nil then entry.Recolorable = opts.Recolorable == true end
  if not entry.Builtin then refresh(name, entry.Image) end
  return entry
end

-- assets / get
function Assets.get(name)
  local entry = registry[name]
  if not entry then return nil end
  return { Image = entry.Image, Recolorable = entry.Recolorable }
end

-- assets / catalog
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

-- assets / resolve image
function Assets.resolveImage(icon)
  if type(icon) ~= "string" or icon == "" then return nil end
  if string.sub(icon, 1, 13) == "rbxassetid://" or string.sub(icon, 1, 11) == "rbxasset://" then return icon end
  local entry = registry[icon]
  if entry then
    if not entry.Builtin then return entry.Image end
    if icon == "exodus.logo" then
      local file = Theme.current.Style.Logo
      if file then return Icons.themeImage(file) or "" end
      return Icons.resolveLogo()
    end
    if entry.Local then return Icons.resolveBuiltin(entry.Image) end
    return Icons.resolveCatalog(entry.Image)
  end
  local item = CATALOG_BY_ID[icon]
  if item then return Icons.resolveCatalog(item.File) end
  return nil
end
local function preload(source)
  if source then pcall(function() game:GetService("ContentProvider"):PreloadAsync({ source }) end) end
end
local function verifyImage(label, source, file, alternate, current, apply)
  if not alternate then return end
  task.delay(2, function()
    if not current() or label.Image ~= source or label.IsLoaded ~= false then return end
    local fallback = Icons.themeImage(file, alternate)
    if not fallback or fallback == source then return end
    preload(fallback)
    if not current() or label.Image ~= source or label.IsLoaded then return end
    apply(fallback)
    task.delay(2, function()
      if current() and label.Image == fallback and label.IsLoaded then Icons.confirmThemeImage(file, alternate) end
    end)
  end)
end
function Assets.artwork(panel, motion)
  local art = Instance.new("ImageLabel")
  art.Name = "ThemeArtwork"
  art.AnchorPoint = Vector2.new(1, 1)
  art.Position = UDim2.fromScale(1, 1)
  art.Size = UDim2.fromScale(1, 1)
  art.BackgroundTransparency = 1
  art.ImageTransparency = 0.22
  art.ScaleType = Enum.ScaleType.Fit
  art.ZIndex = 0
  art.Visible = false
  art.Parent = panel
  local aspect = nil
  local surface = Instance.new("Frame")
  surface.Name = "ThemeSurface"
  surface.Size = UDim2.fromScale(1, 1)
  surface.BorderSizePixel = 0
  surface.ZIndex = art.ZIndex
  surface.Visible = false
  surface.Parent = art
  local surfaceCorner = Instance.new("UICorner")
  surfaceCorner.Parent = surface
  local revision = 0
  return function(animate)
    revision += 1
    local ticket = revision
    local style = Theme.current.Style
    local artwork = style.Artwork
    surface.BackgroundColor3 = Theme.current.Panel
    surface.BackgroundTransparency = math.max(0.35, Theme.current.TransparencyTable.Panel)
    surfaceCorner.CornerRadius = UDim.new(0, Theme.current.RadiusTable.Panel)
    if not artwork then
      surface.Visible = false
      art.Visible = false
      return
    end
    local function loadArtwork(attempt)
      if ticket ~= revision or not art.Parent then return end
      local image = Icons.themeImage(artwork, attempt > 0 and style.ArtworkFallback or nil)
      if not image and attempt < 2 then task.delay(5.1, function() loadArtwork(attempt + 1) end) end
      if image and image ~= art.Image then preload(image) end
      if ticket ~= revision or not art.Parent or not image then return end
      if style.Wallpaper then
        if aspect then
          aspect:Destroy()
          aspect = nil
        end
      elseif not aspect then
        aspect = Instance.new("UIAspectRatioConstraint")
        aspect.AspectRatio = 1000 / 829
        aspect.Parent = art
      end
      art.ScaleType = style.Wallpaper and Enum.ScaleType.Crop or Enum.ScaleType.Fit
      art.Image = image
      art.Visible = true
      surface.Visible = style.Wallpaper == true
      art.ImageTransparency = 0.22
      verifyImage(
        art,
        image,
        artwork,
        style.ArtworkFallback,
        function() return ticket == revision and art.Parent ~= nil end,
        function(fallback) art.Image = fallback end
      )
    end
    task.delay(0, function() loadArtwork(0) end)
  end
end

-- assets / apply recolor
local swaps = setmetatable({}, { __mode = "k" })
local requests = setmetatable({}, { __mode = "k" })
local function swapLogo(label, source, motion)
  local function assign()
    label.ImageRectOffset = Vector2.new(0, 0)
    label.ImageRectSize = Vector2.new(0, 0)
    label.Image = source
  end
  if label.Image == source then return end
  if not motion then
    assign()
    return
  end
  local previous = Instance.new("ImageLabel")
  previous.Name = "PreviousLogo"
  previous.BackgroundTransparency = 1
  previous.Size = UDim2.fromScale(1, 1)
  previous.ScaleType = label.ScaleType
  previous.ImageRectSize = label.ImageRectSize
  previous.ImageRectOffset = label.ImageRectOffset
  previous.Image = label.Image
  previous.ImageTransparency = label.ImageTransparency
  previous.ZIndex = label.ZIndex + 1
  previous.Parent = label
  local target = label.ImageTransparency
  swaps[label] = function()
    motion:to(label, { ImageTransparency = target }, 0)
    motion:to(previous, { ImageTransparency = 1 }, 0)
    previous:Destroy()
    swaps[label] = nil
  end
  label.ImageTransparency = 1
  assign()
  motion:to(label, { ImageTransparency = target }, 0.42)
  motion:to(previous, { ImageTransparency = 1 }, 0.42, function()
    previous:Destroy()
    swaps[label] = nil
  end)
end
local function tint(label, id)
  local entry = registry[id] or CATALOG_BY_ID[id]
  if not entry or not entry.Recolorable then return Color3.new(1, 1, 1) end
  return foregrounds[label] or (entry.Builtin and Theme.current.Icon or Theme.current.AccentLight)
end
function Assets.applyRecolor(imageLabel, icon, motion)
  if not imageLabel or type(icon) ~= "string" then return end
  if icon == "exodus.logo" and registry[icon] and registry[icon].Builtin then
    if swaps[imageLabel] then swaps[imageLabel]() end
    local ticket = {}
    requests[imageLabel] = ticket
    local name = Theme.current.Palette
    local file, alternate = Theme.current.Style.Logo, Theme.current.Style.LogoFallback
    local function loadLogo(attempt)
      if requests[imageLabel] ~= ticket or not imageLabel.Parent then return end
      local themed = file and Icons.themeImage(file, attempt > 0 and alternate or nil)
      if file and not themed and attempt < 2 then
        task.delay(5.1, function() loadLogo(attempt + 1) end)
        return
      end
      local source = themed or (not file and Icons.resolveLogo())
      if motion and source ~= imageLabel.Image then preload(source) end
      if source and requests[imageLabel] == ticket and Theme.current.Palette == name and imageLabel.Parent and registry[icon] and registry[icon].Builtin then
        swapLogo(imageLabel, source, motion)
        verifyImage(
          imageLabel,
          source,
          file,
          alternate,
          function()
            return requests[imageLabel] == ticket and imageLabel.Parent ~= nil and Theme.current.Palette == name and registry[icon] and registry[icon].Builtin
          end,
          function(fallback) swapLogo(imageLabel, fallback, nil) end
        )
      end
    end
    task.delay(0, function() loadLogo(0) end)
  end
  imageLabel.ImageColor3 = tint(imageLabel, icon)
end
Assets.setActive = Depth.iconActive
function Assets.foreground(label, color, active)
  if not label then return end
  if active ~= nil then Assets.setActive(label, active) end
  foregrounds[label] = color
  label.ImageColor3 = tint(label, label:GetAttribute("ExodusAsset"))
end
function Assets.createIcon(parent, icon, properties)
  local image = Assets.resolveImage(icon)
  if not image then return nil end
  properties = properties or {}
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
    pcall(function() label[key] = value end)
  end
  label:SetAttribute("ExodusAsset", icon)
  instances[label] = icon
  Depth.shadow(label, 2, 1, 0.73)
  label.Parent = parent
  Assets.applyRecolor(label, icon)
  return label
end
function Assets.logo(holder, id, motion)
  local old = holder:FindFirstChild("Icon")
  if old and old:GetAttribute("ExodusAsset") == id then return end
  local nextIcon = id and Assets.createIcon(holder, id, { Size = UDim2.fromScale(1, 1) })
  holder.Visible = not not nextIcon
  if old then
    requests[old] = nil
    if swaps[old] then swaps[old]() end
    if motion and nextIcon then
      old.Name = "PreviousLogo"
      nextIcon.ImageTransparency = 1
      motion:to(nextIcon, { ImageTransparency = 0 }, 0.42)
      motion:to(old, { ImageTransparency = 1 }, 0.42, function() old:Destroy() end)
    else
      old:Destroy()
    end
  end
end
function Assets.captionIcon(holder, padding, inset, size, gap)
  local gutter = inset + size + gap
  padding.PaddingLeft = UDim.new(0, gutter)
  padding.PaddingRight = UDim.new(0, inset)
  holder.AnchorPoint = Vector2.new(0, 0.5)
  holder.Position = UDim2.new(0, inset - gutter, 0.5, 0)
  holder.Size = UDim2.fromOffset(size, size)
end

-- assets / preload
function Assets.preload(names, done)
  local results = {}
  local function load()
    for _, name in ipairs(names) do
      if type(name) == "string" then results[name] = Assets.resolveImage(name) or false end
    end
    if done then done(results) end
  end
  if done and task.spawn then
    task.spawn(load)
  else
    load()
  end
  return results
end

return Assets
