--!optimize 2
-- Icons embutidos da ExodusUi.
--
-- Vetores (close / check / information) sao desenhados com Frames, sem
-- nenhum arquivo. O logo do fantasma e a imagem PNG do pacote de rework
-- (`assets/ghost-logo.png`, hospedada no GitHub raw): ela e baixada via
-- HttpGet e salva na pasta "ExodusUi" do executor (mesmo mecanismo que
-- a v1 usava para PNGs). Sem HttpGet/writefile/getcustomasset (ex.: no
-- Studio), o logo cai para o fantasma vetorial (`exodus.emblem`).
-- O mesmo mecanismo baixa os PNGs do catálogo (`assets/catalog/`,
-- GitHub raw) quando uma entrada nao tem rbxassetid registrado — ver
-- `Icons.resolveCatalog`. Nenhum PNG fica embutido em base64 aqui.

local Theme = require(script.Parent.theme)
local Env = require(script.Parent.Parent.core.env)
local Spec = require(script.Parent.Parent.foundation.spec)

local Icons = {}

local LOGO_URL = "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/ghost-logo.png"
local LOGO_VERSION = "1"
local logoCache

local CATALOG_URL = "https://raw.githubusercontent.com/Repp35/ExodusUi/main/assets/catalog/"
local CATALOG_VERSION = "1"
local catalogCache = {}

-- Salva bytes (PNG) na pasta do executor e devolve o caminho do
-- getcustomasset. So escreve uma vez: se o arquivo ja existe,
-- reutiliza (o nome leva a versao do logo, para invalidar o cache
-- quando o PNG mudar). Sem writefile/getcustomasset, devolve nil.
local function writeAsset(folder, fileName, bytes)
  local writefile = Env.get("writefile")
  local getcustomasset = Env.get("getcustomasset") or Env.get("getsynasset")
  if not writefile or not getcustomasset then
    return nil
  end
  local ok, asset = pcall(function()
    if Env.get("isfolder") and not Env.get("isfolder")(folder) then
      Env.get("makefolder")(folder)
    end
    local path = folder .. "/" .. fileName
    if not Env.get("isfile") or not Env.get("isfile")(path) then
      writefile(path, bytes)
    end
    return getcustomasset(path)
  end)
  if ok then
    return asset
  end
  return nil
end

-- Baixa o PNG do logo do GitHub raw e salva na pasta do executor.
-- Devolve o caminho do getcustomasset, ou nil se nao der (sem HttpGet,
-- sem executor, sem rede). O resultado fica em cache: nil = nao
-- tentado, false = falhou, string = caminho.
function Icons.resolveLogo()
  if logoCache ~= nil then
    return logoCache or nil
  end
  local png
  local ok = pcall(function()
    png = game:HttpGet(LOGO_URL)
  end)
  local path
  if ok and type(png) == "string" and png ~= "" then
    path = writeAsset("ExodusUi", "ui_logo_ghost_" .. LOGO_VERSION .. ".png", png)
  end
  logoCache = path or false
  return path
end

-- Baixa um PNG do catálogo do GitHub raw e salva na pasta do executor.
-- `file` é o nome do arquivo da entrada do catálogo (ex.: "lock.png").
-- Devolve o caminho do getcustomasset, ou nil se não der (sem HttpGet,
-- sem executor, sem rede, ou arquivo ainda não no repo). O resultado
-- fica em cache por arquivo (baixa uma vez só, reutiliza): nil = não
-- tentado, false = falhou, string = caminho. O warn sai uma vez por
-- arquivo que falhar, para o desenvolvedor ver que o PNG não baixou.
function Icons.resolveCatalog(file)
  if type(file) ~= "string" or file == "" then
    return nil
  end
  local cached = catalogCache[file]
  if cached ~= nil then
    return cached or nil
  end
  local safe = string.gsub(file, "[^%w%.%-_]", "_")
  local png
  local ok = pcall(function()
    png = game:HttpGet(CATALOG_URL .. file)
  end)
  local path
  if ok and type(png) == "string" and png ~= "" then
    path = writeAsset("ExodusUi", "ui_catalog_" .. CATALOG_VERSION .. "_" .. safe, png)
  end
  if not path then
    warn("[ExodusUi] Não baixou o asset do catálogo '" .. file .. "' (sem rede, sem executor, ou arquivo ainda não no repo).")
  end
  catalogCache[file] = path or false
  return path
end

function Icons.create(parent, name, properties)
  local theme = Theme.current
  local tint = (properties and properties.ImageColor3) or theme.Icon
  if name == "close" then
    local icon = Instance.new("Frame")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.fromOffset(Spec.ICON_SM, Spec.ICON_SM)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    local function line(angle)
      local part = Instance.new("Frame")
      part.Name = "Line"
      part.BackgroundColor3 = tint
      part.BorderSizePixel = 0
      part.Size = UDim2.new(1, 0, 0, 2)
      part.AnchorPoint = Vector2.new(0.5, 0.5)
      part.Position = UDim2.fromScale(0.5, 0.5)
      part.Rotation = angle
      part.Parent = icon
    end
    line(45)
    line(-45)
    for key, value in pairs(properties or {}) do
      if key ~= "ImageColor3" and key ~= "ImageTransparency" then
        icon[key] = value
      end
    end
    icon.Parent = parent
    return icon
  end
  if name == "check" then
    local icon = Instance.new("Frame")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.fromOffset(Spec.ICON_SM, Spec.ICON_SM)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    local function line(angle, length, x, y)
      local part = Instance.new("Frame")
      part.Name = "Line"
      part.BackgroundColor3 = tint
      part.BorderSizePixel = 0
      part.Size = UDim2.new(length, 0, 0, 2)
      part.AnchorPoint = Vector2.new(0.5, 0.5)
      part.Position = UDim2.new(x, 0, y, 0)
      part.Rotation = angle
      part.Parent = icon
    end
    line(45, 0.34, 0.3, 0.56)
    line(-45, 0.62, 0.62, 0.47)
    for key, value in pairs(properties or {}) do
      if key ~= "ImageColor3" and key ~= "ImageTransparency" then
        icon[key] = value
      end
    end
    icon.Parent = parent
    return icon
  end
  if name == "information" then
    local icon = Instance.new("Frame")
    icon.Name = "Icon"
    icon.BackgroundTransparency = 1
    icon.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    local ring = Instance.new("Frame")
    ring.Name = "Ring"
    ring.BackgroundTransparency = 1
    ring.Size = UDim2.fromScale(1, 1)
    local stroke = Instance.new("UIStroke")
    stroke.Color = tint
    stroke.Thickness = 1.5
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = ring
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0.5, 0)
    corner.Parent = ring
    ring.Parent = icon
    local function mark(size, y)
      local part = Instance.new("Frame")
      part.Name = "Mark"
      part.BackgroundColor3 = tint
      part.BorderSizePixel = 0
      part.Size = UDim2.fromOffset(size, size)
      part.AnchorPoint = Vector2.new(0.5, 0)
      part.Position = UDim2.new(0.5, 0, y, 0)
      local dotCorner = Instance.new("UICorner")
      dotCorner.CornerRadius = UDim.new(0.5, 0)
      dotCorner.Parent = part
      part.Parent = icon
    end
    mark(3, 0.22)
    mark(3, 0.52)
    for key, value in pairs(properties or {}) do
      if key ~= "ImageColor3" and key ~= "ImageTransparency" then
        icon[key] = value
      end
    end
    icon.Parent = parent
    return icon
  end
  return nil
end

return Icons
