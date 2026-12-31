--!strict
--!optimize 2
-- [[ inputs ]]

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.Parent.ui.controls)
local Base = require(script.Parent.base)
local Elements = {}
local corner = Base.corner
local stroke = Base.stroke
local makeCard = Base.makeCard
local bindAccent = Base.bindAccent
local newHandle = Base.newHandle
local registerOrWarn = Base.registerOrWarn
local connectClick = Base.connectClick

-- elements / add toggle
function Elements.addToggle(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local background = Instance.new("TextButton")
  background.Name = "Background"
  background.BackgroundTransparency = 1
  background.Text = ""
  background.Size = UDim2.fromScale(1, 1)
  background.ZIndex = Spec.LAYER.ClickSurface
  background:SetAttribute("FeedbackSurface", "Card")
  background.Parent = card
  local track = Instance.new("Frame")
  track.Name = "Track"
  track.BackgroundColor3 = theme.ToggleSlider
  track.BorderSizePixel = 0
  track.Size = UDim2.fromOffset(Spec.TOGGLE_TRACK_W, Spec.TOGGLE_TRACK_H)
  track.Parent = card
  corner(track, Spec.RADIUS.pill)
  stroke(track)
  local thumb = Instance.new("Frame")
  thumb.Name = "Thumb"
  thumb.BackgroundColor3 = theme.ToggleThumb
  thumb.BorderSizePixel = 0
  thumb.AnchorPoint = Vector2.new(0, 0.5)
  thumb.Position = UDim2.new(0, Spec.TOGGLE_THUMB_INSET, 0.5, 0)
  thumb.Size = UDim2.fromOffset(Spec.TOGGLE_THUMB, Spec.TOGGLE_THUMB)
  thumb.Parent = track
  corner(thumb, Spec.RADIUS.pill)
  stroke(thumb)
  local clickArea = Instance.new("TextButton")
  clickArea.Name = "Click"
  clickArea.BackgroundTransparency = 1
  clickArea.Text = ""
  clickArea.AnchorPoint = Vector2.new(1, 0.5)
  clickArea.Position = UDim2.new(1, Spec.TOGGLE_CLICK_OVERHANG, 0.5, 0)
  clickArea.Size = UDim2.fromOffset(Spec.TOGGLE_CLICK_W, Spec.TOGGLE_CLICK_H)
  clickArea.ZIndex = Spec.LAYER.ClickArea
  clickArea:SetAttribute("FeedbackSurface", "Parent")
  clickArea.Parent = track
  local handle
  local function apply(value)
    local on = value == true
    local ink = Theme.foreground(handle._accent or theme.ToggleToggled)
    ctx.motion:to(track, { BackgroundColor3 = on and (handle._accent or theme.ToggleToggled) or theme.ToggleSlider })
    ctx.motion:to(thumb, {
      BackgroundColor3 = on and ink or theme.ToggleThumb,
      Position = on and UDim2.new(1, -(Spec.TOGGLE_THUMB_INSET + Spec.TOGGLE_THUMB), 0.5, 0) or UDim2.new(0, Spec.TOGGLE_THUMB_INSET, 0.5, 0),
    }, Motion.Duration.Surface, nil, Motion.Curve.Spring)
    return true, on
  end
  handle = newHandle(ctx, id, "Toggle", config.Default == true, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  connectClick(ctx, clickArea, function()
    if handle._enabled then handle:SetValue(not handle.Value) end
  end)
  connectClick(ctx, background, function()
    if handle._enabled then handle:SetValue(not handle.Value) end
  end)
  return handle
end

-- elements / add slider
function Elements.addSlider(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = math.max(min, State.clampNumber(config.Max, nil, nil, 100))
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundTransparency = 1
  valueLabel.Text = ""
  valueLabel.TextColor3 = Spec.textColor(valueLabel, theme.Text)
  valueLabel.Font = Enum.Font.GothamMedium
  valueLabel.TextSize = Spec.TEXT.body
  valueLabel.TextXAlignment = Enum.TextXAlignment.Right
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AnchorPoint = Vector2.new(1, 0)
  valueLabel.Position = UDim2.new(1, -Spec.INSET, 0, Spec.CARD_GAP)
  valueLabel.Size = UDim2.new(0, Spec.SLIDER_VALUE_W, 0, Spec.CARD_TITLE_H)
  valueLabel.Parent = card
  local handle
  local rangeMin, rangeMax = min, max
  local slider = Controls.slider(card, ctx.lifetime, ctx.motion, {
    Position = UDim2.new(),
    Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.SLIDER_RAIL_H),
    Enabled = function() return handle and handle._enabled end,
    Step = function() return step / math.max(step, rangeMax - rangeMin) end,
  })
  local function formatValue(value) return tostring(value) .. (config.Suffix or "") end
  local function apply(value)
    local number = State.clampNumber(value, rangeMin, rangeMax, rangeMin)
    number = State.snapStep(number, step, rangeMin)
    number = State.clampNumber(number, rangeMin, rangeMax, rangeMin)
    local fraction = rangeMax > rangeMin and (number - rangeMin) / (rangeMax - rangeMin) or 0
    slider:SetValue(fraction)
    valueLabel.Text = formatValue(number)
    return true, number
  end
  handle = newHandle(ctx, id, "Slider", State.clampNumber(config.Default, min, max, min), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  function handle:SetRange(newMin, newMax)
    rangeMin = State.clampNumber(newMin, nil, nil, rangeMin)
    rangeMax = math.max(rangeMin, State.clampNumber(newMax, nil, nil, rangeMax))
    handle:SetValue(handle.Value)
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  slider:OnChanged(function(fraction) handle:SetValue(rangeMin + fraction * (rangeMax - rangeMin)) end)
  ctx.paints[1] = function()
    valueLabel.TextColor3 = Spec.textColor(valueLabel, Theme.current.Text)
    slider:Paint(handle._accent)
  end
  bindAccent(handle, function() slider:Paint(handle._accent) end)
  return handle
end

-- elements / add input
function Elements.addInput(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local box = Instance.new("TextBox")
  box.Name = "Input"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = config.Default or ""
  box.PlaceholderText = config.Placeholder or "Digite aqui"
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.PlaceholderColor3 = theme.InputPlaceholder
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.body
  box.TextXAlignment = Enum.TextXAlignment.Left
  box.ClearTextOnFocus = false
  box.Parent = card
  Controls.field(box, ctx)
  local handle
  local function apply(value)
    if config.Validate and config.Validate(value) == false then
      box.Text = tostring(handle.Value or "")
      return false
    end
    box.Text = tostring(value or "")
    return true, box.Text
  end
  handle = newHandle(ctx, id, "Input", config.Default or "", apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  if config.Live then
    ctx.lifetime:connect(box:GetPropertyChangedSignal("Text"), function()
      if handle._enabled and box.Text ~= handle.Value then handle:SetValue(box.Text) end
    end)
  end
  ctx.lifetime:connect(box.FocusLost, function(enterPressed)
    if handle._enabled then
      handle:SetValue(box.Text)
    else
      box.Text = tostring(handle.Value)
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    box.BackgroundColor3 = Theme.current.Input
    box.TextColor3 = Spec.textColor(box, Theme.current.InputText)
    box.PlaceholderColor3 = Theme.current.TextMuted
  end
  return handle
end

-- elements / add number
function Elements.addNumber(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local min = config.Min ~= nil and State.clampNumber(config.Min, nil, nil, 0) or nil
  local max = config.Max ~= nil and State.clampNumber(config.Max, min, nil, min or 100) or nil
  local step = State.clampNumber(config.Step, 0.000001, nil, 1)
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local box = Instance.new("TextBox")
  box.Name = "Number"
  box.BackgroundColor3 = theme.Input
  box.BorderSizePixel = 0
  box.Text = tostring(config.Default or 0)
  box.TextColor3 = Spec.textColor(box, theme.InputText)
  box.Font = Enum.Font.Gotham
  box.TextSize = Spec.TEXT.body
  box.TextXAlignment = Enum.TextXAlignment.Right
  box.ClearTextOnFocus = false
  box.Parent = card
  Controls.field(box, ctx)
  local handle
  local function apply(value)
    local number = State.clampNumber(value, min, max, config.Default or 0)
    number = State.snapStep(number, step, min)
    number = State.clampNumber(number, min, max, 0)
    Motion.text(ctx.motion, box, tostring(number), 0)
    return true, number
  end
  handle = newHandle(ctx, id, "Number", State.clampNumber(config.Default, min, max, 0), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  ctx.lifetime:connect(box.FocusLost, function()
    if handle._enabled then
      local number = tonumber(box.Text)
      if number == nil then
        warn("[ExodusUi] Number '" .. id .. "': valor invalido, ignorado.")
        box.Text = tostring(handle.Value)
      else
        handle:SetValue(number)
      end
    end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    box.BackgroundColor3 = Theme.current.Input
    box.TextColor3 = Spec.textColor(box, Theme.current.InputText)
  end
  return handle
end

-- elements / add checkbox
function Elements.addCheckbox(ctx, parent, id, config)
  local handle = Elements.addToggle(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Checkbox"
  local track = handle.Instance:FindFirstChild("Track")
  track.Size = UDim2.fromOffset(Spec.CHECKBOX_TRACK, Spec.CHECKBOX_TRACK)
  track:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, Theme.current.RadiusTable.Control)
  track:FindFirstChild("Thumb").Visible = false
  local mark = Assets.createIcon(track, "exodus.check", {
    Name = "Checkmark",
    ImageTransparency = handle.Value and 0 or 1,
  })
  if not mark then return handle end
  local scoped = Scope.attach(ctx, handle.Instance)
  local function paintMark() Assets.foreground(mark, Theme.foreground(handle._accent or Theme.current.ToggleToggled), true) end
  scoped.paints[1] = paintMark
  bindAccent(handle, function()
    handle._apply(handle.Value)
    paintMark()
  end)
  paintMark()
  local motion = Motion.new(scoped.lifetime, ctx.animations)
  local markScale = Instance.new("UIScale")
  markScale.Scale = handle.Value and 1 or Spec.CHECKBOX_MARK_SCALE_OFF
  markScale.Parent = mark
  handle:OnChanged(function(value)
    motion:to(mark, { ImageTransparency = value and 0 or 1 })
    motion:to(markScale, { Scale = value and 1 or Spec.CHECKBOX_MARK_SCALE_OFF })
  end)
  return handle
end

-- elements / add stepper
function Elements.addStepper(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local handle = Elements.addNumber(ctx, parent, id, config)
  if not handle then return nil end
  handle.Kind = "Stepper"
  local card = handle.Instance
  local scoped = Scope.attach(ctx, card)
  local box = card:FindFirstChild("Number")
  box.TextXAlignment = Enum.TextXAlignment.Center
  local step = State.clampNumber(config.Step, 0.001, nil, 1)
  for index, delta in ipairs({ -step, step }) do
    local button = Instance.new("TextButton")
    button.Name = index == 1 and "Decrease" or "Increase"
    button.Text = ""
    Assets.createIcon(button, index == 1 and "exodus.minimize" or "exodus.catalog.plus")
    button.BackgroundColor3 = Theme.current.HeaderButton
    button.BorderSizePixel = 0
    button.Parent = card
    corner(button, Theme.current.RadiusTable.Control)
    connectClick(scoped, button, function()
      if handle._enabled then handle:SetValue(handle.Value + delta) end
    end)
    scoped.paints[1] = function() button.BackgroundColor3 = Theme.current.HeaderButton end
  end
  return handle
end

return Elements
