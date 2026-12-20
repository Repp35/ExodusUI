--!optimize 2
-- Spec visual da ExodusUi: tamanhos, espacamentos, raio e fontes.
-- Reaproveitado de foundation/spec.luau da base (mesmos numeros).
-- Fonte: uma funcao so de resolucao (B6) — valor invalido cai para Gotham.

local Spec = {}

Spec.PANEL_W = 580
Spec.PANEL_H = 460
Spec.TAB_WIDTH = 160
Spec.TITLE_H = 50
Spec.FOOTER_H = 44
Spec.PAD = 14
Spec.GAP = 12
Spec.BLOCK_GAP = 12
Spec.CARD_GAP = 6
Spec.CARD_H = 44
Spec.SLIDER_H = 60
Spec.NAV_BUTTON_H = 44
Spec.SECTION_TEXT_SIZE = 11
Spec.TITLE_TEXT_SIZE = 16
Spec.TEXT = { body = 12, caption = 10, control = 13, title = 16 }
Spec.SCROLLBAR = 3
Spec.HIT = 44
Spec.SAFE_MARGIN = 12
Spec.COMPACT_WIDTH = 560
Spec.MINI_SIZE = 48
Spec.MINI_PADDING = 6
Spec.BRANCH_INSET = 12
Spec.BRANCH_PADDING = 8
Spec.DRAG_THRESHOLD = 6
Spec.RESIZE_HOLD = 0.38
Spec.LAYER = { Auxiliary = 1, Panel = 10, Popup = 40, Dialog = 60, Notification = 50 }
Spec.RADIUS = { panel = 14, card = 10, control = 8, pill = 999, square = 13 }

local function fontFaceFamily(family, labelWeight)
  local ok, faces = pcall(function()
    return {
      body = Font.new(family, Enum.FontWeight.Regular),
      medium = Font.new(family, Enum.FontWeight.Medium),
      label = Font.new(family, labelWeight or Enum.FontWeight.SemiBold),
      strong = Font.new(family, Enum.FontWeight.Bold),
      black = Font.new(family, Enum.FontWeight.Heavy),
    }
  end)
  if ok and faces then
    return faces
  end
  return nil
end

-- Forward declaration: as funcoes dentro da tabela referenciam FontFamilies,
-- e o local so entraria em escopo depois do construtor sem isso.
local FontFamilies
local okLabel, semibold = pcall(function()
  return Font.new(Font.fromEnum(Enum.Font.Gotham).Family, Enum.FontWeight.SemiBold)
end)
FontFamilies = {
  Gotham = function()
    return {
      body = Enum.Font.Gotham,
      medium = Enum.Font.GothamMedium,
      label = okLabel and semibold or Enum.Font.GothamMedium,
      strong = Enum.Font.GothamBold,
      black = Enum.Font.GothamBlack,
    }
  end,
  Montserrat = function()
    return fontFaceFamily("rbxasset://fonts/families/Montserrat.json") or FontFamilies.Gotham()
  end,
  SourceSans = function()
    return fontFaceFamily("rbxasset://fonts/families/SourceSansPro.json") or FontFamilies.Gotham()
  end,
  BuilderSans = function()
    return fontFaceFamily("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Medium) or FontFamilies.Gotham()
  end,
}

Spec.fontFaceFamily = function(family)
  return fontFaceFamily(family) or FontFamilies.Gotham()
end

-- Resolve qualquer fonte aceita (Enum.Font, FontFace ou string "Gotham")
-- para um conjunto { body, medium, label, strong, black }.
-- Valor invalido ou indisponivel cai para Gotham. Uma funcao so, usada
-- por todos os componentes.
local resolvedFamilies = {}

function Spec.resolveFont(font)
  if type(font) == "table" and font.body and font.label then
    return font
  end
  if font == nil or font == Enum.Font.Gotham then
    return FontFamilies.Gotham()
  end
  if type(font) == "string" then
    if resolvedFamilies[font] then return resolvedFamilies[font] end
    local builder = FontFamilies[font]
    if builder then
      local ok, faces = pcall(builder)
      if ok and faces then
        resolvedFamilies[font] = faces
        return faces
      end
    end
    return FontFamilies.Gotham()
  end
  local fontType = nil
  pcall(function()
    fontType = typeof(font)
  end)
  -- Duck-typing: em ambientes sem typeof completo, um EnumItem tem
  -- Name + EnumType (ex.: Enum.Font.Gotham).
  if fontType == "EnumItem" or (type(font) == "table" and font.Name ~= nil and font.EnumType ~= nil) then
    -- Enum.Font.*: usa o proprio item em todos os pesos.
    return { body = font, medium = font, label = font, strong = font, black = font }
  end
  if fontType == "Font" or fontType == "FontFace" then
    return { body = font, medium = font, label = font, strong = font, black = font }
  end
  return FontFamilies.Gotham()
end

-- Aplica a fonte resolvida num TextLabel/TextButton/TextBox.
function Spec.applyFont(object, font, role)
  local faces = Spec.resolveFont(font)
  local face = faces[role or "body"] or faces.body
  local ok = pcall(function()
    if typeof(face) == "EnumItem" then
      object.Font = face
    else
      object.FontFace = face
    end
  end)
  if not ok then
    pcall(function()
      object.Font = Enum.Font.Gotham
    end)
  end
end

function Spec.applyTextRole(object, font)
  if not (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) then return end
  local role = object:GetAttribute("ExodusFontRole")
  if not role then
    role = object.Font == Enum.Font.GothamBold and "strong"
      or (object.Font == Enum.Font.GothamMedium and "label" or "body")
    object:SetAttribute("ExodusFontRole", role)
  end
  Spec.applyFont(object, font, role)
end

function Spec.textColor(object, defaultColor)
  local node = object
  local role = "ExodusTextColor_" .. object.Name:gsub("[^%w_]", "_")
  while node do
    local color = node:GetAttribute(role) or node:GetAttribute("ExodusTextColor")
    if typeof(color) == "Color3" then return color end
    node = node.Parent
  end
  return defaultColor
end

function Spec.refreshTextColor(object)
  if object:IsA("TextLabel") or object:IsA("TextBox") or object:IsA("TextButton") then
    object.TextColor3 = Spec.textColor(object, object.TextColor3)
  end
end

function Spec.setTextColor(root, color, role)
  if typeof(color) ~= "Color3" then return end
  if role ~= nil and (type(role) ~= "string" or not role:match("^[%w_]+$")) then return end
  root:SetAttribute(role and ("ExodusTextColor_" .. role) or "ExodusTextColor", color)
  Spec.refreshTextColor(root)
  for _, object in ipairs(root:GetDescendants()) do Spec.refreshTextColor(object) end
end

return Spec
