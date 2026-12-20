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
Spec.RATE_CARD_H = 64
Spec.NAV_BUTTON_H = 36
Spec.SECTION_TEXT_SIZE = 11
Spec.TITLE_TEXT_SIZE = 16
Spec.TEXT = { body = 12, caption = 10, control = 13, title = 16 }
Spec.SCROLLBAR = 3
Spec.RADIUS = { panel = 14, card = 10, control = 8, pill = 999 }

local function fontFaceFamily(family)
  local ok, faces = pcall(function()
    return {
      body = Font.new(family, Enum.FontWeight.Regular),
      medium = Font.new(family, Enum.FontWeight.Medium),
      label = Font.new(family, Enum.FontWeight.SemiBold),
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
    return fontFaceFamily("rbxasset://fonts/families/BuilderSans.json") or FontFamilies.Gotham()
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

return Spec
