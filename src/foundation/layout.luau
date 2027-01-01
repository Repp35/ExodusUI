--!strict
--!optimize 2
-- [[ layout ]]

local Spec = require(script.Parent.spec)
local Pointer = require(script.Parent.Parent.core.pointer)
local Layout = {}
Layout.MinColumn = 170

-- layout / scale
function Layout.scale(object)
  local scale = 1
  local parent = object.Parent
  while parent and not parent:IsA("ScreenGui") do
    local factor = parent:FindFirstChildOfClass("UIScale")
    if factor and factor.Scale and factor.Scale > 0 then
      scale *= factor.Scale
    end
    parent = parent.Parent
  end
  return scale
end
function Layout.width(object) return object.AbsoluteSize.X / Layout.scale(object) end
function Layout.scrollList(life, frame, list, padding, horizontal)
  frame.AutomaticCanvasSize = Enum.AutomaticSize.None
  frame.ElasticBehavior = horizontal and Enum.ElasticBehavior.Never or Enum.ElasticBehavior.WhenScrollable
  local function refresh()
    local content = list.AbsoluteContentSize
    if not content then return end
    local scale = Layout.scale(frame)
    local view = horizontal and frame.AbsoluteSize.X or frame.AbsoluteSize.Y
    local extent = (horizontal and content.X or content.Y) + padding * scale
    local overflow = view > 0 and extent > view + 1
    local length = overflow and math.ceil(extent / scale) or 0
    frame.CanvasSize = UDim2.fromOffset(horizontal and length or 0, horizontal and 0 or length)
    Pointer.setScrolling(frame, overflow)
    if not overflow then
      frame.CanvasPosition = Vector2.new(0, 0)
    elseif horizontal then
      frame.CanvasPosition = Vector2.new(math.max(0, extent - view), 0)
    end
  end
  life:connect(list:GetPropertyChangedSignal("AbsoluteContentSize"), refresh)
  life:connect(frame:GetPropertyChangedSignal("AbsoluteSize"), refresh)
  refresh()
end

-- layout / stack
function Layout.stack(root, gap, horizontal, vertical)
  gap = gap or Spec.CARD_GAP
  local x, y = horizontal or gap, vertical or gap
  local list = Instance.new("UIListLayout")
  list.SortOrder = Enum.SortOrder.LayoutOrder
  list.Padding = UDim.new(0, gap)
  list.Parent = root
  if x > 0 or y > 0 then
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, x), UDim.new(0, x)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, y), UDim.new(0, y)
    pad.Parent = root
  end
  return list
end

-- grid measurements
function Layout.height(object) return math.round(object.AbsoluteSize.Y / Layout.scale(object)) end
function Layout.span(count, width, gap, pad) return count * width + math.max(0, count - 1) * gap + 2 * pad end
function Layout.column(count) return 1 / count, -Spec.CARD_GAP * (count - 1) / count end
local gap, inset, control = Spec.CARD_GAP, Spec.INSET, Spec.CONTROL_H
local minLabel = 3 * control

-- right
local function right(object, x, center, width)
  object.AnchorPoint = Vector2.new(1, 0.5)
  object.Position = UDim2.new(1, -x, 0, center)
  if width then object.Size = UDim2.fromOffset(width, control) end
end

-- line
local function line(object, left, top, reserve, height)
  object.AnchorPoint = Vector2.new(0, 0)
  object.Position = UDim2.fromOffset(left, top)
  object.Size = UDim2.new(1, -(left + inset + reserve), 0, height)
end

-- rating
local function rating(row, width, count, stacked, top)
  local padding = Spec.RATE_STAR_GAP
  local cell = math.min(width, Spec.RATE_STAR)
  local columns = math.clamp(math.floor((width + padding) / (cell + padding)), 1, count)
  local height = Layout.span(math.ceil(count / columns), cell, padding, 0)
  local grid = row:FindFirstChildOfClass("UIGridLayout")
  grid.CellSize = UDim2.fromOffset(cell, cell)
  grid.FillDirectionMaxCells = columns
  row.AnchorPoint = Vector2.new(stacked and 0 or 1, 0)
  row.Position = stacked and UDim2.fromOffset(inset, top) or UDim2.new(1, -inset, 0, (Spec.CARD_H - height) / 2)
  row.Size = UDim2.fromOffset(Layout.span(columns, cell, padding, 0), height)
  return height
end

-- layout / bind
function Layout.bind(card)
  if card.Name ~= "Card" then return end
  local parts = {}
  for _, part in ipairs(card:GetChildren()) do
    if part:IsA("GuiObject") then parts[part.Name] = part end
  end
  local title, description = parts.Title, parts.Description
  if not title then return end
  local field = parts.Input or parts.Keybind or parts.Number or parts.Dropdown or parts.Segments
  local accessory = parts.Track or parts.Swatch or parts.ActionIcon
  local body = parts.Content or parts.CustomBody or parts.Image or parts.Rail or parts.Bar
  local bodySize = body and body.Size
  local stars = parts.Stars and parts.Stars:GetAttribute("Count")
  local textHeight = Spec.CARD_TITLE_H + (description and Spec.CARD_DESC_H or 0)
  local indent, lastWidth, lastBody = 0, nil, nil
  local baseHeight = Spec.CARD_H
  local function updateHeight()
    local extra = parts.Choices and parts.Choices.Size.Y.Offset or 0
    local height = math.max(Spec.CARD_H, baseHeight + extra + math.min(Spec.DROPDOWN_LIST_PAD, extra))
    if card.Size.Y.Offset ~= height then card.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, height) end
  end
  card.AutomaticSize = Enum.AutomaticSize.None
  title.TextTruncate = Enum.TextTruncate.AtEnd
  local function arrange(force)
    local scale = Layout.scale(card)
    local width = math.round(card.AbsoluteSize.X / scale)
    if width <= 0 then width = Spec.MEASURE_FALLBACK_W end
    local lines = parts.Content and math.round(parts.Content.AbsoluteSize.Y / scale) or 0
    if not force and lastWidth == width and lastBody == lines then return end
    lastWidth, lastBody = width, lines
    local room = math.max(1, width - 2 * inset)
    local reserve, stacked = 0, false
    local height = Spec.CARD_H
    local top = math.max(gap + textHeight + gap, indent > 0 and Spec.CARD_H + gap or 0)
    local function needsRow(size) return size + gap + minLabel + indent > room end
    if stars then
      local total = Layout.span(stars, Spec.RATE_STAR, Spec.RATE_STAR_GAP, 0)
      stacked = needsRow(total)
      local h = rating(parts.Stars, room, stars, stacked, top)
      if stacked then
        height = top + h + gap
      else
        reserve = total + gap
      end
    elseif parts.Increase then
      local spacing = Spec.STEPPER_GAP
      local button = math.min(control, math.floor(room / 4))
      local box = math.max(1, math.min(Spec.STEPPER_BOX_W, room - 2 * (button + spacing)))
      local total = box + 2 * (button + spacing)
      stacked = needsRow(total)
      local y = stacked and top + control / 2 or height / 2
      right(parts.Increase, inset, y, button)
      right(parts.Number, inset + button + spacing, y, box)
      right(parts.Decrease, inset + button + box + 2 * spacing, y, button)
      if stacked then
        height = top + control + gap
      else
        reserve = total + gap
      end
    elseif parts.ValueInput then
      stacked = true
      local box = math.min(room, Spec.RATESELECTOR_BOX_W)
      local separate = room < box + gap + minLabel
      local inputTop = separate and top + control + gap or top
      line(field, inset, top, separate and 0 or box + gap, control)
      right(parts.ValueInput, inset, inputTop + control / 2, separate and room or box)
      height = inputTop + control + gap
    elseif field then
      local box = parts.Input or parts.Number
      local fixed = box and Spec.TEXT_BOX_W or (parts.Keybind and Spec.KEYBIND_BUTTON_W)
      local size = fixed or math.max(minLabel, math.floor(room * 0.5))
      if parts.Dropdown then size = math.min(size, Spec.DROPDOWN_MAX_W) end
      stacked = needsRow(size)
      if stacked then
        height = top + control + gap
      else
        reserve = size + gap
      end
      if stacked then
        local cap = box and Spec.TEXT_BOX_W or (parts.Dropdown and Spec.DROPDOWN_MAX_W or room)
        size = math.min(room, cap)
      end
      right(field, inset, stacked and top + control / 2 or height / 2, size)
    elseif accessory then
      reserve = accessory.Size.X.Offset + gap
      right(accessory, inset, height / 2)
    elseif parts.Value and not parts.Rail then
      local cap = math.min(Spec.READOUT_VALUE_MAX_W, math.floor(room / 2))
      stacked = needsRow(cap)
      if stacked then
        height = top + control + gap
      else
        reserve = cap + gap
      end
      parts.Value:FindFirstChildOfClass("UISizeConstraint").MaxSize = Vector2.new(stacked and room or cap, control)
      right(parts.Value, inset, stacked and top + control / 2 or height / 2)
    end
    if body then
      stacked = true
      local h = bodySize.Y.Offset
      if parts.Rail then
        reserve = math.min(Spec.SLIDER_VALUE_W, math.floor(room / 2)) + gap
        parts.Value.Size = UDim2.fromOffset(reserve - gap, Spec.CARD_TITLE_H)
        top = math.max(top, Spec.SLIDER_H - h - Spec.SLIDER_HIT_H / 2)
        line(body, inset, top, 0, h)
        height = top + h + Spec.SLIDER_HIT_H / 2
      elseif parts.Image then
        local requested = bodySize.X.Scale * width + bodySize.X.Offset
        local factor = math.min(1, room / math.max(1, requested))
        h = math.round((h + bodySize.Y.Scale * room) * factor)
        body.Position = UDim2.new(0.5, 0, 0, top)
        body.Size = UDim2.fromOffset(math.round(requested * factor), h)
        height = top + h + gap
      else
        if parts.IconHolder then reserve = Spec.ICON + gap end
        if parts.Bar then top = math.max(top, Spec.CARD_H - gap - h) end
        line(body, inset, top, 0, h)
        height = top + math.max(h, lines) + gap
      end
    end
    local y = stacked and gap or (height - textHeight) / 2
    line(title, inset + indent, y, reserve, Spec.CARD_TITLE_H)
    if description then line(description, inset + indent, y + Spec.CARD_TITLE_H, reserve, Spec.CARD_DESC_H) end
    if parts.Choices then
      local list = parts.Choices
      list.AnchorPoint = Vector2.new(1, 0)
      list.Position = UDim2.new(1, -inset, 0, height)
      local width = parts.Dropdown.Size.X.Offset
      if list.Size.X.Offset ~= width then list.Size = UDim2.fromOffset(width, list.Size.Y.Offset) end
    end
    baseHeight = height
    updateHeight()
  end
  card:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() arrange(false) end)
  if parts.Content then parts.Content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() arrange(false) end) end
  if parts.Choices then parts.Choices:GetPropertyChangedSignal("Size"):Connect(updateHeight) end
  arrange(true)
  return function()
    indent = Spec.EXPAND_HITBOX - Spec.CHEVRON_GAP
    for _, hit in pairs({ parts.Button, parts.OpenColor, parts.Background }) do
      hit.Position = UDim2.fromOffset(Spec.EXPAND_HITBOX, 0)
      hit.Size = UDim2.new(1, -Spec.EXPAND_HITBOX, 1, 0)
    end
    arrange(true)
  end
end

-- axis correction
local function axisCorrection(scale, offset, viewport, size, anchor, visible)
  local start = scale * viewport + offset - size * anchor
  local minimum, maximum = 0, math.max(0, viewport - size)
  if visible then
    local reachable = math.min(visible, size, viewport)
    minimum, maximum = reachable - size, viewport - reachable
  end
  return math.clamp(start, minimum, maximum) - start
end

-- layout / bounds
function Layout.bounds(position, viewport, width, height, anchor, visible)
  if viewport.X <= 0 or viewport.Y <= 0 then return end
  local dx = axisCorrection(position.X.Scale, position.X.Offset, viewport.X, width, anchor and anchor.X or 0, visible)
  local dy = axisCorrection(position.Y.Scale, position.Y.Offset, viewport.Y, height, anchor and anchor.Y or 0, visible)
  if dx ~= 0 or dy ~= 0 then return position + UDim2.fromOffset(dx, dy) end
end

return Layout
