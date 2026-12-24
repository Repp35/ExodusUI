--!strict
--!optimize 2
-- [[ data ]]

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Motion = require(script.Parent.Parent.core.motion)
local Base = require(script.Parent.base)
local Elements = {}
local corner = Base.corner
local stroke = Base.stroke
local makeCard = Base.makeCard
local bindAccent = Base.bindAccent
local newHandle = Base.newHandle
local registerOrWarn = Base.registerOrWarn

-- elements / add readout
function Elements.addReadout(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, description, ctx = makeCard(ctx, parent, config)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  local valueLabel = Instance.new("TextLabel")
  valueLabel.Name = "Value"
  valueLabel.BackgroundColor3 = theme.Readout
  valueLabel.BackgroundTransparency = theme.TransparencyTable.Readout or 0.2
  valueLabel.BorderSizePixel = 0
  valueLabel.Text = tostring(config.Default or "")
  valueLabel.TextColor3 = Spec.textColor(valueLabel, theme.Text)
  valueLabel.Font = Enum.Font.Gotham
  valueLabel.TextSize = Spec.TEXT.body
  valueLabel.TextXAlignment = Enum.TextXAlignment.Center
  valueLabel.TextTruncate = Enum.TextTruncate.AtEnd
  valueLabel.AutomaticSize = Enum.AutomaticSize.X
  valueLabel.AnchorPoint = Vector2.new(1, 0.5)
  valueLabel.Position = UDim2.new(1, -Spec.INSET, 0.5, 0)
  valueLabel.Size = UDim2.new(0, 0, 0, Spec.CONTROL_H)
  valueLabel.Parent = card
  local valueCap = Instance.new("UISizeConstraint")
  valueCap.MaxSize = Vector2.new(Spec.READOUT_VALUE_MAX_W, Spec.CONTROL_H)
  valueCap.Parent = valueLabel
  local valuePadding = Instance.new("UIPadding")
  valuePadding.PaddingLeft = UDim.new(0, Spec.INSET)
  valuePadding.PaddingRight = UDim.new(0, Spec.INSET)
  valuePadding.Parent = valueLabel
  corner(valueLabel, theme.RadiusTable.Control)
  stroke(valueLabel)
  local handle
  local function apply(value)
    Motion.text(ctx.motion, valueLabel, tostring(value or ""), 0)
    return true, valueLabel.Text
  end
  handle = newHandle(ctx, id, "Readout", config.Default or "", apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  ctx.paints[#ctx.paints + 1] = function()
    valueLabel.BackgroundColor3 = Theme.current.Readout
    valueLabel.TextColor3 = Spec.textColor(valueLabel, Theme.current.Text)
  end
  return handle
end

-- elements / add progress bar
function Elements.addProgressBar(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local min = State.clampNumber(config.Min, nil, nil, 0)
  local max = State.clampNumber(config.Max, min, nil, math.max(min, 100))
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local bar = Instance.new("Frame")
  bar.Name = "Bar"
  bar.BackgroundColor3 = theme.SliderRail
  bar.BorderSizePixel = 0
  bar.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.PROGRESS_BAR_H)
  bar.Parent = card
  corner(bar, Spec.RADIUS.pill)
  stroke(bar)
  local fill = Instance.new("Frame")
  fill.Name = "Fill"
  fill.BackgroundColor3 = theme.ProgressFill
  fill.BorderSizePixel = 0
  fill.Size = UDim2.new(0, 0, 1, 0)
  fill.Parent = bar
  corner(fill, Spec.RADIUS.pill)
  stroke(fill)
  local handle
  local function apply(value)
    local number = State.clampNumber(value, min, max, min)
    local fraction = max > min and (number - min) / (max - min) or 0
    ctx.motion:to(fill, { Size = UDim2.new(fraction, 0, 1, 0) })
    return true, number
  end
  handle = newHandle(ctx, id, "ProgressBar", State.clampNumber(config.Default, min, max, min), apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  apply(handle.Value)
  ctx.paints[#ctx.paints + 1] = function()
    bar.BackgroundColor3 = Theme.current.SliderRail
    fill.BackgroundColor3 = handle._accent or Theme.current.ProgressFill
  end
  bindAccent(handle, function() fill.BackgroundColor3 = handle._accent or theme.ProgressFill end)
  return handle
end

-- elements / add image
function Elements.addImage(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local size = config.Size
  if typeof(size) ~= "UDim2" then size = UDim2.fromOffset(Spec.IMAGE_DEFAULT_SIZE, Spec.IMAGE_DEFAULT_SIZE) end
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local holder = Instance.new("Frame")
  holder.Name = "Image"
  holder.BackgroundTransparency = 1
  holder.BorderSizePixel = 0
  holder.AnchorPoint = Vector2.new(0.5, 0)
  holder.Size = size
  holder.Parent = card
  local function applyImage(value)
    for _, child in ipairs(holder:GetChildren()) do
      child:Destroy()
    end
    if type(value) ~= "string" or value == "" then return end
    Assets.createIcon(holder, value, { Size = UDim2.fromScale(1, 1) })
  end
  applyImage(config.Image)
  local handle = {}
  handle.Instance = card
  handle.Kind = "Image"
  handle.Value = config.Image or ""
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    applyImage(handle.Value)
  end
  function handle:SetImage(imageValue) handle:SetValue(imageValue) end
  function handle:OnChanged(fn) return handle end
  function handle:SetTitle(text) title.Text = text or "" end
  function handle:SetDescription(text)
    local descriptionLabel = card:FindFirstChild("Description")
    if descriptionLabel then descriptionLabel.Text = text or "" end
  end
  function handle:SetVisible(visible) card.Visible = visible ~= false end
  function handle:SetEnabled(_enabled) end
  function handle:Destroy()
    pcall(function() card:Destroy() end)
  end
  return handle
end

-- elements / add custom
function Elements.addCustom(ctx, parent, id, config)
  local factory = config.Build or ctx.lib._components[config.Type]
  if type(factory) ~= "function" then return nil end
  local height = State.clampNumber(config.Height, Spec.CONTROL_H, 2048, 120)
  local card, title, _, scope = makeCard(ctx, parent, config)
  local body = Instance.new("Frame")
  body.Name = "CustomBody"
  body.BackgroundTransparency = 1
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, height)
  body.Parent = card
  local render
  local function apply(value)
    if render and render(value, Theme.current) == false then return false end
    return true, value
  end
  local handle = newHandle(scope, id, config.Type or "Custom", config.Default, apply, card, title)
  handle.Body = body
  handle.IgnoreConfig = config.IgnoreConfig
  local ok, result = pcall(factory, {
    Body = body,
    Handle = handle,
    Theme = Theme.current,
    Motion = scope.motion,
    Lifetime = scope.lifetime,
    Gap = Spec.CARD_GAP,
    Inset = Spec.INSET,
  }, config)
  if not ok then
    handle:Destroy()
    warn("[ExodusUi] " .. tostring(result))
    return nil
  end
  if type(result) == "function" then render = result end
  if not registerOrWarn(scope, id, handle, card) then return nil end
  handle:OnChanged(config.Callback)
  return handle
end

return Elements
