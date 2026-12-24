--!strict
--!optimize 2
-- [[ content ]]

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Scope = require(script.Parent.Parent.core.scope)
local Base = require(script.Parent.base)
local Elements = {}
local makeCard = Base.makeCard

-- elements / add label
function Elements.addLabel(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local label = Instance.new("TextLabel")
  label.Name = "Label"
  label.BackgroundTransparency = 1
  label.Text = config.Text or ""
  label.TextColor3 = Spec.textColor(label, theme.TextMuted)
  label.TextTransparency = theme.TransparencyTable.SecondaryText
  label.Font = Enum.Font.Gotham
  label.TextSize = Spec.TEXT.body
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextWrapped = true
  label.AutomaticSize = Enum.AutomaticSize.Y
  label.Size = UDim2.new(1, 0, 0, Spec.CARD_TITLE_H)
  label.Parent = parent
  ctx = Scope.attach(ctx, label)
  ctx.paints[1] = function()
    label.TextColor3 = Spec.textColor(label, Theme.current.TextMuted)
    label.TextTransparency = Theme.current.TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = label
  handle.Kind = "Label"
  handle.Value = config.Text or ""
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    label.Text = handle.Value
  end
  function handle:OnChanged(fn) return handle end
  function handle:SetTitle(text) handle:SetValue(text) end
  function handle:SetVisible(visible) label.Visible = visible ~= false end
  function handle:SetEnabled(_enabled) end
  function handle:Destroy()
    pcall(function() label:Destroy() end)
  end
  return handle
end

-- elements / add paragraph
function Elements.addParagraph(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted)
    body.TextTransparency = Theme.current.TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = card
  handle.Kind = "Paragraph"
  handle.Value = config.Content or ""
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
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
  ctx.paints[#ctx.paints + 1] = function() body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted) end
  return handle
end

-- elements / add display
function Elements.addDisplay(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted)
    body.TextTransparency = Theme.current.TransparencyTable.SecondaryText
  end
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(1, 0)
    holder.Position = UDim2.new(1, -Spec.INSET, 0, Spec.DISPLAY_ICON_Y)
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Parent = card
    Assets.createIcon(holder, config.Icon)
  end
  local handle = {}
  handle.Instance = card
  handle.Kind = "Display"
  handle.Value = config.Content or ""
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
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
  ctx.paints[#ctx.paints + 1] = function() body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted) end
  return handle
end

-- elements / add alert
function Elements.addAlert(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local alertType = config.Type or "info"
  local alertColor = alertType == "warn" and theme.Warning or (alertType == "error" and theme.Error or theme.ToastInfo)
  local card, title, description, ctx = makeCard(ctx, parent, config)
  card:SetAttribute("ExodusAlert", alertType)
  card.BackgroundColor3 = alertColor
  card.BackgroundTransparency = 0.85
  local body = Instance.new("TextLabel")
  body.Name = "Content"
  body.BackgroundTransparency = 1
  body.Text = config.Content or ""
  body.TextColor3 = Spec.textColor(body, theme.TextMuted)
  body.TextTransparency = theme.TransparencyTable.SecondaryText
  body.Font = Enum.Font.Gotham
  body.TextSize = Spec.TEXT.body
  body.TextXAlignment = Enum.TextXAlignment.Left
  body.TextYAlignment = Enum.TextYAlignment.Top
  body.TextWrapped = true
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_BODY_H)
  body.Parent = card
  ctx.paints[1] = function()
    body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted)
    body.TextTransparency = Theme.current.TransparencyTable.SecondaryText
  end
  local handle = {}
  handle.Instance = card
  handle.Kind = "Alert"
  handle.Value = config.Content or ""
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = tostring(value or "")
    body.Text = handle.Value
  end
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
  ctx.paints[#ctx.paints + 1] = function() body.TextColor3 = Spec.textColor(body, Theme.current.TextMuted) end
  return handle
end

-- elements / add divider
function Elements.addDivider(ctx, parent)
  local theme = Theme.current
  local line = Instance.new("Frame")
  line.Name = "Divider"
  line.BackgroundColor3 = theme.Divider
  line.BackgroundTransparency = theme.TransparencyTable.Divider or 0.35
  line.BorderSizePixel = 0
  line.Size = UDim2.new(1, 0, 0, Spec.LINE_H)
  line.Parent = parent
  ctx = Scope.attach(ctx, line)
  ctx.paints[1] = function()
    line.BackgroundColor3 = Theme.current.Divider
    line.BackgroundTransparency = line:FindFirstChild("Expand") and 1 or Theme.current.TransparencyTable.Divider
  end
  local handle = {}
  handle.Instance = line
  handle.Kind = "Divider"
  handle.Value = nil
  function handle:GetValue() return nil end
  function handle:SetValue(_value) end
  function handle:OnChanged(fn) return handle end
  function handle:SetTitle(_text) end
  function handle:SetVisible(visible) line.Visible = visible ~= false end
  function handle:SetEnabled(_enabled) end
  function handle:Destroy()
    pcall(function() line:Destroy() end)
  end
  return handle
end

-- elements / add spacer
function Elements.addSpacer(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local height = State.clampNumber(config.Height, 0, Spec.SPACER_MAX_H, Spec.GAP)
  local space = Instance.new("Frame")
  space.Name = "Spacer"
  space.BackgroundTransparency = 1
  space.BorderSizePixel = 0
  space.Size = UDim2.new(1, 0, 0, height)
  space.Parent = parent
  ctx = Scope.attach(ctx, space)
  local handle = {}
  handle.Instance = space
  handle.Kind = "Spacer"
  handle.Value = height
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    handle.Value = State.clampNumber(value, 0, Spec.SPACER_MAX_H, handle.Value)
    space.Size = UDim2.new(1, 0, 0, handle.Value)
  end
  function handle:SetHeight(value) handle:SetValue(value) end
  function handle:OnChanged(fn) return handle end
  function handle:SetTitle(_text) end
  function handle:SetVisible(visible) space.Visible = visible ~= false end
  function handle:SetEnabled(_enabled) end
  function handle:Destroy()
    pcall(function() space:Destroy() end)
  end
  return handle
end

return Elements
