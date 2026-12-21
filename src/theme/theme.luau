--!optimize 2
-- Tema da ExodusUi (B9). V1 envia so o tema Exodus.
-- Tokens semanticos (secao 2 da spec): Background, Surface, Accent,
-- AccentLight, Text, TextMuted, Outline, Success, Warning, Error,
-- Radius, Transparency. Os demais campos sao a paleta completa da base,
-- para manter o visual de hoje. Tema muda so o visual; estrutura,
-- tamanho, fonte e logica nao mudam com o tema.

local Theme = {}

local function rgb(r, g, b)
  return Color3.fromRGB(r, g, b)
end

-- Azul-claro quase branco: so tinge asset branco com Recolorable = true.
local ACCENT_LIGHT = Color3.fromRGB(214, 228, 255)

local Exodus = {
  Name = "Exodus",
  -- tokens semanticos
  Background = rgb(17, 12, 28),
  Surface = rgb(29, 22, 44),
  Accent = rgb(143, 113, 247),
  AccentLight = ACCENT_LIGHT,
  Text = rgb(233, 240, 255),
  TextMuted = rgb(220, 233, 255),
  Outline = rgb(63, 57, 96),
  Success = rgb(52, 203, 108),
  Warning = rgb(240, 190, 31),
  Error = rgb(245, 87, 87),
  Radius = 10,
  Transparency = 0.03,
  -- paleta completa da base (visual de hoje)
  AccentPink = rgb(242, 91, 166),
  Icon = rgb(224, 232, 255),
  Panel = rgb(17, 12, 28),
  TitleBar = rgb(29, 22, 44),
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
  Element = rgb(29, 22, 44),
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
  ToggleToggled = rgb(154, 110, 252),
  ToggleThumb = rgb(233, 240, 255),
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
  Notification = rgb(17, 12, 28),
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
    Panel = 0.03,
    Element = 0.1,
    FloatingButton = 0.1,
    HeaderButton = 0.3,
    CloseButton = 0.12,
    ReloadButton = 0.12,
    Readout = 0.2,
    Dialog = 0.02,
    DialogHolder = 0.35,
    Toast = 0.2,
    Notification = 0.2,
    Disabled = 0.45,
    Divider = 0.35,
    SecondaryText = 0.43,
    PageDescription = 0.43,
    BodyText = 0.43,
    SectionText = 0.17,
  },
  Blur = { Enabled = true, Strength = 0.5 },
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
    Panel = 14,
    Card = 10,
    Control = 8,
    Pill = 999,
    Checkbox = 8,
    TitleBar = 14,
    HeaderButton = 9,
    CloseButton = 8,
    MiniPanel = 14,
    Toast = 8,
    Notification = 14,
  },
}

Theme.themes = { Exodus = Exodus }
Theme.defaultName = "Exodus"
Theme.current = {}
Theme.currentName = nil

local function isPlainTable(value)
  return typeof(value) == "table" and getmetatable(value) == nil
end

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
  -- Chave desconhecida e ignorada (spec, secao 2).
  -- Uma so cor de superficie: nav, header e cards usam o mesmo token.
  if out.Surface then
    out.TitleBar = out.Surface
    out.Element = out.Surface
    out.DropdownFrame = out.Surface
    out.DropdownHolder = out.Surface
    out.DropdownOption = out.Surface
  end
  if out.Background then out.Panel = out.Background end
  return out
end

-- Registra um tema (nao aplica). Tokens desconhecidos sao ignorados.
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
  local aliases = {
    Text = { "PageTitle", "TextMuted" }, Background = { "Panel" }, Surface = { "Element", "TitleBar", "DropdownHolder" },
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
  resolved.Name = name
  Theme.themes[name] = resolved
  return resolved
end

local function neutral(name, light)
  local bg = light and rgb(237,240,246) or rgb(16,18,23)
  local surface = light and rgb(255,255,255) or rgb(29,32,40)
  local raised = light and rgb(225,230,240) or rgb(44,48,60)
  local text = light and rgb(28,33,46) or rgb(239,242,250)
  local muted = light and rgb(57,66,88) or rgb(194,202,221)
  local edge = light and rgb(137,149,171) or rgb(91,100,123)
  local accent = light and rgb(99,75,207) or rgb(151,133,251)
  local tokens = { Background = bg, Surface = surface, Text = text, TextMuted = muted,
    Outline = edge, Divider = edge, TitleBarLine = edge, Accent = accent, Icon = text,
    AccentLight = light and accent or text, Checkmark = rgb(255,255,255),
    DropdownSelected = light and rgb(213,206,255) or rgb(70,57,127),
    InputPlaceholder = muted, SectionAccent = accent, SelectionThumb = accent,
    ActiveIndicator = accent, ProgressFill = accent, MiniText = text,
    TransparencyTable = { SecondaryText = 0.12, BodyText = 0.08, Panel = 0.02 } }
  for _, key in ipairs({"InputText","NotificationText","NotificationTitle","DropdownOptionText"}) do tokens[key] = text end
  for _, key in ipairs({"MiniPanel","MiniHeader","Dialog","Notification","FloatingButton","Readout","Hover","ElementHover","Pressed"}) do tokens[key] = surface end
  for _, key in ipairs({"Input","InputFocused","DropdownSearch","Keybind","SelectionTrack","SliderRail","ToggleSlider","CheckboxOff","DialogButton","HeaderButton","PageButton"}) do tokens[key] = raised end
  Theme.createTheme(name, tokens)
end
neutral("Dark", false)
neutral("Light", true)

-- Aplica o tema a todas as janelas abertas (via Library) e devolve o tema.
function Theme.setTheme(name)
  local definition = Theme.themes[name]
  if not definition then
    warn("[ExodusUi] Tema desconhecido: '" .. tostring(name) .. "'.")
    return nil
  end
  local resolved = resolve(Exodus, definition)
  resolved.Name = name
  table.clear(Theme.current)
  for key, value in pairs(resolved) do
    Theme.current[key] = value
  end
  Theme.currentName = name
  return Theme.current
end

function Theme.getTheme()
  return Theme.current
end

-- Nomes dos temas registrados, em ordem alfabética ("Exodus" + os
-- criados com CreateTheme). Só nomes: o tema em si vem de GetTheme().
function Theme.listThemes()
  local names = {}
  for name in pairs(Theme.themes) do
    names[#names + 1] = name
  end
  table.sort(names)
  return names
end

function Theme.borderColor(background, outer, strength)
  local outline = Theme.current.OutlineTable or Exodus.OutlineTable
  local hue, saturation, value = background:ToHSV()
  if saturation < 0.1 then
    hue, saturation = outline.HueFallback, outline.SaturationFallback
  end
  saturation = math.clamp(saturation * outline.SaturationScale, outline.SaturationMin, outline.SaturationMax)
  local factor, minDifference = outline.LightFactor, outline.MinDifference
  if outer then
    factor, minDifference = outline.OuterLightFactor, outline.OuterMinDifference
  end
  if strength == 1 then
    factor, minDifference = outline.HoverFactor, outline.HoverMinDifference
  elseif strength and strength > 1 then
    factor, minDifference = outline.PressFactor, outline.PressMinDifference
  end
  local dark = value / factor
  local brightness
  if value - dark >= minDifference then
    brightness = dark
  else
    brightness = math.min(outline.MaxBrightness, math.max(value * factor, value + minDifference))
  end
  return Color3.fromHSV(hue, saturation, brightness)
end

local blurUnsupported = false

-- Blur (acrylic) num GuiObject. Sem suporte, nao faz nada.
function Theme.blur(surface, lifetime)
  if not surface or not surface:IsA("GuiObject") then
    return nil
  end
  local current = Theme.current
  if current.Blur and current.Blur.Enabled == false then
    return nil
  end
  if blurUnsupported then return nil end
  local existing = surface:FindFirstChild("ExodusBlur")
  if existing then
    return existing
  end
  local ok, modifier = pcall(Instance.new, "UIBlur")
  if not ok or not modifier then
    blurUnsupported = true
    return nil
  end
  local applied = pcall(function()
    modifier.Name = "ExodusBlur"
    modifier.Parent = surface
  end)
  if not applied then
    pcall(function()
      modifier:Destroy()
    end)
    return nil
  end
  return modifier
end

Theme.setTheme("Exodus")

return Theme
