--!optimize 2
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)

local Layout = {}

function Layout.stack(parent, gap)
  local layout = Instance.new("UIListLayout")
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, gap or Spec.CARD_GAP)
  layout.Parent = parent
  return layout
end

function Layout.padding(parent, horizontal, vertical)
  local padding = Instance.new("UIPadding")
  padding.PaddingLeft = UDim.new(0, horizontal)
  padding.PaddingRight = UDim.new(0, horizontal)
  padding.PaddingTop = UDim.new(0, vertical)
  padding.PaddingBottom = UDim.new(0, vertical)
  padding.Parent = parent
  return padding
end

function Layout.scroll(frame, lifetime, gap, inset)
  frame.AutomaticCanvasSize = Enum.AutomaticSize.None
  frame.CanvasSize = UDim2.new()
  local body = Instance.new("Frame")
  body.Name = "ScrollContent"
  body.BackgroundTransparency = 1
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Size = UDim2.new(1, -(2 * inset + frame.ScrollBarThickness), 0, 0)
  body.Position = UDim2.fromOffset(inset, inset)
  body.Parent = frame
  local layout = Layout.stack(body, gap)
  local function update()
    local height = layout.AbsoluteContentSize and layout.AbsoluteContentSize.Y or 0
    frame.CanvasSize = UDim2.fromOffset(0, math.ceil(height + 2 * inset))
  end
  lifetime:connect(layout:GetPropertyChangedSignal("AbsoluteContentSize"), update)
  update()
  return body
end

function Layout.expander(ctx, parent, name, order, open, flush)
  local inset = flush and 0 or Spec.BRANCH_INSET
  local padding = flush and 0 or Spec.BRANCH_PADDING
  local viewport = Instance.new("Frame")
  viewport.Name = name
  viewport.BackgroundTransparency = 1
  viewport.Size = UDim2.fromScale(1, 0)
  viewport.LayoutOrder = order
  viewport.ClipsDescendants = true
  viewport.Visible = open == true
  viewport.Parent = parent

  local body = Instance.new("Frame")
  body.Name = "ExpandedContent"
  body.BackgroundTransparency = 1
  body.Position = UDim2.fromOffset(inset, padding)
  body.Size = UDim2.new(1, -2 * inset, 0, 0)
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Parent = viewport
  local list = Layout.stack(body)

  local motion = Motion.new(ctx.lifetime, ctx.animations)
  local trigger, chevron
  local opened = open == true

  local function measure()
    local content = list.AbsoluteContentSize
    return (content and content.Y or 0) + 2 * padding
  end

  local function resize(animated)
    local height = opened and measure() or 0
    motion:to(viewport, { Size = UDim2.new(1, 0, 0, height) }, animated and Motion.Duration.Surface or 0, function()
      if not opened then viewport.Visible = false end
    end)
  end

  local function setOpen(show)
    show = show == true
    if opened == show then return end
    opened = show
    if opened then viewport.Visible = true end
    viewport.Interactable = opened
    if chevron then motion:to(chevron, { Rotation = opened and 180 or 0 }) end
    resize(true)
  end

  ctx.lifetime:connect(list:GetPropertyChangedSignal("AbsoluteContentSize"), function()
    if opened then resize(true) end
  end)
  viewport.Interactable = opened
  resize(false)

  local expansion = { Body = body, Viewport = viewport, SetOpen = setOpen }
  function expansion:IsOpen() return opened end
  function expansion:Bind(header, position)
    trigger = Instance.new("TextButton")
    trigger.Name = "Expand"
    trigger.Text = ""
    trigger.BackgroundTransparency = 1
    trigger.Size = UDim2.fromOffset(Spec.HIT, Spec.HIT)
    trigger.Position = position or UDim2.fromOffset(0, 0)
    trigger.ZIndex = 5
    trigger:SetAttribute("FeedbackSurface", "None")
    local icon = Instance.new("Frame")
    icon.AnchorPoint = Vector2.new(0.5, 0.5)
    icon.Position = UDim2.fromScale(0.5, 0.5)
    icon.Size = UDim2.fromOffset(18, 18)
    icon.Rotation = opened and 180 or 0
    icon.BackgroundTransparency = 1
    icon.Parent = trigger
    ctx.assets.createIcon(icon, "exodus.chevron")
    chevron = icon
    trigger.Parent = header
    ctx.lifetime:connect(trigger.Activated, function()
      self.SetOpen(not opened)
    end)
    return trigger
  end
  return expansion
end

return Layout
