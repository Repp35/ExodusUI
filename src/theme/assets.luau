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
  ["exodus.close"] = { Image = "close", Recolorable = true, Builtin = true },
  ["exodus.check"] = { Image = "check", Recolorable = true, Builtin = true },
  ["exodus.information"] = { Image = "information", Recolorable = true, Builtin = true },
  ["exodus.home"] = { Image = "assists", Recolorable = true, Builtin = true },
  ["exodus.settings"] = { Image = "settings", Recolorable = true, Builtin = true },
  ["exodus.chevron"] = { Image = "chevron", Recolorable = true, Builtin = true },
  ["exodus.minimize"] = { Image = "minimize", Recolorable = true, Builtin = true },
}

BUILTIN["exodus.emblem"] = { Image = "emblem", Recolorable = true }
BUILTIN["exodus.lock"] = { Image = "lock", Recolorable = true }
BUILTIN["exodus.document"] = { Image = "document", Recolorable = true }
BUILTIN["exodus.adjust"] = { Image = "adjust", Recolorable = true }
BUILTIN["exodus.globe"] = { Image = "globe", Recolorable = true }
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
  -- "lock" e asset de imagem (PNG embutido), nunca vetor: cai no
  -- ImageLabel abaixo; sem acesso a arquivo, resolveImage devolve nil
  -- e createIcon devolve nil (mesmo padrao do logo).
  if builtinName ~= "lock" and entry and entry.Builtin and (not image or builtinName == "globe" or builtinName == "emblem" or builtinName == "adjust" or builtinName == "document" or string.sub(image,1,11) == "rbxasset://") then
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
  Assets.applyRecolor(label, icon)
  label:SetAttribute("ExodusAsset", icon)
  label.Parent = parent
  return label
end

return Assets
