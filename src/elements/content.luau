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

-- passive
local function passive(root, kind, value, apply)
  local handle = { Instance = root, Kind = kind, Value = value }
  function handle:GetValue() return self.Value end
  function handle:SetValue(nextValue)
    if apply then self.Value = apply(nextValue, self.Value) end
  end
  function handle:OnChanged(_) return self end
  function handle:SetTitle(text)
    local title = root:FindFirstChild("Title")
    if title then title.Text = text or "" end
  end
  function handle:SetVisible(visible) root.Visible = visible ~= false end
  function handle:SetEnabled(_) end
  function handle:Destroy()
    pcall(function() root:Destroy() end)
  end
  return handle
end

-- text label
local function textLabel(parent, name, text, inset, height)
  local label = Instance.new("TextLabel")
  label.Name = name
  label.BackgroundTransparency = 1
  label.Text = text
  label.Font = Enum.Font.Gotham
  label.TextSize = Spec.TEXT.body
  label.TextXAlignment = Enum.TextXAlignment.Left
  label.TextWrapped = true
  label.AutomaticSize = Enum.AutomaticSize.Y
  label.Size = UDim2.new(1, -2 * inset, 0, height)
  if name == "Content" then label.TextYAlignment = Enum.TextYAlignment.Top end
  label.Parent = parent
  return label
end

-- bind text
local function bindText(ctx, label)
  local function paint()
    label.TextColor3 = Spec.textColor(label, Theme.current.TextMuted)
    label.TextTransparency = Theme.current.TransparencyTable.SecondaryText
  end
  ctx.paints[1] = paint
  paint()
  return function(value)
    label.Text = tostring(value or "")
    return label.Text
  end
end

-- elements / add label
function Elements.addLabel(ctx, parent, config)
  if type(config) ~= "table" then config = {} end
  local label = textLabel(parent, "Label", config.Text or "", 0, Spec.CARD_TITLE_H)
  local handle = passive(label, "Label", config.Text or "", bindText(Scope.attach(ctx, label), label))
  function handle:SetTitle(text) self:SetValue(text) end
  return handle
end

-- add content
local function addContent(ctx, parent, config, kind)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local card, title, _, scoped = makeCard(ctx, parent, config)
  if kind == "Alert" then
    local alert = config.Type or "info"
    card:SetAttribute("ExodusAlert", alert)
    card.BackgroundColor3 = alert == "warn" and theme.Warning or (alert == "error" and theme.Error or theme.ToastInfo)
    card.BackgroundTransparency = 0.85
  elseif kind == "Display" and config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(1, 0)
    holder.Position = UDim2.new(1, -Spec.INSET, 0, Spec.DISPLAY_ICON_Y)
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Parent = card
    Assets.createIcon(holder, config.Icon)
  end
  local body = textLabel(card, "Content", config.Content or "", Spec.INSET, Spec.CARD_BODY_H)
  local handle = passive(card, kind, config.Content or "", bindText(scoped, body))
  function handle:SetTitle(text) title.Text = text or "" end
  function handle:SetDescription(text)
    local description = card:FindFirstChild("Description")
    if description then description.Text = text or "" end
  end
  return handle
end
function Elements.addParagraph(ctx, parent, config) return addContent(ctx, parent, config, "Paragraph") end
function Elements.addDisplay(ctx, parent, config) return addContent(ctx, parent, config, "Display") end
function Elements.addAlert(ctx, parent, config) return addContent(ctx, parent, config, "Alert") end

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
  return passive(line, "Divider")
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
  local handle = passive(space, "Spacer", height, function(value, current)
    local nextHeight = State.clampNumber(value, 0, Spec.SPACER_MAX_H, current)
    space.Size = UDim2.new(1, 0, 0, nextHeight)
    return nextHeight
  end)
  function handle:SetHeight(value) self:SetValue(value) end
  return handle
end

return Elements
