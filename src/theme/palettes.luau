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

-- palettes / install
function Palettes.install(register)
  register("Escuro", palette(gray(0), gray(16), gray(23), gray(7), gray(56), gray(245), gray(211), gray(208), gray(51), gray(255), gray(86)))
  register("Claro", palette(gray(246), gray(255), gray(255), gray(226), gray(205), gray(24), gray(51), gray(75), gray(69), gray(32), gray(165)))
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
