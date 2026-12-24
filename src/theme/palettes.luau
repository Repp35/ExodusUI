--!strict
--!optimize 2
-- [[ palettes ]]

local Palettes = {}
local rgb = Color3.fromRGB
local function gray(v) return rgb(v, v, v) end

-- palette
local function palette(base, header, card, field, raised, text, muted, accent, active, tint, edge)
  local tokens = {
    Background = base,
    Surface = card,
    TitleBar = header,
    Text = text,
    TextMuted = muted,
    Accent = accent,
    AccentLight = tint,
    Icon = tint,
    HeaderButtonActive = active,
    DropdownSelected = raised,
    Checkmark = gray(255),
    InputPlaceholder = muted,
    ToggleThumb = gray(255),
    SliderThumb = gray(255),
    DialogButtonPrimary = active,
    TransparencyTable = { SecondaryText = 0.12, BodyText = 0.08, PageDescription = 0.18 },
  }
  local function assign(color, keys)
    for _, key in ipairs(keys) do
      tokens[key] = color
    end
  end
  assign(edge, { "Outline", "Divider", "TitleBarLine" })
  assign(text, { "InputText", "NotificationText", "NotificationTitle", "DropdownOptionText", "MiniText" })
  assign(card, { "MiniPanel", "Dialog", "Notification", "DropdownFrame", "DropdownOption", "FloatingButton" })
  assign(header, { "MiniHeader", "HeaderButton", "PageButton" })
  assign(raised, { "Hover", "ElementHover", "Pressed", "CheckboxOff", "SliderRail", "ToggleSlider", "DialogButton", "SelectionTrack" })
  assign(field, { "Input", "InputFocused", "DropdownSearch", "Readout", "Keybind" })
  assign(accent, {
    "FocusRing",
    "SectionAccent",
    "SelectionThumb",
    "ActiveIndicator",
    "ProgressFill",
    "InputIndicator",
    "CheckboxOn",
    "MiniAccentLine",
    "DialogScrollbar",
    "ReloadButton",
    "AccentPink",
  })
  if text.R > 0.8 and accent.R > 0.75 then
    tokens.ToggleThumb = field
    tokens.SliderThumb = field
    tokens.Checkmark = field
  end
  return tokens
end
local function neutral(tokens, selected, danger)
  tokens.CloseButton = danger
  tokens.ReloadButton = tokens.HeaderButtonActive
  tokens.ToastInfo = tokens.HeaderButtonActive
  tokens.SelectionTrack = tokens.Input
  tokens.SelectionThumb = selected
  tokens.DropdownSelected = selected
  tokens.SelectorColors = { CPS = selected, CPF = selected, MS = selected, Auto = selected, Toggle = selected, Hold = selected }
  local opacity = tokens.TransparencyTable
  opacity.Panel = 0.035
  opacity.Element = 0.12
  opacity.TitleBar = 0.08
  opacity.Navigation = 0.14
  opacity.SecondaryText = 0.04
  opacity.PageDescription = 0.06
  return tokens
end

-- palettes / install
function Palettes.install(register)
  local dark = palette(
    rgb(16, 19, 26),
    rgb(27, 32, 43),
    rgb(34, 40, 53),
    rgb(17, 22, 32),
    rgb(66, 76, 95),
    rgb(244, 247, 252),
    rgb(187, 199, 218),
    rgb(104, 158, 255),
    rgb(36, 81, 170),
    rgb(207, 222, 248),
    rgb(86, 101, 126)
  )
  dark.Checkmark = gray(255)
  dark.ToggleToggled = rgb(45, 104, 214)
  register("Escuro", neutral(dark, rgb(41, 71, 117), rgb(161, 46, 66)))
  local light = palette(
    gray(240),
    gray(252),
    gray(255),
    gray(230),
    gray(193),
    gray(20),
    gray(70),
    gray(0),
    gray(0),
    gray(26),
    gray(168)
  )
  light.SliderThumb = light.Accent
  light.Success = rgb(15, 112, 78)
  light.Warning = rgb(146, 83, 8)
  light.Error = rgb(173, 37, 59)
  register("Claro", neutral(light, gray(213), light.Error))
  register(
    "Kawaii",
    palette(
      rgb(35, 24, 38),
      rgb(73, 51, 68),
      rgb(74, 53, 70),
      rgb(48, 35, 51),
      rgb(99, 77, 96),
      rgb(250, 237, 244),
      rgb(240, 216, 230),
      rgb(188, 126, 161),
      rgb(151, 102, 128),
      rgb(243, 201, 222),
      rgb(132, 102, 124)
    )
  )
end

return Palettes
