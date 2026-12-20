--!optimize 2
-- Overlay da ExodusUi: Notify (toast) + Dialog (modal).
-- Overlays compartilham o Gui da library; cada popup tem lifetime proprio.

local Theme = require(script.Parent.Parent.theme.theme)
local Env = require(script.Parent.Parent.core.env)
local Assets = require(script.Parent.Parent.theme.assets)

local Lifetime = require(script.Parent.Parent.core.lifetime)
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)

local Overlay = {}
local activeDialog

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

local function getOverlayGui(lifetime)
  if overlayGui and overlayGui.Parent then
    return overlayGui
  end
  local parent = Env.parentGui()
  if not parent then
    return nil
  end
  local gui = Instance.new("ScreenGui")
  gui.Name = "ExodusUiOverlay"
  gui.ResetOnSpawn = false
  gui.IgnoreGuiInset = true
  gui.DisplayOrder = 100
  gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
  if not pcall(function() gui.Parent = parent end) then
    gui.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
  end
  overlayGui = gui
  if lifetime then
    lifetime:onDestroy(function()
      if overlayGui == gui then
        overlayGui = nil
      end
      pcall(function()
        gui:Destroy()
      end)
    end)
  end
  return gui
end

local roots = {}

local function getNotifyRoot(lifetime, channel)
  local notifyRoot = roots[channel]
  local gui = getOverlayGui(lifetime)
  if not gui then
    return nil
  end
  if notifyRoot and notifyRoot.Parent then
    return notifyRoot
  end
  local root = Instance.new("Frame")
  root.Name = "Notifications"
  root.BackgroundTransparency = 1
  root.BorderSizePixel = 0
  root.AnchorPoint = Vector2.new(1, 1)
  root.Position = UDim2.new(1, -16, 1, -16)
  root.Size = UDim2.fromOffset(320, 0)
  root.AutomaticSize = Enum.AutomaticSize.Y
  root.Parent = gui
  local layout = Instance.new("UIListLayout")
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.VerticalAlignment = Enum.VerticalAlignment.Bottom
  layout.Padding = UDim.new(0, 8)
  layout.Parent = root
  if channel == "toast" then
    root.Name = "Toasts"
    root.AnchorPoint = Vector2.new(.5,1)
    root.Position = UDim2.new(.5,0,1,-16)
  end
  roots[channel] = root
  return root
end

function Overlay.notify(lifetime, config, font)
  config = config or {}
  local root = getNotifyRoot(lifetime,config.Channel == "toast" and "toast" or "corner")
  if not root then
    return nil
  end
  local theme = Theme.current
  local title = config.Title or "ExodusUi"
  local content = config.Content or ""
  local duration = tonumber(config.Duration) or 5
  local card = Instance.new(config.Animations == false and "Frame" or "CanvasGroup")
  card.Name = "Notification"
  card.BackgroundColor3 = theme.Notification
  card.BackgroundTransparency = theme.TransparencyTable.Notification or 0.2
  card.BorderSizePixel = 0
  card.Size = UDim2.new(1, 0, 0, 64)
  card.AutomaticSize = Enum.AutomaticSize.Y
  card.Parent = root
  lifetime = own(lifetime, card, font)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Notification or 14)
  corner.Parent = card
  local stroke = Instance.new("UIStroke")
  stroke.Color = Theme.borderColor(theme.Notification)
  stroke.Thickness = 1
  stroke.Transparency = 0.46
  stroke.Parent = card
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = title
  titleLabel.TextColor3 = config.TitleColor or config.TextColor or theme.NotificationTitle
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = 13
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.Position = UDim2.fromOffset(12, 8)
  titleLabel.Size = UDim2.new(1, -24, 0, 18)
  titleLabel.Parent = card
  local contentLabel = Instance.new("TextLabel")
  contentLabel.Name = "Content"
  contentLabel.BackgroundTransparency = 1
  contentLabel.Text = content
  contentLabel.TextColor3 = config.ContentColor or config.TextColor or theme.NotificationText
  contentLabel.TextTransparency = theme.TransparencyTable.BodyText
  contentLabel.Font = Enum.Font.Gotham
  contentLabel.TextSize = 12
  contentLabel.TextXAlignment = Enum.TextXAlignment.Left
  contentLabel.TextYAlignment = Enum.TextYAlignment.Top
  contentLabel.TextWrapped = true
  contentLabel.Position = UDim2.fromOffset(12, 28)
  contentLabel.Size = UDim2.new(1, -24, 0, 28)
  contentLabel.AutomaticSize = Enum.AutomaticSize.Y
  contentLabel.Parent = card
  if config.Icon then
    local iconHolder = Instance.new("Frame")
    iconHolder.Name = "IconHolder"
    iconHolder.BackgroundTransparency = 1
    iconHolder.Size = UDim2.fromOffset(18, 18)
    iconHolder.Position = UDim2.fromOffset(12, 8)
    iconHolder.Parent = card
    titleLabel.Position = UDim2.fromOffset(36, 8)
    titleLabel.Size = UDim2.new(1, -48, 0, 18)
    contentLabel.Position = UDim2.fromOffset(36, 28)
    contentLabel.Size = UDim2.new(1, -48, 0, 28)
    pcall(function()
      local Assets = require(script.Parent.Parent.theme.assets)
      Assets.createIcon(iconHolder, config.Icon)
    end)
  end
  local destroyed = false
  local motion = Motion.new(lifetime,config.Animations)
  card.Visible = false
  Motion.reveal(motion, card, true)
  local function close()
    if destroyed then
      return
    end
    destroyed = true
    card.Interactable = false
    if card:IsA("CanvasGroup") then motion:to(card, { GroupTransparency = 1 }, Motion.Duration.Surface) end
    motion:to(card:FindFirstChild("Reveal"), { Scale = 0.96 }, Motion.Duration.Surface, function() lifetime:destroy() end)
  end
  Theme.blur(card,lifetime)
  stroke.Color = Color3.new(1,1,1)
  local gradient = Instance.new("UIGradient")
  gradient.Color = ColorSequence.new(theme.Outline, Theme.borderColor(theme.Notification, true))
  gradient.Rotation = 20
  gradient.Parent = stroke
  titleLabel.Size = UDim2.new(1,config.Icon and -74 or -50,0,18)
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  local dismiss = Instance.new("TextButton")
  dismiss.Name = "Dismiss"
  dismiss.BackgroundTransparency = 1
  dismiss.Text = "×"
  dismiss.TextSize = 20
  dismiss.TextColor3 = Spec.textColor(dismiss, theme.Text)
  dismiss.Size = UDim2.fromOffset(28,28)
  dismiss.Position = UDim2.new(1,-32,0,3)
  dismiss.Parent = card
  -- Sem contorno: o "x" e so o glifo, o contorno ficaria uma caixa
  -- em volta dele.
  dismiss:SetAttribute("FeedbackSurface", "None")
  Motion.feedback(dismiss,motion,theme)
  lifetime:connect(dismiss.Activated,close)
  if duration and duration > 0 then
    local line = Instance.new("Frame")
    line.Name = "Duration"
    line.BorderSizePixel = 0
    line.BackgroundColor3 = theme.ActiveIndicator
    line.Position = UDim2.new(0,12,1,-5)
    line.Size = UDim2.new(1,-24,0,2)
    line.Parent = card
    if motion.Enabled then motion:to(line, { Size = UDim2.fromOffset(0, 2) }, duration, nil, Enum.EasingStyle.Linear) end
    local ok = pcall(function()
      lifetime:delay(duration, close)
    end)
    if not ok and lifetime then
      lifetime:onDestroy(close)
    end
  end
  local notification = { Close = close, Instance = card }
  function notification:SetTextColor(color, role) Spec.setTextColor(card, color, role) end
  function notification:SetTitle(text) Motion.text(motion, titleLabel, text or "", 0) end
  function notification:SetText(text) Motion.text(motion, contentLabel, text or "", theme.TransparencyTable.BodyText) end
  return notification
end

-- Dialog modal. Buttons = { { Title, Callback } }.
function Overlay.dialog(lifetime, config, owner, font, animations)
  config = config or {}
  local gui = getOverlayGui(owner or lifetime)
  if not gui then
    return nil
  end
  local theme = Theme.current
  local parentDialog = config._ParentDialog
  if parentDialog then
    if parentDialog ~= activeDialog then return nil end
    parentDialog.Holder.Interactable = false
  else
    while activeDialog do activeDialog:Close(true) end
  end
  local width = math.clamp(tonumber(config.Width) or 360, 280, 800)
  local height = math.clamp(tonumber(config.Height) or (config.Build and 400 or 180), 160, 800)
  local holder = Instance.new("Frame")
  holder.Name = "DialogHolder"
  holder.BackgroundColor3 = theme.DialogHolder
  holder.BackgroundTransparency = theme.TransparencyTable.DialogHolder or 0.35
  holder.BorderSizePixel = 0
  holder.Size = UDim2.fromScale(1, 1)
  holder.Active = true
  holder.ZIndex = parentDialog and parentDialog.Holder.ZIndex + 1 or 20
  holder.Parent = gui
  lifetime = own(lifetime, holder, font)
  local outside = Instance.new("TextButton")
  outside.Name = "Backdrop"
  outside.Text = ""
  outside.BackgroundTransparency = 1
  outside.Size = UDim2.fromScale(1,1)
  outside.Selectable = false
  outside.Parent = holder
  local box = Instance.new(animations == false and "Frame" or "CanvasGroup")
  box.Active = true
  box.ZIndex = 2
  box.Name = "Dialog"
  box.BackgroundColor3 = theme.Dialog
  box.BackgroundTransparency = theme.TransparencyTable.Dialog or 0.02
  box.BorderSizePixel = 0
  box.AnchorPoint = Vector2.new(0.5, 0.5)
  box.Position = UDim2.fromScale(0.5, 0.5)
  box.Size = UDim2.fromOffset(width, height)
  box.Parent = holder
  local motion = Motion.new(lifetime, animations)
  lifetime:connect(box.DescendantAdded, function(object) Motion.feedback(object, motion, theme) end)
  if box:IsA("CanvasGroup") then
    box.GroupTransparency = 1
    motion:to(box, { GroupTransparency = 0 }, Motion.Duration.Surface)
  end
  local scale = Instance.new("UIScale")
  scale.Parent = box
  local function fit()
    local size = gui.AbsoluteSize
    local goal = math.clamp(math.min((size.X-20)/width,(size.Y-20)/height),.1,1)
    if scale.Scale == 1 then scale.Scale = goal * 0.96 end
    motion:to(scale,{Scale=goal})
  end
  fit()
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
  holder.BackgroundTransparency = 1
  motion:to(holder,{BackgroundTransparency=theme.TransparencyTable.DialogHolder})
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Card or 10)
  corner.Parent = box
  Motion.outline(box, theme.Outline)
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = config.Title or "Dialog"
  titleLabel.TextColor3 = config.TitleColor or config.TextColor or theme.Text
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = 15
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  titleLabel.Position = UDim2.fromOffset(16, 12)
  titleLabel.Size = UDim2.new(1, -32, 0, 22)
  titleLabel.Parent = box
  local contentLabel = Instance.new("TextLabel")
  contentLabel.Name = "Content"
  contentLabel.BackgroundTransparency = 1
  contentLabel.Text = config.Content or ""
  contentLabel.TextColor3 = config.ContentColor or config.TextColor or theme.TextMuted
  contentLabel.TextTransparency = theme.TransparencyTable.BodyText
  contentLabel.Font = Enum.Font.Gotham
  contentLabel.TextSize = 12
  contentLabel.TextXAlignment = Enum.TextXAlignment.Left
  contentLabel.TextYAlignment = Enum.TextYAlignment.Top
  contentLabel.TextWrapped = true
  contentLabel.Position = UDim2.fromOffset(16, 42)
  contentLabel.Size = UDim2.new(1, -32, 0, 80)
  contentLabel.Parent = box
  local buttons = config.Buttons or { { Title = "OK" } }
  local destroyed = false
  local dialog = { Instance = box, Holder = holder, _lifetime = lifetime }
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
    if immediate then lifetime:destroy() return end
    if destroyed then return end
    destroyed = true
    box.Interactable = false
    if box:IsA("CanvasGroup") then motion:to(box, { GroupTransparency = 1 }, Motion.Duration.Surface) end
    motion:to(scale, { Scale = scale.Scale * 0.96 }, Motion.Duration.Surface)
    motion:to(holder, { BackgroundTransparency = 1 }, Motion.Duration.Surface, function() lifetime:destroy() end)
  end
  lifetime:connect(outside.Activated,function() dialog:Close() end)
  lifetime:connect(input.InputBegan,function(key)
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
    body.Position = UDim2.fromOffset(12, 42)
    body.Size = UDim2.new(1, -24, 1, -94)
    body.Parent = box
    local layout = Instance.new("UIListLayout")
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Padding = UDim.new(0, Spec.CARD_GAP)
    layout.Parent = body
    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 4)
    padding.PaddingRight = UDim.new(0, 8)
    padding.PaddingTop = UDim.new(0, 2)
    padding.PaddingBottom = UDim.new(0, 4)
    padding.Parent = body
    contentLabel.Parent = body
    contentLabel.LayoutOrder = -1
    contentLabel.Size = UDim2.new(1, 0, 0, 16)
    contentLabel.AutomaticSize = Enum.AutomaticSize.Y
    contentLabel.Visible = contentLabel.Text ~= ""
    dialog.Body = body
  end

  local actions = Instance.new("ScrollingFrame")
  actions.Name = "Actions"
  actions.BackgroundTransparency = 1
  actions.BorderSizePixel = 0
  actions.ScrollingDirection = Enum.ScrollingDirection.X
  actions.AutomaticCanvasSize = Enum.AutomaticSize.X
  actions.CanvasSize = UDim2.new()
  actions.ScrollBarThickness = 3
  actions.ScrollBarImageColor3 = theme.Scrollbar
  actions.Position = UDim2.new(0, 12, 1, -46)
  actions.Size = UDim2.new(1, -24, 0, 38)
  actions.Parent = box
  local list = Instance.new("UIListLayout")
  list.FillDirection = Enum.FillDirection.Horizontal
  list.SortOrder = Enum.SortOrder.LayoutOrder
  list.Padding = UDim.new(0, 8)
  list.Parent = actions
  -- Largura do botao do rodape: so icone fica quadrado e pequeno
  -- (36); com texto fica como hoje (110). O total decide o
  -- alinhamento da faixa de acoes.
  local function dialogButtonWidth(buttonConfig)
    local iconOnly = type(buttonConfig.Icon) == "string" and buttonConfig.Icon ~= ""
      and (type(buttonConfig.Title) ~= "string" or buttonConfig.Title == "")
    return iconOnly and 36 or 110
  end
  local function totalButtonsWidth(list)
    local total = 0
    for index, item in ipairs(list) do
      total += dialogButtonWidth(item) + (index > 1 and 8 or 0)
    end
    return total
  end
  if #buttons == 0 then buttons = { { Title = "OK" } } end
  if totalButtonsWidth(buttons) <= width-24 then list.HorizontalAlignment = Enum.HorizontalAlignment.Right end
  local count = 0
  local totalWidth = 0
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
    if destroyed then return nil end
    count += 1
    -- Icon (opcional): nome de asset registrado. So icone fica
    -- quadrado e pequeno; icone + texto fica com o icone ao lado do
    -- texto; so texto fica exatamente como hoje.
    local hasIcon = type(buttonConfig.Icon) == "string" and buttonConfig.Icon ~= ""
    local hasText = type(buttonConfig.Title) == "string" and buttonConfig.Title ~= ""
    local iconOnly = hasIcon and not hasText
    local buttonWidth = iconOnly and 36 or 110
    totalWidth += buttonWidth + (count > 1 and 8 or 0)
    local button = Instance.new("TextButton")
    button.Name = "Button"
    local style = buttonConfig.Style or (count == 1 and "primary" or "secondary")
    button.BackgroundColor3 = style == "danger" and theme.CloseButton
      or (style == "primary" and theme.DialogButtonPrimary or theme.DialogButton)
    button.BorderSizePixel = 0
    button.LayoutOrder = count
    button.Text = hasText and buttonConfig.Title or (hasIcon and "" or "OK")
    button.TextColor3 = buttonConfig.TextColor or config.TextColor or theme.Text
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 13
    button.Size = UDim2.fromOffset(buttonWidth, 32)
    local radius = Instance.new("UICorner")
    radius.CornerRadius = UDim.new(0, theme.RadiusTable.Control)
    radius.Parent = button
    Motion.outline(button, theme.Outline)
    if hasIcon then
      local holder = Instance.new("Frame")
      holder.Name = "Icon"
      holder.BackgroundTransparency = 1
      holder.Size = UDim2.fromOffset(18, 18)
      if iconOnly then
        holder.AnchorPoint = Vector2.new(0.5, 0.5)
        holder.Position = UDim2.fromScale(0.5, 0.5)
      else
        holder.AnchorPoint = Vector2.new(0, 0.5)
        holder.Position = UDim2.new(0, 10, 0.5, 0)
      end
      holder.Parent = button
      Assets.createIcon(holder, buttonConfig.Icon)
      if not iconOnly then
        local textPadding = Instance.new("UIPadding")
        textPadding.PaddingLeft = UDim.new(0, 32)
        textPadding.Parent = button
      end
    end
    button.Parent = actions
    if buttonConfig.TextColor then Spec.setTextColor(button, buttonConfig.TextColor) end
    if count == 1 and (previous or input.GamepadEnabled) then service.SelectedObject = button end
    if totalWidth > width-24 then list.HorizontalAlignment = Enum.HorizontalAlignment.Left end
    lifetime:connect(button.Activated, function()
      if activeDialog ~= dialog or destroyed then return end
      if buttonConfig.Validate and not buttonConfig.Validate() then return end
      if not buttonConfig.KeepOpen then dialog:Close() end
      if type(buttonConfig.Callback) == "function" then pcall(buttonConfig.Callback, dialog) end
    end)
    return button
  end
  for _, buttonConfig in ipairs(buttons) do dialog:AddButton(buttonConfig) end
  if lifetime then
    lifetime:onDestroy(function()
      dialog:Close()
    end)
  end
  return dialog
end

function Overlay.busy() return activeDialog ~= nil end
function Overlay.canInteract(dialog) return activeDialog == dialog end

return Overlay
