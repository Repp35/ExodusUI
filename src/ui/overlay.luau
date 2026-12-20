--!optimize 2
-- Overlay da ExodusUi: Notify (toast) + Dialog (modal).
-- Overlays compartilham o Gui da library; cada popup tem lifetime proprio.

local Theme = require(script.Parent.Parent.theme.theme)
local Env = require(script.Parent.Parent.core.env)

local Lifetime = require(script.Parent.Parent.core.lifetime)
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)
local Layout = require(script.Parent.layout)
local Controls = require(script.Parent.controls)
local State = require(script.Parent.Parent.foundation.state)

local Overlay = {}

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

function Overlay.new(owner, theme, assets)
  local api = {}
  local activeDialog
  local overlayGui
  local surfaces = {}

  local function track(lifetime, close, window)
    surfaces[lifetime] = { Close = close, Window = window }
    lifetime:onDestroy(function() surfaces[lifetime] = nil end)
  end

  function api.exit(done, window)
    local remaining = 0
    local pending = {}
    for life, surface in pairs(surfaces) do
      if not window or surface.Window == window then
        pending[life] = surface
        remaining += 1
      end
    end
    if remaining == 0 then
      done()
      return
    end
    for life, surface in pairs(pending) do
      life:afterDestroy(function()
        remaining -= 1
        if remaining == 0 then done() end
      end)
      surface.Close()
    end
  end

  function api.finish()
    for life in pairs(table.clone(surfaces)) do life:destroy() end
  end

  local function getOverlayGui()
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
    gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
    gui.DisplayOrder = Spec.LAYER.Notification
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = parent
    overlayGui = gui
    if owner then
      owner:onDestroy(function()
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

  local function getNotifyRoot(channel)
    local notifyRoot = roots[channel]
    local gui = getOverlayGui()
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
    local function fit()
      root.Size = UDim2.fromOffset(math.min(320, math.max(0, gui.AbsoluteSize.X - 32)), 0)
    end
    owner:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)
    fit()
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

  function api.notify(lifetime, config, font)
    config = config or {}
    local root = getNotifyRoot(config.Channel == "toast" and "toast" or "corner")
    if not root then
      return nil
    end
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
      assets.createIcon(iconHolder, config.Icon)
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
    Theme.acrylic(card, theme)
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
    track(lifetime, close)
    local notification = { Close = close, Instance = card }
    function notification:SetTextColor(color, role) Spec.setTextColor(card, color, role) end
    function notification:SetTitle(text) Motion.text(motion, titleLabel, text or "", 0) end
    function notification:SetText(text) Motion.text(motion, contentLabel, text or "", theme.TransparencyTable.BodyText) end
    return notification
  end

  -- Dialog modal. Buttons = { { Title, Callback } }.
  function api.dialog(lifetime, config, font, animations)
    config = config or {}
    local gui = getOverlayGui()
    if not gui then return nil end
    local parent = config._ParentDialog
    if parent then
      if parent ~= activeDialog then return nil end
      if parent._dismissPopup then parent._dismissPopup() end
      parent.Holder.Interactable = false
    else
      while activeDialog do activeDialog:Close(true) end
    end

    local preferredWidth = State.clampNumber(config.Width, 220, 740, 380)
    local preferredHeight = State.clampNumber(config.Height, 148, 740, (config.Build and 420 or 200))
    local holder = Instance.new("Frame")
    holder.Name = "DialogHolder"
    holder.BackgroundColor3 = theme.DialogHolder
    holder.BackgroundTransparency = 1
    holder.BorderSizePixel = 0
    holder.Size = UDim2.fromScale(1, 1)
    holder.Active = true
    holder.ZIndex = parent and parent.Holder.ZIndex + 1 or Spec.LAYER.Dialog
    holder.Parent = gui
    lifetime = own(parent and parent._lifetime or lifetime, holder, font)

    local outside = Instance.new("TextButton")
    outside.Name = "Backdrop"
    outside.Text = ""
    outside.BackgroundTransparency = 1
    outside.Size = UDim2.fromScale(1, 1)
    outside.Selectable = false
    outside.Parent = holder

    local box = Instance.new(animations and "CanvasGroup" or "Frame")
    box.Name = "Dialog"
    box.BackgroundColor3 = theme.Dialog
    box.BackgroundTransparency = theme.TransparencyTable.Dialog
    box.BorderSizePixel = 0
    box.AnchorPoint = Vector2.new(.5, .5)
    box.Position = UDim2.fromScale(.5, .5)
    box.Active = true
    box.Visible = false
    box.ZIndex = 2
    Controls.corner(box, theme.RadiusTable.Panel)
    Motion.outline(box, theme.Outline)
    box.Parent = holder
    local dialog = { Instance = box, Holder = holder, _lifetime = lifetime }
    local motion = Motion.new(lifetime, animations)
    lifetime:connect(box.DescendantAdded, function(object) Motion.feedback(object, motion, theme) end)

    local pad, actionHeight = Spec.PAD, Spec.HIT + 2 * Spec.BRANCH_PADDING
    local titleLabel = Instance.new("TextLabel")
    titleLabel.Name = "Title"
    titleLabel.BackgroundTransparency = 1
    titleLabel.Text = tostring(config.Title or "Diálogo")
    titleLabel.TextColor3 = config.TitleColor or config.TextColor or theme.Text
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = Spec.TITLE_TEXT_SIZE
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
    titleLabel.Position = UDim2.fromOffset(pad, pad)
    titleLabel.Size = UDim2.new(1, -2 * pad, 0, 23)
    titleLabel.Parent = box

    local scroller = Instance.new("ScrollingFrame")
    scroller.Name = "DialogBody"
    scroller.BackgroundTransparency = 1
    scroller.BorderSizePixel = 0
    scroller.ScrollBarThickness = Spec.SCROLLBAR
    scroller.ScrollBarImageColor3 = theme.Scrollbar
    scroller.ScrollingDirection = Enum.ScrollingDirection.Y
    scroller.Position = UDim2.fromOffset(pad - 4, 43)
    scroller.Size = UDim2.new(1, -2 * (pad - 4), 1, -43 - actionHeight - 6)
    scroller.Parent = box
    dialog.Scroller = scroller
    dialog.Body = Layout.scroll(scroller, lifetime, Spec.CARD_GAP, 4)

    local contentLabel = Instance.new("TextLabel")
    contentLabel.Name = "Content"
    contentLabel.BackgroundTransparency = 1
    contentLabel.Text = tostring(config.Content or "")
    contentLabel.TextColor3 = config.ContentColor or config.TextColor or theme.TextMuted
    contentLabel.TextTransparency = theme.TransparencyTable.BodyText
    contentLabel.Font = Enum.Font.Gotham
    contentLabel.TextSize = Spec.TEXT.body
    contentLabel.TextXAlignment = Enum.TextXAlignment.Left
    contentLabel.TextYAlignment = Enum.TextYAlignment.Top
    contentLabel.TextWrapped = true
    contentLabel.AutomaticSize = Enum.AutomaticSize.Y
    contentLabel.Size = UDim2.new(1, 0, 0, 18)
    contentLabel.LayoutOrder = -1
    contentLabel.Visible = contentLabel.Text ~= ""
    contentLabel.Parent = dialog.Body

    local actions = Instance.new("ScrollingFrame")
    actions.Name = "Actions"
    actions.BackgroundTransparency = 1
    actions.BorderSizePixel = 0
    actions.ScrollingDirection = Enum.ScrollingDirection.X
    actions.ScrollBarThickness = Spec.SCROLLBAR
    actions.ScrollBarImageColor3 = theme.Scrollbar
    actions.Position = UDim2.new(0, pad - 4, 1, -actionHeight - 4)
    actions.Size = UDim2.new(1, -2 * (pad - 4), 0, actionHeight)
    actions.Parent = box
    local actionBody = Instance.new("Frame")
    actionBody.Name = "ActionContent"
    actionBody.BackgroundTransparency = 1
    actionBody.Position = UDim2.fromOffset(4, 4)
    actionBody.Size = UDim2.new(0, 0, 1, -10)
    actionBody.Parent = actions
    local list = Layout.stack(actionBody, 8)
    list.FillDirection = Enum.FillDirection.Horizontal
    list.VerticalAlignment = Enum.VerticalAlignment.Center
    list.HorizontalAlignment = Enum.HorizontalAlignment.Right
    local entries = {}

    local function fit()
      local viewport = gui.AbsoluteSize
      local width = math.min(preferredWidth, math.max(1, viewport.X - 2 * Spec.SAFE_MARGIN))
      local height = math.min(preferredHeight, math.max(1, viewport.Y - 2 * Spec.SAFE_MARGIN))
      box.Size = UDim2.fromOffset(width, height)
      local visibleWidth = math.max(1, width - 2 * pad)
      local total = 0
      for _, entry in ipairs(entries) do
        local preferred = entry.IconOnly and Spec.HIT or 116
        local share = #entries <= 2 and (visibleWidth - (#entries - 1) * 8) / #entries or visibleWidth
        local buttonWidth = math.max(40, math.min(preferred, share))
        entry.Button.Size = UDim2.fromOffset(buttonWidth, Spec.HIT)
        total += buttonWidth
      end
      total += math.max(0, #entries - 1) * 8
      actionBody.Size = UDim2.new(0, math.max(visibleWidth, total), 1, -10)
      actions.CanvasSize = UDim2.fromOffset(math.max(visibleWidth, total) + 8, 0)
    end
    lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"), fit)

    local closing = false
    activeDialog = dialog
    local input = game:GetService("UserInputService")
    local focus = input:GetFocusedTextBox()
    if focus then focus:ReleaseFocus() end
    local service = game:GetService("GuiService")
    local previous = service.SelectedObject
    local function restore()
      if activeDialog ~= dialog then return end
      activeDialog = parent and not parent._lifetime._destroyed and parent or nil
      if activeDialog then activeDialog.Holder.Interactable = true end
      service.SelectedObject = previous and previous.Parent and previous or nil
    end
    lifetime:afterDestroy(restore)
    function dialog:Close(immediate)
      if immediate then
        lifetime:destroy()
        return
      end
      if closing or lifetime._destroyed then return end
      closing = true
      if self._dismissPopup then self._dismissPopup() end
      box.Interactable = false
      local remaining = 2
      local function finish()
        remaining -= 1
        if remaining == 0 then lifetime:destroy() end
      end
      Motion.reveal(motion, box, false, finish)
      motion:to(holder, { BackgroundTransparency = 1 }, Motion.Duration.Surface, finish)
    end
    lifetime:connect(outside.Activated, function() dialog:Close() end)
    lifetime:connect(input.InputBegan, function(key)
      if dialog ~= activeDialog or (key.KeyCode ~= Enum.KeyCode.Escape and key.KeyCode ~= Enum.KeyCode.ButtonB) then return end
      if not dialog._dismissPopup then dialog:Close() end
    end)
    function dialog:SetText(text)
      Motion.text(motion, contentLabel, tostring(text or ""), theme.TransparencyTable.BodyText)
      contentLabel.Visible = contentLabel.Text ~= ""
    end
    function dialog:SetTitle(text) Motion.text(motion, titleLabel, tostring(text or ""), 0) end
    function dialog:SetTextColor(color, role) Spec.setTextColor(box, color, role) end
    if config.TextColor then dialog:SetTextColor(config.TextColor) end
    if config.TitleColor then dialog:SetTextColor(config.TitleColor, "Title") end
    if config.ContentColor then dialog:SetTextColor(config.ContentColor, "Content") end

    function dialog:AddButton(properties)
      if closing or lifetime._destroyed or type(properties) ~= "table" then return nil end
      local hasIcon = type(properties.Icon) == "string" and properties.Icon ~= ""
      local text = properties.Title or (hasIcon and "" or "OK")
      local button = Instance.new("TextButton")
      button.Name = "Button"
      local style = properties.Style or (#entries == 0 and "primary" or "secondary")
      button.BackgroundColor3 = style == "danger" and theme.CloseButton
        or (style == "primary" and theme.DialogButtonPrimary or theme.DialogButton)
      button.BorderSizePixel = 0
      button.LayoutOrder = #entries + 1
      button.Text = tostring(text)
      button.TextColor3 = properties.TextColor or config.TextColor or Theme.legibleText(button.BackgroundColor3, theme)
      button.TextTruncate = Enum.TextTruncate.AtEnd
      button.Font = Enum.Font.GothamMedium
      button.TextSize = Spec.TEXT.control
      Controls.corner(button, theme.RadiusTable.Control)
      Motion.outline(button, theme.Outline)
      if hasIcon then
        local icon = Instance.new("Frame")
        icon.BackgroundTransparency = 1
        icon.Size = UDim2.fromOffset(18, 18)
        icon.AnchorPoint = Vector2.new(text == "" and .5 or 0, .5)
        icon.Position = text == "" and UDim2.fromScale(.5, .5) or UDim2.new(0, 10, .5, 0)
        icon.Parent = button
        assets.createIcon(icon, properties.Icon)
        if text ~= "" then
          local padding = Layout.padding(button, 8, 0)
          padding.PaddingLeft = UDim.new(0, 32)
        end
      end
      entries[#entries + 1] = { Button = button, IconOnly = hasIcon and text == "" }
      button.Parent = actionBody
      fit()
      if #entries == 1 and (previous or input.GamepadEnabled) then service.SelectedObject = button end
      lifetime:connect(button.Activated, function()
        if activeDialog ~= dialog or closing then return end
        if properties.Validate and not properties.Validate() then return end
        if not properties.KeepOpen then dialog:Close() end
        if type(properties.Callback) == "function" then
          local ok, problem = pcall(properties.Callback, dialog)
          if not ok then warn("[ExodusUi] Diálogo: " .. tostring(problem)) end
        end
      end)
      return button
    end

    local buttons = config.Buttons
    if type(buttons) ~= "table" or #buttons == 0 then buttons = { { Title = "OK" } } end
    for _, properties in ipairs(buttons) do dialog:AddButton(properties) end
    local ok, message = pcall(function()
      if type(config.RenderBody) == "function" then config.RenderBody(dialog.Body, lifetime, dialog) end
      if type(config.Render) == "function" then
        scroller.Visible = false
        config.Render(box, lifetime, dialog)
      end
    end)
    if not ok then
      lifetime:destroy()
      error(message, 0)
    end
    fit()
    track(lifetime, function() dialog:Close() end, config._Owner)
    Motion.reveal(motion, box, true)
    motion:to(holder, { BackgroundTransparency = theme.TransparencyTable.DialogHolder })
    return dialog
  end

  function api.busy() return activeDialog ~= nil end
  function api.canInteract(dialog) return activeDialog == dialog end
  return api
end

return Overlay
