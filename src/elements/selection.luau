--!strict
--!optimize 2
-- [[ selection ]]

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.Parent.ui.controls)
local Base = require(script.Parent.base)
local Elements = {}
local corner = Base.corner
local stroke = Base.stroke
local makeCard = Base.makeCard
local newHandle = Base.newHandle
local registerOrWarn = Base.registerOrWarn
local connectClick = Base.connectClick

-- add segments
local function addSegments(ctx, parent, id, config, withNumber)
  local theme = Theme.current
  local values = config.Values or {}
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local row = Instance.new("Frame")
  row.Name = "Segments"
  row.BorderSizePixel = 0
  row.BackgroundColor3 = theme.SelectionTrack
  title.TextTruncate = Enum.TextTruncate.AtEnd
  corner(row, theme.RadiusTable.Control)
  stroke(row)
  row.Parent = card
  local count = math.max(#values, 1)
  local indicator = Instance.new("Frame")
  indicator.Name = "Selection"
  indicator.BorderSizePixel = 0
  indicator.BackgroundColor3 = theme.SelectionThumb
  indicator.Size = UDim2.new(1 / count, -2 * Spec.SEGMENTED_PAD, 1, -2 * Spec.SEGMENTED_PAD)
  indicator.Visible = #values > 0
  corner(indicator, theme.RadiusTable.Control)
  stroke(indicator)
  indicator.Parent = row
  local buttons = {}
  local handle
  local function apply(value)
    local index = table.find(values, value)
    if not index then return #values == 0 end
    local colors = config.Colors or {}
    local selected = handle._accent or colors[value] or theme.SelectorColors[value] or theme.SelectionThumb
    local ink = Theme.foreground(selected)
    ctx.motion:to(indicator, {
      Position = UDim2.new((index - 1) / count, Spec.SEGMENTED_PAD, 0, Spec.SEGMENTED_PAD),
      BackgroundColor3 = selected,
    })
    for i, button in ipairs(buttons) do
      ctx.motion:to(button, {
        TextColor3 = Spec.textColor(button, i == index and ink or theme.TextMuted),
        TextTransparency = i == index and 0 or theme.TransparencyTable.SecondaryText,
      })
    end
    return true
  end
  local initial = config.Default
  if not table.find(values, initial) then initial = values[1] end
  handle = newHandle(ctx, id, withNumber and "RateSelector" or "Segmented", initial, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  for index, option in ipairs(values) do
    local button = Instance.new("TextButton")
    button.Name = "Segment"
    button.BackgroundTransparency = 1
    button.BorderSizePixel = 0
    button.Text = config.Labels and config.Labels[option] or tostring(option)
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Font = Enum.Font.GothamMedium
    button.TextSize = Spec.TEXT.control
    button.Size = UDim2.new(1 / count, -2 * Spec.SEGMENTED_PAD, 1, -2 * Spec.SEGMENTED_PAD)
    button.Position = UDim2.new((index - 1) / count, Spec.SEGMENTED_PAD, 0, Spec.SEGMENTED_PAD)
    button.ZIndex = Spec.LAYER.ClickArea
    button:SetAttribute("FeedbackSurface", "Parent")
    corner(button, theme.RadiusTable.Control)
    button.Parent = row
    buttons[index] = button
    connectClick(ctx, button, function()
      if handle._enabled then handle:SetValue(option) end
    end)
  end
  ctx.paints[1] = function()
    row.BackgroundColor3 = theme.SelectionTrack
    apply(handle.Value)
  end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  return handle, ctx
end
function Elements.addSegmented(ctx, parent, id, config) return (addSegments(ctx, parent, id, config or {}, false)) end

-- elements / add rate selector
function Elements.addRateSelector(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local modes, values, labels, colors = {}, {}, {}, {}
  for _, mode in ipairs(config.Modes or {}) do
    if type(mode.Value) == "string" and not modes[mode.Value] then
      modes[mode.Value] = mode
      values[#values + 1] = mode.Value
      labels[mode.Value] = mode.Label
      colors[mode.Value] = mode.Color
    end
  end
  if not values[1] then
    warn("[ExodusUi] AddRateSelector precisa de Modes com Value (string).")
    return nil
  end
  local properties = table.clone(config)
  properties.Values, properties.Labels, properties.Colors = values, labels, colors
  local handle, scoped = addSegments(ctx, parent, id, properties, true)
  if not handle then return nil end
  local box = Instance.new("TextBox")
  box.Name = "ValueInput"
  box.BorderSizePixel = 0
  Controls.field(box, scoped)
  box.Parent = handle.Instance
  local function optionFor(mode) return mode and ctx.lib.Options[mode.Option] end
  local function refresh()
    local mode = modes[handle.Value]
    local option = optionFor(mode)
    box.TextEditable = handle._enabled and option ~= nil and not mode.ReadOnly
    box.Text = option and tostring(option:GetValue()) or (mode.Label or mode.Value)
  end
  handle._paintInput = refresh
  handle:OnChanged(refresh)
  for _, mode in pairs(modes) do
    local option = optionFor(mode)
    if option and option.Subscribe then scoped.lifetime:add(option:Subscribe(refresh)) end
  end
  scoped.lifetime:connect(box.FocusLost, function()
    local mode = modes[handle.Value]
    local option = optionFor(mode)
    if handle._enabled and option and not mode.ReadOnly then
      local value = State.clampNumber(box.Text, mode.Min, mode.Max, nil)
      if value ~= nil then option:SetValue(value) end
    end
    refresh()
  end)
  refresh()
  return handle
end

-- elements / add rate
function Elements.addRate(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local max = math.floor(State.clampNumber(config.Max, 1, 20, 5))
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local row = Instance.new("Frame")
  row.Name = "Stars"
  row.BackgroundTransparency = 1
  row:SetAttribute("Count", max)
  row.Parent = card
  local grid = Instance.new("UIGridLayout")
  grid.SortOrder = Enum.SortOrder.LayoutOrder
  grid.CellPadding = UDim2.fromOffset(Spec.RATE_STAR_GAP, Spec.RATE_STAR_GAP)
  grid.Parent = row
  local filled = Assets.resolveImage("exodus.rating-fill") or ""
  local outline = Assets.resolveImage("exodus.rating-outline") or ""
  local stars = {}
  local handle
  local function apply(value)
    local number = State.clampNumber(value, 0, max, 0)
    for index, star in ipairs(stars) do
      local active = index <= number
      ctx.motion:to(star, {
        ImageColor3 = active and (handle._accent or Theme.current.Accent) or Theme.current.TextMuted,
      }, Motion.Duration.Control, nil, Motion.Curve.Enter)
      ctx.motion:to(star:FindFirstChild("Fill"), {
        ImageColor3 = handle._accent or Theme.current.Accent,
        ImageTransparency = active and 0 or 1,
      }, Motion.Duration.Control, nil, Motion.Curve.Enter)
    end
    return true, number
  end
  handle = newHandle(ctx, id, "Rate", State.clampNumber(config.Default, 0, max, 0), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  for index = 1, max do
    local star = Instance.new("ImageButton")
    star.Name = "Star"
    star.BackgroundTransparency = 1
    star.ScaleType = Enum.ScaleType.Fit
    star.LayoutOrder = index
    star.Size = UDim2.fromOffset(Spec.RATE_STAR, Spec.RATE_STAR)
    star:SetAttribute("FeedbackSurface", "None")
    star.Image = outline
    star.AutoButtonColor = false
    local fill = Instance.new("ImageLabel")
    fill.Name = "Fill"
    fill.BackgroundTransparency = 1
    fill.Image = filled
    fill.ImageTransparency = 1
    fill.ScaleType = Enum.ScaleType.Fit
    fill.AnchorPoint = Vector2.new(0.5, 0.5)
    fill.Position = UDim2.fromScale(0.5, 0.5)
    fill.Size = UDim2.fromScale(1, 1)
    fill.Parent = star
    star.Parent = row
    stars[index] = star
    connectClick(ctx, star, function()
      if handle._enabled then handle:SetValue(index) end
    end)
  end
  ctx.paints[1] = function() apply(handle.Value) end
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  return handle
end

return Elements
