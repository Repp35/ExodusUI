--!strict
--!optimize 2
-- [[ spec ]]

local Spec = {}

-- panel dimensions
Spec.PANEL_W = 580
Spec.PANEL_H = 460
Spec.TAB_WIDTH = 160
Spec.TITLE_H = 50
Spec.FOOTER_H = 44
Spec.PAD = 14
Spec.CARD_GAP = 6
Spec.GAP = Spec.CARD_GAP * 2
Spec.BLOCK_GAP = Spec.GAP
Spec.SLIDER_H = 60
Spec.NAV_BUTTON_H = 36
Spec.SECTION_TEXT_SIZE = 11
Spec.TITLE_TEXT_SIZE = 16

-- typography and spacing
Spec.TEXT = { body = 12, caption = 10, control = 13, title = 16, small = 11, button = 14, large = 15, glyph = 20, mark = 16, pageTitle = 17 }
Spec.SCROLLBAR = 3
Spec.INSET = Spec.GAP
Spec.CARD_TITLE_H = 18
Spec.CARD_DESC_H = 14
Spec.CARD_H = Spec.CARD_TITLE_H + Spec.CARD_DESC_H + 2 * Spec.CARD_GAP
Spec.CONTROL_H = 28
Spec.LINE_H = 1
Spec.ICON = 18
Spec.ICON_SM = 16
Spec.ICON_LG = 24
Spec.CHEVRON_GAP = 4
Spec.EXPAND_GAP = 2

-- motion and appearance
Spec.PRESS_SCALE = 0.96
Spec.FEEDBACK_PRESS_SCALE = 0.97
Spec.ENTER_SCALE = 0.96
Spec.ENTER_DELAY = 0.05
Spec.RADIUS = { panel = 14, card = 10, control = 8, pill = 999, square = 5, miniSquare = 12, headerButton = 9, titleBar = 8 }
Spec.CHILD_OUTLINE = true
Spec.LOCKED_TITLE_TRANSPARENCY = 0.2
Spec.LOCKED_BADGE_TRANSPARENCY = 0.5
Spec.OUTLINE_THICKNESS = 1
Spec.OUTER_OUTLINE_THICKNESS = 1.4
Spec.OUTLINE_TRANSPARENCY = 0.46
Spec.OUTLINE_HOVER_TRANSPARENCY = 0.34
Spec.OUTLINE_PRESS_TRANSPARENCY = 0.24
Spec.OUTLINE_TRANSPARENCY_LOCKED = 0.75
Spec.REVEAL_SCALE = 0.92
Spec.CHEVRON_SIZE = 16
Spec.CHEVRON_ROTATION_OPEN = 180
Spec.EXPAND_HITBOX = 40
Spec.CHILD_INDENT = Spec.INSET + Spec.CARD_GAP

-- layer order
Spec.LAYER = {
  EdgeMove = 0,
  Rail = 1,
  Nav = 2,
  OverflowMenu = 8,
  Dropdown = 10,
  Mini = 12,
  Panel = 20,
  Launcher = 14,
  ResizeGrip = 30,
  DialogHolder = 20,
}

-- window resizing
Spec.WINDOW_MIN_W = 320
Spec.WINDOW_MIN_H = 280
Spec.RESIZE_GRIP = 16
Spec.EDGE_RESIZE = 8
Spec.EDGE_MOVE = 12
Spec.EDGE_CORNER = 12
Spec.RESIZE_GRIP_OFFSET = 2
Spec.DRAG_MIN_VISIBLE_X = 120
Spec.DRAG_MIN_VISIBLE_Y = 60
Spec.LAYER.ClickSurface = 1
Spec.LAYER.ClickArea = 2
Spec.LAYER.HitArea = 3
Spec.LAYER.LockBadge = 4
Spec.LAYER.ExpandArrow = 5
Spec.DRAG_START_SQ = 36
Spec.WINDOW_EDGE_MARGIN = 24

-- mobile layout
Spec.MOBILE_CONTENT_SCALE = 1.2
Spec.MOBILE_EDGE_RESIZE = 12
Spec.MOBILE_EDGE_CORNER = 20
Spec.MOBILE_RESIZE_GRIP = 24
Spec.PAGE_SLIDE = 3

-- page and title bar
Spec.PAGE_HEADING_PAD = 4
Spec.PAGE_HEADING_GAP = 2
Spec.TITLEBAR_INSET = 6
Spec.TITLEBAR_CONTENT_GAP = 4
Spec.LOGO_SIZE = 36
Spec.TITLEBAR_TITLE_GAP = 8
Spec.TITLEBAR_TITLE_Y = 15
Spec.TITLEBAR_TITLE_Y_SUB = 8
Spec.TITLEBAR_TITLE_H = 14
Spec.TITLEBAR_SUB_H = 16
Spec.TITLEBAR_TITLE_RIGHT = 176
Spec.RAIL_INSET = 5

-- launcher
Spec.LAUNCHER_MARGIN = 16
Spec.LAUNCHER_SIZE = 48
Spec.LAUNCHER_PILL_W = 72
Spec.LAUNCHER_INSET = 1
Spec.LAUNCHER_LOGO = 34
Spec.LAUNCHER_OPEN_SCALE = 0.9
Spec.LAUNCHER_PRESS_SCALE = 0.9
Spec.TAB_WIDTH_MIN = 80
Spec.TAB_WIDTH_MAX = 320

-- header and footer actions
Spec.HEADER_ACTIONS_MAX = 5
Spec.HEADER_ACTION = 30
Spec.HEADER_ACTIONS_GAP = 7
Spec.HEADER_ACTIONS_PAD = 2
Spec.HEADER_ACTIONS_RIGHT = 10
Spec.HEADER_ACTIONS_TOP = 8
Spec.FOOTER_BUTTON_W = 120
Spec.FOOTER_BUTTON_H = 30
Spec.FOOTER_BUTTON_ICON_PAD = 22
Spec.FOOTER_BUTTON_ICON_X = 8
Spec.OVERFLOW_BUTTON_W = 40
Spec.OVERFLOW_MENU_W = 180
Spec.OVERFLOW_MENU_GAP = 4
Spec.OVERFLOW_ITEM_PAD = 10
Spec.OVERFLOW_MENU_PAD = 6

-- navigation and sections
Spec.NAV_ICON_X = 10
Spec.NAV_LABEL_RIGHT = 8
Spec.SECTION_HEADING_H = 16
Spec.ROW_CARD_INSET = Spec.CARD_GAP / 2

-- control dimensions
Spec.TOGGLE_TRACK_W = 44
Spec.TOGGLE_TRACK_H = 22
Spec.TOGGLE_THUMB = 16
Spec.TOGGLE_THUMB_INSET = 3
Spec.TOGGLE_CLICK_W = 54
Spec.TOGGLE_CLICK_H = 42
Spec.TOGGLE_CLICK_OVERHANG = 6
Spec.CHECKBOX_TRACK = 22
Spec.CHECKBOX_MARK_SCALE_OFF = 0.75
Spec.SLIDER_RAIL_H = 9
Spec.SLIDER_VALUE_W = 80
Spec.SLIDER_THUMB = 14
Spec.SLIDER_HIT_H = 20
Spec.NUMBER_BOX_W = 90
Spec.DROPDOWN_PAD = 10
Spec.DROPDOWN_SURFACE_INSET = 7
Spec.DROPDOWN_LIST_INSET = 1
Spec.DROPDOWN_LIST_PAD = 8
Spec.DROPDOWN_MAX_H = 180
Spec.DROPDOWN_CHEVRON_RIGHT = 8
Spec.SEGMENTED_PAD = 2
Spec.RATESELECTOR_BOX_W = 65
Spec.RATE_STAR = 28
Spec.RATE_STAR_GAP = 4
Spec.MEASURE_FALLBACK_W = 400
Spec.COLOR_SWATCH_W = 44
Spec.COLOR_SWATCH_H = 24
Spec.KEYBIND_BUTTON_W = 110
Spec.READOUT_VALUE_MAX_W = 200
Spec.PROGRESS_BAR_H = 8
Spec.CARD_BODY_H = 30
Spec.DISPLAY_ICON_Y = 8
Spec.IMAGE_DEFAULT_SIZE = 120
Spec.SPACER_MAX_H = 400
Spec.STEPPER_GAP = 8
Spec.STEPPER_BOX_W = 54

-- mini dimensions
Spec.MINI_MIN = 28
Spec.MINI_MAX = 256
Spec.MINI_SIZE = 48
Spec.MINI_MAX_W = 512
Spec.MINI_MAX_H = 384
Spec.MINI_PANEL_W_FACTOR = 3.5
Spec.MINI_PANEL_H_FACTOR = 2
Spec.MINI_PILL_W_FACTOR = 3
Spec.MINI_DEFAULT_X = 16
Spec.MINI_DEFAULT_Y = 98
Spec.MINI_HEADER_H = 0.28
Spec.MINI_BUTTON_SIDE_PAD = 6
Spec.MINI_BUTTON_TOP_PAD = 4
Spec.MINI_BUTTON_BOTTOM_PAD = 10
Spec.MINI_TEXT_MAX_PANEL = 28
Spec.MINI_TEXT_MAX = 15
Spec.MINI_TEXT_MIN = 9
Spec.MINI_EDGE_MARGIN = 16
Spec.MINI_DRAG_VISIBLE = 16
Spec.MINI_CORNER_MAX = 48

-- notifications
Spec.NOTIFY_MARGIN = 16
Spec.NOTIFY_W = 320
Spec.NOTIFY_GAP = 8
Spec.NOTIFY_CARD_H = 64
Spec.NOTIFY_TITLE_Y = 8
Spec.NOTIFY_CONTENT_Y = 28
Spec.NOTIFY_CONTENT_H = 28
Spec.NOTIFY_TITLE_RIGHT = 38
Spec.NOTIFY_DISMISS_X = 32
Spec.NOTIFY_DISMISS_Y = 3
Spec.NOTIFY_LINE_BOTTOM = 5
Spec.NOTIFY_LINE_H = 2

-- dialogs
Spec.DIALOG_MIN_W = 280
Spec.DIALOG_MAX_W = 800
Spec.DIALOG_DEFAULT_W = 360
Spec.DIALOG_MIN_H = 160
Spec.DIALOG_MAX_H = 800
Spec.DIALOG_BUILD_H = 400
Spec.DIALOG_DEFAULT_H = 180
Spec.DIALOG_PAD = 16
Spec.DIALOG_TITLE_Y = 12
Spec.DIALOG_TITLE_H = 22
Spec.DIALOG_CONTENT_Y = 42
Spec.DIALOG_CONTENT_H = 80
Spec.DIALOG_BODY_BOTTOM = 94
Spec.DIALOG_BODY_PAD_L = 4
Spec.DIALOG_BODY_PAD_R = 8
Spec.DIALOG_BODY_PAD_T = 2
Spec.DIALOG_BODY_PAD_B = 4
Spec.DIALOG_CONTENT_LINE_H = 16
Spec.DIALOG_ACTIONS_H = 38
Spec.DIALOG_ACTIONS_BOTTOM = 12
Spec.DIALOG_ACTIONS_GAP = 8
Spec.DIALOG_ACTIONS_EDGE = 4
Spec.DIALOG_BUTTON_ICON_W = 36
Spec.DIALOG_BUTTON_W = 110
Spec.DIALOG_BUTTON_H = 32
Spec.DIALOG_BUTTON_ICON_X = 10
Spec.DIALOG_FIT_MARGIN = 20

-- color picker
Spec.PICKER_PAD = 18
Spec.PICKER_SV_Y = 46
Spec.PICKER_SV_SIZE = 160
Spec.PICKER_GAP = 16
Spec.PICKER_PREVIEW_H = 72
Spec.PICKER_SIDE_W = 148
Spec.PICKER_HEX_H = 36
Spec.PICKER_CAPTION_H = 17
Spec.PICKER_HUE_CAPTION_Y = 218
Spec.PICKER_HUE_Y = 243
Spec.PICKER_OPACITY_Y = 269
Spec.PICKER_ALPHA_Y = 294
Spec.PICKER_SLIDER_W = 324
Spec.PICKER_DIALOG_H = 372
Spec.PICKER_CURSOR = 10

-- native controls
Spec.NATIVE_BUTTON_H = 32
Spec.NATIVE_STATE_X = 10
Spec.NATIVE_STATE_W = 40
Spec.NATIVE_STATE_H = 20

-- font face family
local function fontFaceFamily(family)
  local ok, faces = pcall(
    function()
      return {
        body = Font.new(family, Enum.FontWeight.Regular),
        medium = Font.new(family, Enum.FontWeight.Medium),
        label = Font.new(family, Enum.FontWeight.SemiBold),
        strong = Font.new(family, Enum.FontWeight.Bold),
        black = Font.new(family, Enum.FontWeight.Heavy),
      }
    end
  )
  if ok and faces then return faces end
  return nil
end
local FontFamilies
local okLabel, semibold = pcall(function() return Font.new(Font.fromEnum(Enum.Font.Gotham).Family, Enum.FontWeight.SemiBold) end)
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
  Montserrat = function() return fontFaceFamily("rbxasset://fonts/families/Montserrat.json") or FontFamilies.Gotham() end,
  SourceSans = function() return fontFaceFamily("rbxasset://fonts/families/SourceSansPro.json") or FontFamilies.Gotham() end,
  BuilderSans = function() return fontFaceFamily("rbxasset://fonts/families/BuilderSans.json") or FontFamilies.Gotham() end,
}
Spec.fontFaceFamily = function(family) return fontFaceFamily(family) or FontFamilies.Gotham() end
local resolvedFamilies = {}

-- spec / resolve font
function Spec.resolveFont(font)
  if type(font) == "table" and font.body and font.label then return font end
  if font == nil or font == Enum.Font.Gotham then return FontFamilies.Gotham() end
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
  pcall(function() fontType = typeof(font) end)
  if fontType == "EnumItem" or (type(font) == "table" and font.Name ~= nil and font.EnumType ~= nil) then
    return { body = font, medium = font, label = font, strong = font, black = font }
  end
  if fontType == "Font" or fontType == "FontFace" then return { body = font, medium = font, label = font, strong = font, black = font } end
  return FontFamilies.Gotham()
end

-- spec / apply font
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
  if not ok then pcall(function() object.Font = Enum.Font.Gotham end) end
end

-- spec / apply text role
function Spec.applyTextRole(object, font)
  if not (object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox")) then return end
  local role = object:GetAttribute("ExodusFontRole")
  if not role then
    role = object.Font == Enum.Font.GothamBold and "strong" or (object.Font == Enum.Font.GothamMedium and "label" or "body")
    object:SetAttribute("ExodusFontRole", role)
  end
  Spec.applyFont(object, font, role)
end

-- spec / text color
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
  if object:IsA("TextLabel") or object:IsA("TextBox") or object:IsA("TextButton") then object.TextColor3 = Spec.textColor(object, object.TextColor3) end
end

-- spec / set text color
function Spec.setTextColor(root, color, role)
  if typeof(color) ~= "Color3" then return end
  if role ~= nil and (type(role) ~= "string" or not role:match("^[%w_]+$")) then return end
  root:SetAttribute(role and ("ExodusTextColor_" .. role) or "ExodusTextColor", color)
  Spec.refreshTextColor(root)
  for _, object in ipairs(root:GetDescendants()) do
    Spec.refreshTextColor(object)
  end
end

-- Keep the original touch targets. Desktop metrics are local to each window.
-- Executor ui/core/spec.js and app/settings/page.css.
local desktop = setmetatable({
  PANEL_W = 840, PANEL_H = 520, TAB_WIDTH = 154, WINDOW_EDGE_MARGIN = 48,
}, { __index = Spec })
function Spec.windowMetrics(input)
  if not input.TouchEnabled and (input.KeyboardEnabled or input.MouseEnabled) then return desktop end
  return Spec
end

return Spec
