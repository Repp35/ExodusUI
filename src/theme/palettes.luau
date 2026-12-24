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

-- Derive surfaces from a single base, keeping the accent independent.
function Palettes.mix(a, b, amount)
  return Color3.new(a.R + (b.R - a.R) * amount, a.G + (b.G - a.G) * amount, a.B + (b.B - a.B) * amount)
end

function Palettes.generate(base, variation, contrast)
  local function shade(amount) return Palettes.mix(base, contrast, amount) end
  local tokens = palette(base, shade(0.06), shade(0.10), shade(0.04), shade(0.18), contrast, shade(0.78), variation, variation, contrast, shade(0.28))
  tokens.SliderThumb = variation
  tokens.DropdownSelected = variation
  tokens.SelectionTrack = tokens.Input
  tokens.SelectorColors = {}
  for _, key in ipairs({ "CPS", "CPF", "MS", "Auto", "Toggle", "Hold" }) do
    tokens.SelectorColors[key] = variation
  end
  return tokens
end

-- palettes / install
function Palettes.install(register)
  local dark = palette(gray(15), gray(25), gray(33), gray(19), gray(71), gray(248), gray(193), gray(255), gray(255), gray(226), gray(96))
  dark.SliderThumb = dark.Accent
  dark.ToggleThumb = gray(244)
  register("Escuro", neutral(dark, gray(222), rgb(161, 46, 66)))
  local light = palette(gray(240), gray(252), gray(255), gray(230), gray(193), gray(20), gray(70), gray(0), gray(0), gray(26), gray(168))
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
