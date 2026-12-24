--!strict
--!optimize 2
-- [[ actions ]]

local Shortcuts = require(script.Parent.Parent.core.shortcuts)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)
local Overlay = require(script.Parent.Parent.ui.overlay)
local Picker = require(script.Parent.Parent.ui.picker)
local Base = require(script.Parent.base)
local Elements = {}
local corner = Base.corner
local stroke = Base.stroke
local makeCard = Base.makeCard
local bindAccent = Base.bindAccent
local newHandle = Base.newHandle
local registerOrWarn = Base.registerOrWarn
local connectClick = Base.connectClick

-- elements / add colorpicker
function Elements.addColorpicker(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local defaultColor = config.Default or Color3.fromRGB(233, 240, 255)
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local swatch = Instance.new("TextButton")
  swatch.Name = "Swatch"
  swatch.BackgroundColor3 = defaultColor
  swatch.BorderSizePixel = 0
  swatch.Text = ""
  swatch.Size = UDim2.fromOffset(Spec.COLOR_SWATCH_W, Spec.COLOR_SWATCH_H)
  swatch.Parent = card
  corner(swatch, theme.RadiusTable.Control)
  stroke(swatch)
  local transparency = config.Transparency or 0
  local handle
  local function isColor3(value)
    if typeof(value) == "Color3" then return true end
    return type(value) == "table" and type(value.R) == "number" and type(value.G) == "number" and type(value.B) == "number"
  end
  local function apply(value)
    if not isColor3(value) then
      warn("[ExodusUi] Colorpicker '" .. id .. "': precisa de um Color3.")
      return false
    end
    swatch.BackgroundColor3 = value
    return true
  end
  handle = newHandle(ctx, id, "Colorpicker", defaultColor, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  handle._defaultTransparency = config.Transparency or 0
  function handle:SetTransparency(value)
    local number = tonumber(value)
    if number then
      transparency = math.clamp(number, 0, 1)
      swatch.BackgroundTransparency = transparency
    end
  end
  function handle:GetTransparency() return transparency end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  handle:SetTransparency(transparency)
  local trigger = Instance.new("TextButton")
  trigger.Name = "OpenColor"
  trigger.Text = ""
  trigger.BackgroundTransparency = 1
  trigger.Size = UDim2.fromScale(1, 1)
  trigger:SetAttribute("FeedbackSurface", "Card")
  trigger.Parent = card
  swatch.Selectable = false
  swatch.Interactable = false
  local function open()
    if handle._enabled and Overlay.canInteract(ctx.dialog) then Picker.open(ctx, handle, title.Text) end
  end
  connectClick(ctx, trigger, open)
  return handle
end

-- elements / add keybind
function Elements.addKeybind(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local mode = config.Mode == "Hold" and "Hold" or "Toggle"
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local button = Instance.new("TextButton")
  button.Name = "Keybind"
  button.BackgroundColor3 = theme.Keybind
  button.BorderSizePixel = 0
  button.Text = ""
  button.TextColor3 = Spec.textColor(button, theme.Text)
  button.Font = Enum.Font.Gotham
  button.TextSize = Spec.TEXT.body
  button.Parent = card
  corner(button, theme.RadiusTable.Control or Spec.RADIUS.control)
  local handle
  local held = false
  local function keyName(keyCode)
    if typeof(keyCode) == "EnumItem" then return keyCode.Name end
    return "Unknown"
  end
  local function apply(value)
    if type(value) == "string" then
      local ok, key = pcall(function() return value:match("^MouseButton[123]$") and Enum.UserInputType[value] or Enum.KeyCode[value] end)
      if not ok then return false end
      value = key
    end
    if not Shortcuts.valid(value) then return false end
    Motion.text(ctx.motion, button, keyName(value), 0)
    return true, value
  end
  handle = newHandle(ctx, id, "Keybind", config.Default or Enum.KeyCode.Unknown, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  function handle:GetState() return held end
  local pressedKey
  local function paintHeld()
    ctx.motion:to(button, { BackgroundColor3 = held and (handle._accent or theme.ToggleToggled) or theme.Keybind })
    button.TextColor3 = Spec.textColor(button, held and Theme.foreground(handle._accent or theme.ToggleToggled) or theme.Text)
  end
  bindAccent(handle, paintHeld)
  apply(handle.Value)
  local function change(active)
    held = active
    if not ctx.lifetime._destroyed then paintHeld() end
    if type(config.Callback) == "function" then pcall(config.Callback, held) end
  end
  local capture = ctx.window:_shortcut(handle, {
    life = ctx.lifetime,
    available = function() return handle._enabled and not handle._destroyed and Overlay.canInteract(ctx.dialog) end,
    finish = function(key)
      if key then
        handle:SetValue(key)
      else
        apply(handle.Value)
      end
    end,
    press = function(key)
      pressedKey = key
      change(mode == "Hold" or not held)
    end,
    release = function(key)
      if mode == "Hold" and held and (not key or key == pressedKey) then change(false) end
    end,
  })
  connectClick(ctx, button, function()
    if handle._enabled and capture() then Motion.text(ctx.motion, button, "...", 0) end
  end)
  ctx.paints[1] = paintHeld
  return handle
end

-- elements / add button
function Elements.addButton(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  if type(config.Callback) ~= "function" then
    warn("[ExodusUi] AddButton precisa de um Callback.")
    return nil
  end
  local card, title, description, ctx = makeCard(ctx, parent, config)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  local button = Instance.new("TextButton")
  button.Name = "Button"
  button.BackgroundColor3 = theme.HeaderButton
  button.BorderSizePixel = 0
  button.Text = config.Title or "Button"
  button:SetAttribute("FeedbackSurface", "Card")
  button.TextTransparency = 1
  button.BackgroundTransparency = 1
  button.Size = UDim2.fromScale(1, 1)
  button.Parent = card
  local actionIcon = Instance.new("Frame")
  actionIcon.Name = "ActionIcon"
  actionIcon.Size = UDim2.fromOffset(Spec.ICON_SM, Spec.ICON_SM)
  actionIcon.BackgroundTransparency = 1
  actionIcon.Parent = card
  Assets.createIcon(actionIcon, config.Icon or "exodus.chevron")
  if not config.Icon then actionIcon.Rotation = -90 end
  local handle = {}
  handle.Instance = card
  handle.Kind = "Button"
  handle._enabled = true
  handle.Value = nil
  handle._destroyed = false
  function handle:GetValue() return nil end
  function handle:SetValue(_value) end
  function handle:OnChanged(fn) return handle end
  function handle:SetTitle(text)
    title.Text = text or ""
    button.Text = text or ""
  end
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then descriptionLabel.Text = text or "" end
  end
  function handle:SetVisible(visible) card.Visible = visible ~= false end
  function handle:SetEnabled(enabled)
    handle._enabled = enabled ~= false
    title.TextTransparency = handle._enabled and 0 or theme.TransparencyTable.Disabled
    button.Active = handle._enabled
  end
  function handle:Destroy()
    if handle._destroyed then return end
    handle._destroyed = true
    pcall(function() card:Destroy() end)
  end
  connectClick(ctx, button, function()
    if handle._enabled and not handle._destroyed then pcall(config.Callback) end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = Theme.current.HeaderButton
    button.TextColor3 = Spec.textColor(button, Theme.current.Text)
  end
  return handle
end

return Elements
