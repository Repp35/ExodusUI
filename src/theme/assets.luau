--!optimize 2
-- Assets da ExodusUi (B7): RegisterAsset / SetAsset / GetAsset.
-- Regra do Recolorable: so asset branco marcado com Recolorable = true
-- recebe Theme.AccentLight (azul-claro quase branco), e so no apply do
-- tema. Asset colorido ou sem a flag nunca e tingido.
-- Icon aceita nome registrado ("exodus.home") ou "rbxassetid://...".

local Theme = require(script.Parent.theme)
local Icons = require(script.Parent.icons)

local Assets = {}

local registry = {}

-- Assets embutidos: logo, close, check, information + os 4 PNGs base64.
local BUILTIN = {
  ["exodus.logo"] = { Image = "logo", Recolorable = false, Builtin = true },
  ["exodus.close"] = { Image = "close", Recolorable = false, Builtin = true },
  ["exodus.check"] = { Image = "check", Recolorable = false, Builtin = true },
  ["exodus.information"] = { Image = "information", Recolorable = false, Builtin = true },
  ["exodus.home"] = { Image = "assists", Recolorable = false, Builtin = true },
  ["exodus.settings"] = { Image = "settings", Recolorable = false, Builtin = true },
  ["exodus.chevron"] = { Image = "chevron", Recolorable = false, Builtin = true },
  ["exodus.minimize"] = { Image = "minimize", Recolorable = false, Builtin = true },
}

for name, entry in pairs(BUILTIN) do
  registry[name] = { Image = entry.Image, Recolorable = entry.Recolorable, Builtin = true }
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
    warn("[ExodusUi] Asset desconhecido: '" .. icon .. "'.")
    return nil
  end
  if entry.Image == "logo" then
    return Icons.resolveLogo()
  end
  local resolved = Icons.resolve(entry.Image)
  if resolved then
    return resolved
  end
  return entry.Image
end

-- Aplica a cor do tema num ImageLabel, so se o asset for Recolorable.
-- Asset colorido ou sem a flag mantem a cor original.
function Assets.applyRecolor(imageLabel, icon)
  if not imageLabel or type(icon) ~= "string" then
    return
  end
  local entry = registry[icon]
  if entry and entry.Recolorable then
    imageLabel.ImageColor3 = Theme.current.AccentLight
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
    return Icons.create(parent, builtinName, properties)
  end
  local image = Assets.resolveImage(icon)
  if not image then
    return nil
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
  if entry and entry.Recolorable then
    label.ImageColor3 = Theme.current.AccentLight
  else
    label.ImageColor3 = Color3.new(1, 1, 1)
  end
  label:SetAttribute("ExodusAsset", icon)
  label.Parent = parent
  return label
end

return Assets
