--!strict
--!optimize 2
-- [[ theme ]]

local Spec = require(script.Parent.Parent.foundation.spec)
local Palettes = require(script.Parent.palettes)
local Theme = {}
local function rgb(r, g, b) return Color3.fromRGB(r, g, b) end
local ACCENT_LIGHT = Color3.fromRGB(214, 228, 255)

-- default theme
local Exodus = {
  Name = "Exodus",
  Background = rgb(17, 12, 30),
  Surface = rgb(42, 33, 61),
  Accent = rgb(143, 113, 247),
  AccentLight = ACCENT_LIGHT,
  Text = rgb(233, 240, 255),
  TextMuted = rgb(226, 217, 245),
  Outline = rgb(63, 57, 96),
  Success = rgb(52, 203, 108),
  Warning = rgb(240, 190, 31),
  Error = rgb(245, 87, 87),
  Radius = 10,
  Transparency = 0.10,
  AccentPink = rgb(242, 91, 166),
  Icon = rgb(224, 232, 255),
  Panel = rgb(17, 12, 30),
  TitleBar = rgb(48, 38, 68),
  TitleBarLine = rgb(63, 57, 96),
  HeaderButton = rgb(43, 32, 63),
  HeaderButtonActive = rgb(143, 113, 247),
  PageButton = rgb(43, 32, 63),
  CloseButton = rgb(138, 38, 55),
  CloseButtonText = rgb(233, 240, 255),
  ReloadButton = rgb(76, 58, 138),
  FloatingButton = rgb(22, 17, 36),
  Readout = rgb(22, 17, 36),
  Scrollbar = rgb(143, 113, 247),
  Element = rgb(54, 43, 74),
  ElementHover = rgb(29, 22, 44),
  Hover = rgb(29, 22, 44),
  HoverChange = 0.05,
  PressChange = 0.09,
  FocusRing = rgb(182, 154, 247),
  ActiveIndicator = rgb(242, 135, 191),
  Pressed = rgb(29, 22, 44),
  InputFocused = rgb(27, 20, 42),
  PageTitle = rgb(233, 240, 255),
  SectionAccent = rgb(188, 104, 206),
  Shadow = Color3.new(0, 0, 0),
  ToggleSlider = rgb(58, 46, 77),
  ToggleToggled = rgb(157, 130, 236),
  ToggleThumb = rgb(244, 239, 255),
  CheckboxOff = rgb(58, 46, 77),
  CheckboxOn = rgb(208, 108, 226),
  Checkmark = rgb(224, 232, 255),
  SliderRail = rgb(39, 31, 58),
  SliderFill = rgb(173, 110, 252),
  SliderThumb = rgb(233, 240, 255),
  SelectionTrack = rgb(22, 17, 36),
  SelectionThumb = rgb(143, 113, 247),
  DropdownFrame = rgb(29, 22, 44),
  DropdownHolder = rgb(29, 22, 44),
  DropdownOption = rgb(29, 22, 44),
  DropdownOptionText = rgb(233, 240, 255),
  DropdownSelected = rgb(61, 52, 114),
  DropdownSearch = rgb(27, 20, 42),
  Input = rgb(27, 20, 42),
  InputText = rgb(233, 240, 255),
  InputPlaceholder = rgb(233, 240, 255),
  InputIndicator = rgb(242, 135, 191),
  Keybind = rgb(27, 20, 42),
  Dialog = rgb(29, 22, 44),
  DialogHolder = Color3.new(0, 0, 0),
  DialogButton = rgb(43, 32, 63),
  DialogButtonPrimary = rgb(143, 113, 247),
  DialogScrollbar = rgb(143, 113, 247),
  Notification = rgb(17, 12, 30),
  NotificationTitle = rgb(233, 240, 255),
  NotificationText = rgb(233, 240, 255),
  ToastInfo = rgb(70, 59, 136),
  ToastSuccess = rgb(29, 98, 66),
  ToastWarning = rgb(106, 75, 28),
  ToastError = rgb(159, 41, 61),
  ToastText = rgb(233, 240, 255),
  MiniPanel = rgb(22, 17, 36),
  MiniHeader = rgb(29, 22, 44),
  MiniAccentLine = rgb(250, 130, 193),
  MiniButtonOn = rgb(52, 203, 108),
  MiniButtonOff = rgb(245, 87, 87),
  MiniText = rgb(233, 240, 255),
  ProgressFill = rgb(242, 135, 191),
  Divider = rgb(63, 57, 96),
  ColorCursor = rgb(233, 240, 255),
  SelectorColors = {
    CPS = rgb(143, 113, 247),
    CPF = rgb(242, 91, 166),
    MS = rgb(240, 190, 31),
    Auto = rgb(36, 164, 207),
    Toggle = rgb(188, 104, 206),
    Hold = rgb(242, 91, 166),
  },
  TransparencyTable = {
    Panel = 0.10,
    Input = 0.26,
    Element = 0.44,
    TitleBar = 0.34,
    Navigation = 0.50,
    FloatingButton = 0.1,
    HeaderButton = 0.42,
    CloseButton = 0.12,
    ReloadButton = 0.12,
    Readout = 0.2,
    Dialog = 0.16,
    DialogHolder = 0.35,
    Toast = 0.2,
    Notification = 0.2,
    Disabled = 0.45,
    Divider = 0.35,
    SecondaryText = 0.28,
    PageDescription = 0.28,
    BodyText = 0.43,
    SectionText = 0.17,
  },
  Blur = { Enabled = true, Strength = 0.8, Transparency = 0 },
  OutlineTable = {
    Thickness = 1,
    DarkFactor = 0.5,
    LightFactor = 2,
    MinDifference = 0.16,
    OuterLightFactor = 1.8,
    OuterMinDifference = 0.13,
    HoverFactor = 2.3,
    HoverMinDifference = 0.2,
    PressFactor = 2.6,
    PressMinDifference = 0.24,
    MaxBrightness = 0.85,
    GradientRotation = 20,
    HueFallback = 0.69,
    SaturationFallback = 0.32,
    SaturationScale = 0.75,
    SaturationMin = 0.18,
    SaturationMax = 0.45,
    GradientHueShift = 0.025,
  },
  RadiusTable = {
    Panel = Spec.RADIUS.titleBar + Spec.TITLEBAR_INSET,
    Card = 10,
    Control = 8,
    Pill = 999,
    Checkbox = 8,
    TitleBar = Spec.RADIUS.titleBar,
    HeaderButton = 9,
    CloseButton = 8,
    MiniPanel = 14,
    Toast = 8,
    Notification = 14,
  },
}
Exodus.Panel = Exodus.Background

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
  local requested = name
  if not Theme.themes[name] then name = aliases[name] or name end
  local definition = Theme.themes[name]
  if not definition then
    warn("[ExodusUi] Tema desconhecido: '" .. tostring(name) .. "'.")
    return nil
  end
  local resolved = resolve(Exodus, definition)
  resolved.Name = (requested == "Light" or requested == "Dark") and requested or name
  resolved.Palette = name
  resolved.Contrast = definition.Contrast
  local accent = accents[name]
  if accent then
    for _, key in ipairs({
      "Accent",
      "HeaderButtonActive",
      "ToggleToggled",
      "SliderFill",
      "SliderThumb",
      "Scrollbar",
      "FocusRing",
      "SectionAccent",
      "ActiveIndicator",
      "ProgressFill",
      "InputIndicator",
      "CheckboxOn",
      "MiniAccentLine",
      "DialogScrollbar",
      "ReloadButton",
      "DialogButtonPrimary",
      "DropdownSelected",
      "SelectionThumb",
    }) do
      resolved[key] = accent
    end
    for key in pairs(resolved.SelectorColors) do
      resolved.SelectorColors[key] = accent
    end
  end
  resolved.AccentInk = Theme.ink(resolved.Accent, resolved.Contrast)
  resolved.Checkmark = Theme.ink(resolved.ToggleToggled, resolved.Contrast)
  resolved.ToggleThumb = Theme.ink(resolved.ToggleSlider, resolved.Contrast)
  resolved.Icon = Theme.ink(resolved.Surface, resolved.Contrast or resolved.Icon)
  resolved.AccentLight = Theme.ink(resolved.Surface, resolved.Contrast or resolved.AccentLight)
  local base, ink, opacity = resolved.Background, resolved.Element, 1 - resolved.TransparencyTable.Element
  resolved.NestedElement = Color3.new(base.R + (ink.R - base.R) * opacity, base.G + (ink.G - base.G) * opacity, base.B + (ink.B - base.B) * opacity)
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
  local function linear(channel) return channel <= 0.04045 and channel / 12.92 or ((channel + 0.055) / 1.055) ^ 2.4 end
  local light = 0.2126 * linear(background.R) + 0.7152 * linear(background.G) + 0.0722 * linear(background.B)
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
