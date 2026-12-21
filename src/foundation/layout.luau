--!optimize 2
local Spec = require(script.Parent.spec)
local Layout = {}
Layout.MinColumn = 170

function Layout.width(object)
  local scale = 1
  local parent = object.Parent
  while parent and not parent:IsA("ScreenGui") do
    local factor = parent:FindFirstChildOfClass("UIScale")
    if factor and factor.Scale and factor.Scale > 0 then scale *= factor.Scale end
    parent = parent.Parent
  end
  return object.AbsoluteSize.X / scale
end

function Layout.span(count, width, gap, pad)
  return count * width + math.max(0, count - 1) * gap + 2 * pad
end

function Layout.column(count)
  return 1/count, -Spec.CARD_GAP * (count - 1)/count
end

-- A largura do texto é o espaço restante após reservar controle e margens.
function Layout.labels(title, description, width, fraction)
  local inset = 2 * Spec.INSET + Spec.CARD_GAP + (width or 0)
  local scale = 1 - (fraction or 0)
  title.TextTruncate = Enum.TextTruncate.AtEnd
  title.Size = UDim2.new(scale, -inset, 0, Spec.CARD_TITLE_H)
  if description then description.Size = UDim2.new(scale, -inset, 0, Spec.CARD_DESC_H) end
end

-- Quando o controle não cabe ao lado da legenda, ele passa para a linha de baixo.
function Layout.field(ctx, card, title, description, control, width, fraction)
  local lastWidth
  local function arrange()
    local available = Layout.width(card)
    if lastWidth == available then return end
    lastWidth = available
    local indent = math.max(0, title.Position.X.Offset - Spec.INSET)
    local minimum = width or Spec.CONTROL_H * 3
    local stacked = available > 0 and available < minimum + 3*Spec.INSET + 84 + indent
    local content = Spec.CARD_TITLE_H + (description and Spec.CARD_DESC_H or 0)
    local height = stacked and content + Spec.CONTROL_H + 3*Spec.CARD_GAP or Spec.CARD_H
    local y = stacked and Spec.CARD_GAP or (height - content)/2
    title.Position = UDim2.fromOffset(Spec.INSET + indent, y)
    if description then description.Position = UDim2.fromOffset(Spec.INSET + indent, y + Spec.CARD_TITLE_H) end
    Layout.labels(title, description, indent + (stacked and -Spec.CARD_GAP or width or 0), stacked and 0 or fraction)
    control.AnchorPoint = Vector2.new(1, 0.5)
    control.Position = UDim2.new(1, -Spec.INSET, 0, stacked and height - Spec.CARD_GAP - Spec.CONTROL_H/2 or height/2)
    control.Size = stacked and UDim2.new(1,-2*Spec.INSET,0,Spec.CONTROL_H)
      or UDim2.new(fraction or 0, width or 0, 0, Spec.CONTROL_H)
    card.Size = UDim2.new(card.Size.X.Scale,card.Size.X.Offset,0,height)
  end
  ctx.lifetime:connect(card:GetPropertyChangedSignal("AbsoluteSize"), arrange)
  arrange()
end

function Layout.bounds(position, viewport, width, height)
  local x = position.X.Scale*viewport.X + position.X.Offset
  local y = position.Y.Scale*viewport.Y + position.Y.Offset
  local nx = math.clamp(x, 0, math.max(0, viewport.X-width))
  local ny = math.clamp(y, 0, math.max(0, viewport.Y-height))
  if x ~= nx or y ~= ny then return UDim2.fromOffset(nx, ny) end
end

return Layout
