--!optimize 2
local Layout = require(script.Parent.layout)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Controls = require(script.Parent.controls)

local Popover = {}

function Popover.open(ctx, anchor: GuiObject, onClose)
  local owner = ctx.dialog or ctx.window
  if owner._dismissPopup then owner._dismissPopup() end
  local host: GuiBase2d = ctx.dialog and ctx.dialog.Holder or ctx.popupGui
  local life = ctx.lifetime:child()
  local motion = Motion.new(life, ctx.animations)
  local root = Instance.new(ctx.animations and "CanvasGroup" or "Frame")
  root.Name = "Choices"
  root.BackgroundColor3 = ctx.theme.DropdownHolder
  root.BorderSizePixel = 0
  root.Visible = false
  root.ZIndex = 5
  Controls.corner(root, ctx.theme.RadiusTable.Card)
  Motion.outline(root, ctx.theme.Outline)
  root.Parent = host
  life:onDestroy(function() root:Destroy() end)

  local scroll = Instance.new("ScrollingFrame")
  scroll.Name = "Options"
  scroll.BackgroundTransparency = 1
  scroll.BorderSizePixel = 0
  scroll.Position = UDim2.fromOffset(2, 2)
  scroll.Size = UDim2.new(1, -4, 1, -4)
  scroll.ScrollBarThickness = Spec.SCROLLBAR
  scroll.ScrollBarImageColor3 = ctx.theme.Scrollbar
  scroll.ScrollingDirection = Enum.ScrollingDirection.Y
  scroll.Parent = root
  local body = Layout.scroll(scroll, life, Spec.CARD_GAP, Spec.BRANCH_PADDING)
  local popup = { Root = root, Body = body, Life = life }
  local count, closed = 0, false

  local function close()
    if closed then return end
    closed = true
    if owner._dismissPopup == close then owner._dismissPopup = nil end
    if onClose then onClose() end
    Motion.reveal(motion, root, false, function() life:destroy() end)
  end
  popup.Close = close
  owner._dismissPopup = close
  life:onDestroy(function()
    if owner._dismissPopup == close then owner._dismissPopup = nil end
  end)

  local function position()
    if closed then return end
    local origin, size = host.AbsolutePosition, host.AbsoluteSize
    local pos, extent = anchor.AbsolutePosition, anchor.AbsoluteSize
    local node = anchor.Parent
    while node and node:IsA("GuiObject") do
      local viewport, viewportSize = node.AbsolutePosition, node.AbsoluteSize
      if not node.Visible or (node:IsA("ScrollingFrame")
        and (pos.Y >= viewport.Y + viewportSize.Y or pos.Y + extent.Y <= viewport.Y)) then
        close()
        return
      end
      node = node.Parent
    end
    local margin, gap = Spec.SAFE_MARGIN, Spec.CARD_GAP
    local x, y = pos.X - origin.X, pos.Y - origin.Y
    local roomBelow, roomAbove = size.Y - y - extent.Y - gap - margin, y - margin - gap
    local desired = math.min(244, count * (Spec.HIT + gap) - gap + 2 * Spec.BRANCH_PADDING + 4)
    local below = roomBelow >= desired or roomBelow >= roomAbove
    local height = math.min(desired, math.max(1, below and roomBelow or roomAbove))
    local width = math.min(math.max(extent.X, 154), math.max(1, size.X - 2 * margin))
    local left = math.clamp(x + extent.X - width, margin, math.max(margin, size.X - width - margin))
    root.Position = UDim2.fromOffset(left, below and (y + extent.Y + gap) or (y - height - gap))
    root.Size = UDim2.fromOffset(width, height)
  end

  function popup:SetCount(nextCount: number)
    if nextCount == 0 then
      close()
      return
    end
    count = nextCount
    position()
    if not closed and not root.Visible then Motion.reveal(motion, root, true) end
  end

  life:connect(anchor:GetPropertyChangedSignal("AbsolutePosition"), position)
  life:connect(anchor:GetPropertyChangedSignal("AbsoluteSize"), position)
  life:connect(host:GetPropertyChangedSignal("AbsoluteSize"), position)
  life:connect(game:GetService("UserInputService").InputBegan, function(event)
    if event.KeyCode == Enum.KeyCode.Escape or event.KeyCode == Enum.KeyCode.ButtonB then
      close()
      return
    end
    local kind = event.UserInputType
    if kind ~= Enum.UserInputType.MouseButton1 and kind ~= Enum.UserInputType.Touch then return end
    local function contains(object)
      local pos, extent = object.AbsolutePosition, object.AbsoluteSize
      return event.Position.X >= pos.X and event.Position.X <= pos.X + extent.X
        and event.Position.Y >= pos.Y and event.Position.Y <= pos.Y + extent.Y
    end
    if not contains(anchor) and not contains(root) then close() end
  end)
  return popup
end

return Popover
