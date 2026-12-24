--!strict
--!optimize 2
-- [[ theme ]]

local Spec = require(script.Parent.Parent.foundation.spec)
local Palettes = require(script.Parent.palettes)
local Theme = {}
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local Exodus = require(script.Parent.defaults)

-- theme state
Theme.themes = { Exodus = Exodus }
Theme.defaultName = "Exodus"
Theme.current = {}
Theme.currentName = nil
local function isPlainTable(value) return typeof(value) == "table" and getmetatable(value) == nil end

-- resolve
local function resolve(defaults, overrides)
  local out = {}
  for key, value in pairs(defaults) do
    if isPlainTable(value) then
      out[key] = resolve(value, isPlainTable(overrides and overrides[key]) and overrides[key] or nil)
    elseif overrides and overrides[key] ~= nil and typeof(overrides[key]) == typeof(value) then
      out[key] = overrides[key]
    else
      out[key] = value
    end
  end
  return out
end
local function luminance(color)
  local function linear(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
  return 0.2126 * linear(color.R) + 0.7152 * linear(color.G) + 0.0722 * linear(color.B)
end
function Theme.ink(background, preferred)
  local l = luminance(background)
  if preferred then
    local p = luminance(preferred)
    if (math.max(l, p) + 0.05) / (math.min(l, p) + 0.05) >= 4.5 then return preferred end
  end
  local blackRatio, whiteRatio = (l + 0.05) / 0.05, 1.05 / (l + 0.05)
  return blackRatio >= whiteRatio and rgb(0, 0, 0) or rgb(255, 255, 255)
end
function Theme.foreground(background, transparency, under)
  if transparency and under then background = Palettes.mix(background, under, transparency) end
  return Theme.ink(background, Theme.current.Contrast)
end

-- theme / create theme
function Theme.createTheme(name, tokens)
  if type(name) ~= "string" or name == "" then
    warn("[ExodusUi] CreateTheme precisa de um nome.")
    return nil
  end
  if type(tokens) ~= "table" then
    warn("[ExodusUi] CreateTheme('" .. name .. "') precisa de uma tabela de tokens.")
    return nil
  end
  tokens = table.clone(tokens)
  local contrast = typeof(tokens.Contrast) == "Color3" and tokens.Contrast or nil
  if typeof(tokens.Base) == "Color3" then
    local base = tokens.Base
    local variation = typeof(tokens.Variation) == "Color3" and tokens.Variation or Theme.ink(base)
    local generated = Palettes.generate(base, variation, Theme.ink(base, contrast))
    for key, value in pairs(generated) do
      if tokens[key] == nil then tokens[key] = value end
    end
  end
  local aliases = {
    Text = { "PageTitle", "TextMuted" },
    Background = { "Panel" },
    Surface = { "Element", "TitleBar", "DropdownHolder", "DropdownFrame", "DropdownOption" },
    Accent = { "HeaderButtonActive", "ToggleToggled", "SliderFill", "Scrollbar" },
  }
  for key, targets in pairs(aliases) do
    if tokens[key] ~= nil then
      for _, target in ipairs(targets) do
        if tokens[target] == nil then tokens[target] = tokens[key] end
      end
    end
  end
  if type(tokens.Radius) == "number" and not tokens.RadiusTable then
    tokens.RadiusTable = { Panel = tokens.Radius, Card = tokens.Radius, Control = tokens.Radius }
  end
  if type(tokens.Transparency) == "number" and not tokens.TransparencyTable then
    tokens.TransparencyTable = { Panel = math.clamp(tokens.Transparency, 0, 1) }
  end
  local resolved = resolve(Exodus, tokens)
  if not (type(tokens.RadiusTable) == "table" and type(tokens.RadiusTable.Panel) == "number") then
    resolved.RadiusTable.Panel = resolved.RadiusTable.TitleBar + Spec.TITLEBAR_INSET
  end
  resolved.Contrast = contrast
  resolved.Name = name
  Theme.themes[name] = resolved
  return resolved
end
Palettes.install(Theme.createTheme)
local aliases = { Dark = "Escuro", Light = "Claro", Ghost = "Exodus", ["Ghost Inc"] = "Exodus", Kwaii = "Kawaii" }
local accents = {}
function Theme.setAccent(color)
  if color ~= nil and typeof(color) ~= "Color3" then return nil end
  accents[Theme.currentName] = color
  return Theme.setTheme(Theme.current.Name)
end
function Theme.setTheme(name)
  if type(name) == "table" then
    if typeof(name.Base) ~= "Color3" then return nil end
    local key = name.Name or "Personalizado"
    if not Theme.createTheme(key, name) then return nil end
    accents[key] = nil
    name = key
  end
  local requested = name
  if not Theme.themes[name] then name = aliases[name] or name end
  local definition = Theme.themes[name]
  if not definition then
    warn("[ExodusUi] Tema desconhecido: '" .. tostring(name) .. "'.")
    return nil
  end
  local resolved = table.clone(definition)
  for key, value in pairs(definition) do
    if isPlainTable(value) then resolved[key] = table.clone(value) end
  end
  resolved.Name = (requested == "Light" or requested == "Dark") and requested or name
  resolved.Palette = name
  resolved.Style = Palettes.style(name)
  resolved.Contrast = definition.Contrast
  local accent = accents[name]
  if accent then Palettes.accent(resolved, accent) end
  resolved.AccentInk = Theme.ink(resolved.Accent, resolved.Contrast)
  resolved.Checkmark = Theme.ink(resolved.ToggleToggled, resolved.Contrast)
  resolved.ToggleThumb = Theme.ink(resolved.ToggleSlider, resolved.Contrast)
  resolved.Icon = Theme.ink(resolved.Surface, resolved.Contrast or resolved.Icon)
  resolved.AccentLight = Theme.ink(resolved.Surface, resolved.Contrast or resolved.AccentLight)
  resolved.NestedElement = Palettes.mix(resolved.Background, resolved.Element, 1 - resolved.TransparencyTable.Element)
  table.clear(Theme.current)
  for key, value in pairs(resolved) do
    Theme.current[key] = value
  end
  Theme.currentName = name
  return Theme.current
end
function Theme.getTheme() return Theme.current end

-- theme / list themes
function Theme.listThemes()
  local names = {}
  for name in pairs(Theme.themes) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

-- theme / border color
function Theme.borderColor(background)
  local light = luminance(background)
  local blend = math.clamp((light - 0.14) / 0.08, 0, 1)
  local target = 1 - blend * blend * (3 - 2 * blend)
  local amount = 0.30
  return Color3.new(
    background.R + (target - background.R) * amount,
    background.G + (target - background.G) * amount,
    background.B + (target - background.B) * amount
  )
end
local blurUnsupported = false

-- theme / blur
function Theme.blur(surface, lifetime)
  if not surface or not surface:IsA("GuiObject") then return nil end
  local settings = Theme.current.Blur
  local modifier = surface:FindFirstChild("ExodusBlur")
  if not settings.Enabled then
    if modifier then modifier:Destroy() end
    return nil
  end
  if blurUnsupported then return nil end
  if not modifier then
    local ok, result = pcall(Instance.new, "UIBlur")
    if not ok or not result then
      blurUnsupported = true
      return nil
    end
    modifier = result
  end
  local ok = pcall(function()
    local strength = tonumber(settings.Strength) or 0.5
    local levels = Enum.UIBlurStrength
    modifier.Name = "ExodusBlur"
    modifier.Strength = strength < 0.34 and levels.Light or (strength > 0.66 and levels.Heavy or levels.Medium)
    modifier.Transparency = math.clamp(tonumber(settings.Transparency) or 0, 0, 1)
    modifier.Enabled = true
    modifier.Parent = surface
  end)
  if not ok then
    modifier:Destroy()
    return nil
  end
  return modifier
end
Theme.setTheme("Exodus")

return Theme
