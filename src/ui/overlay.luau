--!strict
--!optimize 2
-- [[ overlay ]]

local Pointer = require(script.Parent.Parent.core.pointer)
local Theme = require(script.Parent.Parent.theme.theme)
local Env = require(script.Parent.Parent.core.env)
local Assets = require(script.Parent.Parent.theme.assets)
local Lifetime = require(script.Parent.Parent.core.lifetime)
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)
local Layout = require(script.Parent.Parent.foundation.layout)
local Overlay = {}
local activeDialog

-- own
local function own(parent, root, font)
  local lifetime = parent and parent:child() or Lifetime.new()
  lifetime:connect(root.Destroying, function() lifetime:destroy() end)
  lifetime:onDestroy(function() root:Destroy() end)
  lifetime:connect(root.DescendantAdded, function(object)
    Spec.applyTextRole(object, font)
    Spec.refreshTextColor(object)
  end)
  return lifetime
end
local overlayGui = nil

-- get overlay gui
local function getOverlayGui(lifetime)
  if overlayGui and overlayGui.Parent then return overlayGui end
  local parent = Env.parentGui()
  if not parent then return nil end
  local gui = Instance.new("ScreenGui")
  gui.Name = "ExodusUiOverlay"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 100
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  if not pcall(function() gui.Parent = parent end) then gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end
  overlayGui = gui
  if lifetime then lifetime:onDestroy(function()
    if overlayGui == gui then overlayGui = nil end
    pcall(function() gui:Destroy() end)
  end) end
  return gui
end
local roots = {}

-- get notify root
local function getNotifyRoot(lifetime, channel)
  local notifyRoot = roots[channel]
  local gui = getOverlayGui(lifetime)
  if not gui then return nil end
  if notifyRoot and notifyRoot.Parent then return notifyRoot end
  local root = Instance.new("Frame")
  root.Name = "Notifications"
  root.BackgroundTransparency = 1
  root.BorderSizePixel = 0
  root.AnchorPoint = Vector2.new(1, 1)
  root.Position = UDim2.new(1, -Spec.NOTIFY_MARGIN, 1, -Spec.NOTIFY_MARGIN)
  local preferred = channel == "corner" and Spec.TOAST_W or Spec.NOTIFY_W
  root.Size = UDim2.fromOffset(preferred, 0)
  root.AutomaticSize = Enum.AutomaticSize.Y
  root.Parent = gui
  local layout = Instance.new("UIListLayout")
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
  layout.Padding = UDim.new(0, Spec.NOTIFY_GAP)
  layout.Parent = root
  local function resize()
    local available = gui.AbsoluteSize.X
    if available > 0 then
      local max = channel == "banner" and Spec.PANEL_W or preferred
      local margin = channel == "bubble" and 12 or Spec.NOTIFY_MARGIN
      root.Size = UDim2.fromOffset(math.max(1, math.min(max, available - 2 * margin)), 0)
    end
  end
  resize()
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), resize)
  if channel == "bubble" then
    root.Name = "Bubbles"
    root.AnchorPoint = Vector2.new(0.5, 1)
    root.Position = UDim2.new(0.5, 0, 1, -24)
    layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
  elseif channel == "banner" then
    root.Name = "Banners"
    root.AnchorPoint = Vector2.new(0.5, 0)
    root.Position = UDim2.new(0.5, 0, 0, Spec.NOTIFY_MARGIN)
    layout.VerticalAlignment = Enum.VerticalAlignment.Top
  elseif channel == "left" then
    root.Name = "LeftNotifications"
    root.AnchorPoint = Vector2.new(0, 1)
    root.Position = UDim2.new(0, Spec.NOTIFY_MARGIN, 1, -Spec.NOTIFY_MARGIN)
  end
  roots[channel] = root
  return root
end
local function bubble(parent, root, config, font)
  local theme = Theme.current
  local card = Instance.new("TextButton")
  card.Name = "Bubble"
  card.Text = ""
  card.AutoButtonColor = false
  card.BackgroundColor3 = theme.Panel
  card.BackgroundTransparency = theme.TransparencyTable.Notification or 0.2
  card.BorderSizePixel = 0
  card.Visible = false
  card.Parent = root
  local life = own(parent, card, font)
  local motion = Motion.new(life, config.Animations)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, 8)
  corner.Parent = card
  Motion.outline(card, true)
  Motion.bindScreen(card, root.Parent, life)
  Theme.blur(card, life)
  local inset = config.Icon and Spec.ICON + Spec.CARD_GAP or 0
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Position = UDim2.new(0, 10, 0.5, -Spec.ICON / 2)
    holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    holder.Parent = card
    Assets.createIcon(holder, config.Icon)
  end
  local scroll = Instance.new("ScrollingFrame")
  scroll.Name = "Body"
  scroll.Position = UDim2.fromOffset(10 + inset, 6)
  scroll.Size = UDim2.new(1, -20 - inset, 1, -12)
  scroll.BackgroundTransparency = 1
  scroll.BorderSizePixel = 0
  scroll.CanvasSize = UDim2.fromOffset(0, 0)
  scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
  scroll.ScrollingDirection = Enum.ScrollingDirection.Y
  scroll.ScrollBarThickness = 0
  scroll.Active = false
  scroll.ClipsDescendants = true
  scroll.Parent = card
  local label = Instance.new("TextLabel")
  label.Name = "Content"
  label.BackgroundTransparency = 1
  label.Font = Enum.Font.GothamMedium
  label.TextSize = 11
  label.TextWrapped = true
  label.TextXAlignment = Enum.TextXAlignment.Center
  label.TextYAlignment = Enum.TextYAlignment.Center
  label.Size = UDim2.new(1, 0, 0, 0)
  label.AutomaticSize = Enum.AutomaticSize.Y
  local tint = ({ success = theme.Success, warning = theme.Warning, error = theme.Error, info = theme.Accent })[config.Type]
  label.TextColor3 = config.TextColor or config.ContentColor or config.TitleColor or tint or theme.NotificationText
  label.Parent = scroll
  local title, body = config.Title or "", config.Content or ""
  local heading
  if config.Stacked then
    heading = label:Clone()
    heading.Name, heading.Font, heading.TextSize = "Title", Enum.Font.GothamBold, 11
    heading.TextColor3 = config.TitleColor or theme.NotificationTitle
    heading.Parent = scroll
    label.TextSize = 10
  end
  local service = game:GetService("TextService")
  local function refresh()
    label.Text = heading and body or title .. (title ~= "" and body ~= "" and " · " or "") .. body
    if heading then heading.Text = title end
    local maxWidth = math.max(1, math.min(280, root.Size.X.Offset))
    local limit = math.max(1, maxWidth - 20 - inset)
    local function measure(item, width)
      local face = item.Font == Enum.Font.Unknown and Enum.Font.GothamMedium or item.Font
      return service and service:GetTextSize(item.Text, item.TextSize, face, Vector2.new(width, 100000)) or Vector2.new(width, 12)
    end
    local textWidth = measure(label, limit).X
    if heading then textWidth = math.max(textWidth, measure(heading, limit).X) end
    local width = math.min(maxWidth, math.max(80, math.ceil(textWidth) + 22 + inset))
    local bounds = measure(label, math.max(1, width - 20 - inset))
    local height = math.ceil(bounds.Y)
    if heading then
      local titleHeight = title ~= "" and math.ceil(measure(heading, math.max(1, width - 20 - inset)).Y) or 0
      heading.Visible = title ~= ""
      label.Visible = body ~= ""
      local gap = title ~= "" and body ~= "" and 2 or 0
      label.Position = UDim2.fromOffset(0, titleHeight + gap)
      height = titleHeight + gap + (body ~= "" and height or 0)
    end
    card.Size = UDim2.fromOffset(width, math.min(math.max(26, height + 14), math.max(26, root.Parent.AbsoluteSize.Y - 48)))
  end
  refresh()
  life:connect(root:GetPropertyChangedSignal("Size"), refresh)
  life:connect(root.Parent:GetPropertyChangedSignal("AbsoluteSize"), refresh)
  local closed = false
  local function close()
    if closed or life._destroyed then return end
    closed = true
    Motion.reveal(motion, card, false, function() life:destroy() end)
  end
  Pointer.activate(life, card, function()
    if closed then return end
    close()
    if type(config.Callback) == "function" then config.Callback() end
  end)
  Motion.reveal(motion, card, true, nil, Motion.Curve.Responsive)
  local duration = tonumber(config.Duration) or 5
  if duration > 0 then life:delay(duration, close) end
  local note = { Close = close, Instance = card }
  function note:SetText(text)
    body = text or ""
    refresh()
  end
  function note:SetTitle(text)
    title = text or ""
    refresh()
  end
  function note:SetTextColor(color) label.TextColor3 = color end
  return note
end

-- overlay / notify
function Overlay.notify(lifetime, config, font)
  config = config or {}
  local channel = config.Channel or "corner"
  if not table.find({ "corner", "toast", "bubble", "banner", "left" }, channel) then channel = "corner" end
  if channel == "toast" then channel = "corner" end
  local root = getNotifyRoot(lifetime, channel)
  if not root then return nil end
  if channel == "bubble" then return bubble(lifetime, root, config, font) end
  local theme = Theme.current
  local title = config.Title or "ExodusUi"
  local content = config.Content or ""
  local duration = tonumber(config.Duration) or 5
  local card = Instance.new("Frame")
  card.Name = "Notification"
  card.BackgroundColor3 = theme.Notification
  card.BackgroundTransparency = theme.TransparencyTable.Notification or 0.2
  card.BorderSizePixel = 0
  card.Size = UDim2.new(1, 0, 0, Spec.NOTIFY_CARD_H)
  card.AutomaticSize = Enum.AutomaticSize.Y
  card.Parent = root
  lifetime = own(lifetime, card, font)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Notification or Spec.RADIUS.panel)
  corner.Parent = card
  Motion.outline(card, true)
  Motion.bindScreen(card, root.Parent, lifetime)
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = title
  titleLabel.TextColor3 = config.TitleColor or config.TextColor or theme.NotificationTitle
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = Spec.TEXT.control
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.Position = UDim2.fromOffset(Spec.INSET, Spec.NOTIFY_TITLE_Y)
  titleLabel.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.CARD_TITLE_H)
  titleLabel.Parent = card
  local contentLabel = Instance.new("TextLabel")
  contentLabel.Name = "Content"
  contentLabel.BackgroundTransparency = 1
  contentLabel.Text = content
  contentLabel.TextColor3 = config.ContentColor or config.TextColor or theme.NotificationText
  contentLabel.TextTransparency = theme.TransparencyTable.BodyText
  contentLabel.Font = Enum.Font.Gotham
  contentLabel.TextSize = Spec.TEXT.body
  contentLabel.TextXAlignment = Enum.TextXAlignment.Left
  contentLabel.TextYAlignment = Enum.TextYAlignment.Top
  contentLabel.TextWrapped = true
  contentLabel.Position = UDim2.fromOffset(Spec.INSET, Spec.NOTIFY_CONTENT_Y)
  contentLabel.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.NOTIFY_CONTENT_H)
  contentLabel.AutomaticSize = Enum.AutomaticSize.Y
  contentLabel.Parent = card
  if config.Icon then
    local iconHolder = Instance.new("Frame")
    iconHolder.Name = "IconHolder"
    iconHolder.BackgroundTransparency = 1
    iconHolder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
    iconHolder.Position = UDim2.fromOffset(Spec.INSET, Spec.NOTIFY_TITLE_Y)
    iconHolder.Parent = card
    titleLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.ICON + Spec.CARD_GAP, Spec.NOTIFY_TITLE_Y)
    titleLabel.Size = UDim2.new(1, -(2 * Spec.INSET + Spec.ICON + Spec.CARD_GAP), 0, Spec.CARD_TITLE_H)
    contentLabel.Position = UDim2.fromOffset(Spec.INSET + Spec.ICON + Spec.CARD_GAP, Spec.NOTIFY_CONTENT_Y)
    contentLabel.Size = UDim2.new(1, -(2 * Spec.INSET + Spec.ICON + Spec.CARD_GAP), 0, Spec.NOTIFY_CONTENT_H)
    Assets.createIcon(iconHolder, config.Icon)
  end
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  local destroyed = false
  local motion = Motion.new(lifetime, config.Animations)
  card.Visible = false
  Motion.reveal(motion, card, true)

  -- notification dismissal
  local function close()
    if destroyed then return end
    destroyed = true
    Motion.reveal(motion, card, false, function() lifetime:destroy() end)
  end
  Theme.blur(card, lifetime)
  local tint = ({ success = theme.Success, warning = theme.Warning, error = theme.Error, info = theme.Accent })[config.Type]
  if tint and not config.TitleColor and not config.TextColor then titleLabel.TextColor3 = tint end
  titleLabel.Size = UDim2.new(
    1,
    config.Icon and -(Spec.INSET + Spec.ICON + Spec.CARD_GAP + Spec.NOTIFY_TITLE_RIGHT) or -(Spec.INSET + Spec.NOTIFY_TITLE_RIGHT),
    0,
    Spec.CARD_TITLE_H
  )
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  local dismiss = Instance.new("TextButton")
  dismiss.Name = "Dismiss"
  dismiss.BackgroundTransparency = 1
  dismiss.Text = ""
  Assets.createIcon(dismiss, "exodus.close")
  dismiss.Size = UDim2.fromOffset(Spec.CONTROL_H, Spec.CONTROL_H)
  dismiss.Position = UDim2.new(1, -Spec.NOTIFY_DISMISS_X, 0, Spec.NOTIFY_DISMISS_Y)
  dismiss.Parent = card
  dismiss:SetAttribute("FeedbackSurface", "None")
  Motion.feedback(dismiss, motion, theme)
  Pointer.activate(lifetime, dismiss, close)
  if duration and duration > 0 then
    local line = Instance.new("Frame")
    line.Name = "Duration"
    line.BorderSizePixel = 0
    line.BackgroundColor3 = theme.ActiveIndicator
    line.Position = UDim2.new(0, Spec.INSET, 1, -Spec.NOTIFY_LINE_BOTTOM)
    line.Size = UDim2.new(1, -2 * Spec.INSET, 0, Spec.NOTIFY_LINE_H)
    line.Parent = card
    if motion.Enabled then motion:to(line, { Size = UDim2.fromOffset(0, Spec.NOTIFY_LINE_H) }, duration, nil, Motion.Curve.Linear) end
    local ok = pcall(function() lifetime:delay(duration, close) end)
    if not ok and lifetime then lifetime:onDestroy(close) end
  end

  -- notification api
  local notification = { Close = close, Instance = card }
  function notification:SetTextColor(color, role) Spec.setTextColor(card, color, role) end
  function notification:SetTitle(text) Motion.text(motion, titleLabel, text or "", 0) end
  if type(config.Callback) == "function" then
    local action = Instance.new("TextButton")
    action.Name = "Action"
    action.Text = ""
    action.BackgroundTransparency = 1
    action.Size = UDim2.new(1, -Spec.NOTIFY_DISMISS_X, 1, 0)
    action.Parent = card
    Pointer.activate(lifetime, action, function()
      if destroyed then return end
      close()
      config.Callback()
    end)
  end
  function notification:SetText(text)
    contentLabel.Visible = true
    card.Size = UDim2.new(1, 0, 0, Spec.NOTIFY_CARD_H)
    titleLabel.Position = UDim2.fromOffset(titleLabel.Position.X.Offset, Spec.NOTIFY_TITLE_Y)
    Motion.text(motion, contentLabel, text or "", theme.TransparencyTable.BodyText)
  end
  return notification
end

-- overlay / dialog
function Overlay.dialog(lifetime, config, owner, font, animations)
  config = config or {}
  local gui = getOverlayGui(owner or lifetime)
  if not gui then return nil end
  local theme = Theme.current
  local windowOwner = lifetime
  local parentDialog = config._ParentDialog
  if parentDialog then
    if parentDialog ~= activeDialog then return nil end
    parentDialog.Holder.Interactable = false
  else
    while activeDialog do
      activeDialog:Close(true)
    end
  end
  local width = math.clamp(tonumber(config.Width) or Spec.DIALOG_DEFAULT_W, Spec.DIALOG_MIN_W, Spec.DIALOG_MAX_W)
  local height = math.clamp(tonumber(config.Height) or (config.Build and Spec.DIALOG_BUILD_H or Spec.DIALOG_DEFAULT_H), Spec.DIALOG_MIN_H, Spec.DIALOG_MAX_H)
  local holder = Instance.new("Frame")
  holder.Name = "DialogHolder"
  holder.BackgroundColor3 = theme.DialogHolder
  holder.BackgroundTransparency = theme.TransparencyTable.DialogHolder or 0.35
  holder.BorderSizePixel = 0
  holder.Size = UDim2.fromScale(1, 1)
  holder.Active = true
  holder.ZIndex = parentDialog and parentDialog.Holder.ZIndex + 1 or Spec.LAYER.DialogHolder
  holder.Parent = gui
  lifetime = own(lifetime, holder, font)
  local outside = Instance.new("TextButton")
  outside.Name = "Backdrop"
  outside.Text = ""
  outside.BackgroundTransparency = 1
  outside.Size = UDim2.fromScale(1, 1)
  outside.Selectable = false
  outside.Parent = holder
  local box = Instance.new("Frame")
  box.Active = true
  box.ZIndex = 2
  box.Name = "Dialog"
  box.Visible = false
  box.ClipsDescendants = true
  box.BackgroundColor3 = theme.Dialog
  box.BackgroundTransparency = theme.TransparencyTable.Dialog or 0.02
  box.BorderSizePixel = 0
  box.AnchorPoint = Vector2.new(0.5, 0.5)
  box.Position = UDim2.fromScale(0.5, 0.5)
  box.Size = UDim2.fromOffset(width, height)
  box.Parent = holder
  local motion = Motion.new(lifetime, animations)
  lifetime:connect(box.DescendantAdded, function(object) Motion.feedback(object, motion, theme) end)
  local scale = Instance.new("UIScale")
  scale.Parent = box
  local closing, fitted = false, false

  -- dialog layout
  local function fit()
    if closing then return end
    local size = gui.AbsoluteSize
    local goal = math.clamp(math.min((size.X - Spec.DIALOG_FIT_MARGIN) / width, (size.Y - Spec.DIALOG_FIT_MARGIN) / height), 0.1, 1)
    if not fitted then
      fitted = true
      scale.Scale = goal * Spec.ENTER_SCALE
    end
    motion:to(scale, { Scale = goal }, Motion.Duration.Surface, nil, Motion.Curve.Enter)
  end
  fit()
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
  holder.BackgroundTransparency = 1
  motion:to(holder, { BackgroundTransparency = theme.TransparencyTable.DialogHolder }, Motion.Duration.Surface, nil, Motion.Curve.Enter)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Card or Spec.RADIUS.card)
  corner.Parent = box
  Motion.outline(box, true)
  Motion.bindScreen(box, gui, lifetime)
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = config.Title or "Dialog"
  titleLabel.TextColor3 = config.TitleColor or config.TextColor or theme.Text
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = Spec.TEXT.large
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  titleLabel.Position = UDim2.fromOffset(Spec.DIALOG_PAD, Spec.DIALOG_TITLE_Y)
  titleLabel.Size = UDim2.new(1, -2 * Spec.DIALOG_PAD, 0, Spec.DIALOG_TITLE_H)
  titleLabel.Parent = box
  local contentLabel = Instance.new("TextLabel")
  contentLabel.Name = "Content"
  contentLabel.BackgroundTransparency = 1
  contentLabel.Text = config.Content or ""
  contentLabel.TextColor3 = config.ContentColor or config.TextColor or theme.TextMuted
  contentLabel.TextTransparency = theme.TransparencyTable.BodyText
  contentLabel.Font = Enum.Font.Gotham
  contentLabel.TextSize = Spec.TEXT.body
  contentLabel.TextXAlignment = Enum.TextXAlignment.Left
  contentLabel.TextYAlignment = Enum.TextYAlignment.Top
  contentLabel.TextWrapped = true
  contentLabel.Position = UDim2.fromOffset(Spec.DIALOG_PAD, Spec.DIALOG_CONTENT_Y)
  contentLabel.Size = UDim2.new(1, -2 * Spec.DIALOG_PAD, 0, Spec.DIALOG_CONTENT_H)
  contentLabel.Parent = box
  local buttons = config.Buttons or { { Title = "OK" } }
  if type(buttons) ~= "table" then buttons = { { Title = "OK" } } end
  local destroyed = false

  -- dialog state
  local dialog = { _owner = windowOwner, _parent = parentDialog, Instance = box, Holder = holder, _lifetime = lifetime }
  activeDialog = dialog
  local input = game:GetService("UserInputService")
  local focus = input:GetFocusedTextBox()
  if focus then focus:ReleaseFocus() end
  local service = game:GetService("GuiService")
  local previous = service.SelectedObject
  lifetime:onDestroy(function()
    destroyed = true
    if activeDialog == dialog then
      activeDialog = parentDialog and not parentDialog._lifetime._destroyed and parentDialog or nil
      if parentDialog and not parentDialog._lifetime._destroyed then parentDialog.Holder.Interactable = true end
      service.SelectedObject = previous
    end
  end)
  function dialog:Close(immediate)
    if immediate then
      lifetime:destroy()
      return
    end
    if destroyed then return end
    destroyed = true
    closing = true
    box.Interactable = false
    motion:fade(box, false, Motion.Duration.Surface)
    motion:to(scale, { Scale = scale.Scale * Spec.ENTER_SCALE }, Motion.Duration.Surface, nil, Motion.Curve.Smooth)
    motion:to(holder, { BackgroundTransparency = 1 }, Motion.Duration.Surface, function() lifetime:destroy() end, Motion.Curve.Smooth)
  end
  Pointer.activate(lifetime, outside, function() dialog:Close() end)
  lifetime:connect(input.InputBegan, function(key)
    if dialog == activeDialog and (key.KeyCode == Enum.KeyCode.Escape or key.KeyCode == Enum.KeyCode.ButtonB) then dialog:Close() end
  end)
  if config.Render then
    config.Render(box, lifetime, dialog)
  else
    local body = Instance.new("ScrollingFrame")
    body.Name = "DialogBody"
    body.BackgroundTransparency = 1
    body.BorderSizePixel = 0
    body.AutomaticCanvasSize = Enum.AutomaticSize.Y
    body.CanvasSize = UDim2.new()
    body.ScrollingDirection = Enum.ScrollingDirection.Y
    body.ScrollBarThickness = Spec.SCROLLBAR
    body.ScrollBarImageColor3 = theme.Scrollbar
    body.Position = UDim2.fromOffset(Spec.INSET, Spec.DIALOG_CONTENT_Y)
    body.Size = UDim2.new(1, -2 * Spec.INSET, 1, -Spec.DIALOG_BODY_BOTTOM)
    body.Parent = box
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, Spec.CARD_GAP)
    layout.Parent = body
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, Spec.DIALOG_BODY_PAD_L)
    padding.PaddingRight = UDim.new(0, Spec.DIALOG_BODY_PAD_R)
    padding.PaddingTop = UDim.new(0, Spec.DIALOG_BODY_PAD_T)
    padding.PaddingBottom = UDim.new(0, Spec.DIALOG_BODY_PAD_B)
    padding.Parent = body
    Layout.scrollList(lifetime, body, layout, Spec.DIALOG_BODY_PAD_T + Spec.DIALOG_BODY_PAD_B)
    contentLabel.Parent = body
    contentLabel.LayoutOrder = -1
    contentLabel.Size = UDim2.new(1, 0, 0, Spec.DIALOG_CONTENT_LINE_H)
    contentLabel.AutomaticSize = Enum.AutomaticSize.Y
    contentLabel.Visible = contentLabel.Text ~= ""
    dialog.Body = body
  end
  local actions = Instance.new("ScrollingFrame")
  actions.Name = "Actions"
  actions.BackgroundTransparency = 1
  actions.BorderSizePixel = 0
  actions.ScrollingDirection = Enum.ScrollingDirection.X
  actions.CanvasSize = UDim2.new()
  actions.ScrollBarThickness = 0
  actions.ScrollBarImageColor3 = theme.Scrollbar
  actions.Parent = box
  local edge = Spec.DIALOG_ACTIONS_EDGE
  local viewportWidth = width - 2 * (Spec.INSET - edge)
  local available = viewportWidth - 2 * edge
  local row = Instance.new("Frame")
  row.Name = "ActionContent"
  row.BackgroundTransparency = 1
  row.BorderSizePixel = 0
  row.Position = UDim2.fromOffset(edge, 0)
  row.Parent = actions
  local list = Instance.new("UIListLayout")
  list.FillDirection = Enum.FillDirection.Horizontal
  list.SortOrder = Enum.SortOrder.LayoutOrder
  list.VerticalAlignment = Enum.VerticalAlignment.Center
  list.Padding = UDim.new(0, Spec.DIALOG_ACTIONS_GAP)
  list.Parent = row
  local count, totalWidth = 0, 0

  -- action layout
  local function updateActions()
    local overflow = totalWidth > available
    local height = Spec.DIALOG_ACTIONS_H + (overflow and Spec.SCROLLBAR or 0)
    actions.Position = UDim2.new(0, Spec.INSET - edge, 1, -(height + Spec.DIALOG_ACTIONS_BOTTOM))
    actions.Size = UDim2.new(1, -2 * (Spec.INSET - edge), 0, height)
    actions.CanvasSize = UDim2.fromOffset(math.max(viewportWidth, totalWidth + 2 * edge), 0)
    Pointer.setScrolling(actions, overflow)
    actions.ScrollBarThickness = overflow and Spec.SCROLLBAR or 0
    row.Size = UDim2.fromOffset(math.max(available, totalWidth), Spec.DIALOG_ACTIONS_H)
    list.HorizontalAlignment = overflow and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Right
  end
  if #buttons == 0 then buttons = { { Title = "OK" } } end
  function dialog:SetText(text)
    Motion.text(motion, contentLabel, text or "", theme.TransparencyTable.BodyText)
    contentLabel.Visible = contentLabel.Text ~= ""
  end
  function dialog:SetTitle(text) Motion.text(motion, titleLabel, text or "", 0) end
  function dialog:SetTextColor(color, role) Spec.setTextColor(box, color, role) end
  if config.TextColor then dialog:SetTextColor(config.TextColor) end
  if config.TitleColor then dialog:SetTextColor(config.TitleColor, "Title") end
  if config.ContentColor then dialog:SetTextColor(config.ContentColor, "Content") end
  function dialog:AddButton(buttonConfig)
    if destroyed or type(buttonConfig) ~= "table" then return nil end
    count += 1
    local hasIcon = type(buttonConfig.Icon) == "string" and buttonConfig.Icon ~= ""
    local hasText = type(buttonConfig.Title) == "string" and buttonConfig.Title ~= ""
    local iconOnly = hasIcon and not hasText
    local buttonWidth = iconOnly and Spec.DIALOG_BUTTON_ICON_W or Spec.DIALOG_BUTTON_W
    if hasIcon and hasText then
      buttonWidth += Spec.ICON + Spec.CARD_GAP
    end
    totalWidth += buttonWidth + (count > 1 and Spec.DIALOG_ACTIONS_GAP or 0)
    local button = Instance.new("TextButton")
    button.Name = "Button"
    local style = buttonConfig.Style or (count == 1 and "primary" or "secondary")
    button.BackgroundColor3 = style == "danger" and theme.CloseButton or (style == "primary" and theme.DialogButtonPrimary or theme.DialogButton)
    button.BorderSizePixel = 0
    button.LayoutOrder = count
    button.Text = hasText and buttonConfig.Title or (hasIcon and "" or "OK")
    button.TextColor3 = buttonConfig.TextColor or config.TextColor or Theme.foreground(button.BackgroundColor3)
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Font = Enum.Font.GothamMedium
    button.TextSize = Spec.TEXT.control
    button.Size = UDim2.fromOffset(buttonWidth, Spec.DIALOG_BUTTON_H)
    local radius = Instance.new("UICorner")
    radius.CornerRadius = UDim.new(0, theme.RadiusTable.Control)
    radius.Parent = button
    Motion.outline(button)
    if hasIcon then
      local holder = Instance.new("Frame")
      holder.Name = "Icon"
      holder.BackgroundTransparency = 1
      holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
      if iconOnly then
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.fromScale(0.5, 0.5)
      end
      holder.Parent = button
      Assets.foreground(Assets.createIcon(holder, buttonConfig.Icon), button.TextColor3, style == "primary" or style == "danger")
      if not iconOnly then
        local textPadding = Instance.new("UIPadding")
        Assets.captionIcon(holder, textPadding, Spec.DIALOG_BUTTON_ICON_X, Spec.ICON, Spec.CARD_GAP)
        textPadding.Parent = button
      end
    end
    button.Parent = row
    updateActions()
    if buttonConfig.TextColor then Spec.setTextColor(button, buttonConfig.TextColor) end
    if count == 1 and (previous or input.GamepadEnabled) then service.SelectedObject = button end
    Pointer.activate(lifetime, button, function()
      if activeDialog ~= dialog or destroyed then return end
      if buttonConfig.Validate and not buttonConfig.Validate() then return end
      if not buttonConfig.KeepOpen then dialog:Close() end
      if type(buttonConfig.Callback) == "function" then pcall(buttonConfig.Callback, dialog) end
    end)
    return button
  end
  for _, buttonConfig in ipairs(buttons) do
    dialog:AddButton(buttonConfig)
  end
  if lifetime then lifetime:onDestroy(function() dialog:Close() end) end
  motion:fade(box, true, Motion.Duration.Surface, { easing = Motion.Curve.Enter })
  return dialog
end

-- overlay / confirm
function Overlay.confirm(lifetime, config, owner, font, animations)
  config = config or {}
  local onConfirm = config.OnConfirm
  local onCancel = config.OnCancel
  return Overlay.dialog(lifetime, {
    Title = config.Title or "Confirmar",
    Content = config.Content or "",
    Width = config.Width,
    Height = config.Height,
    Buttons = {
      {
        Title = config.CancelTitle or "Cancelar",
        Style = "secondary",
        Callback = function()
          if type(onCancel) == "function" then pcall(onCancel) end
        end,
      },
      {
        Title = config.ConfirmTitle or "Confirmar",
        Style = config.ConfirmStyle or "danger",
        Callback = function()
          if type(onConfirm) == "function" then pcall(onConfirm) end
        end,
      },
    },
  }, owner, font, animations)
end

-- dialog cleanup
function Overlay.closeDialogs(owner)
  local dialog = activeDialog
  while dialog do
    local parent = dialog._parent
    if dialog._owner == owner then dialog:Close() end
    dialog = parent
  end
end
function Overlay.busy() return activeDialog ~= nil end
function Overlay.canInteract(dialog) return activeDialog == dialog end

return Overlay
