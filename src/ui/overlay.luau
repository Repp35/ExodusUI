--!optimize 2
-- Overlay da ExodusUi: Notify (toast) + Dialog (modal).
-- Overlays compartilham o Gui da library; cada popup tem lifetime proprio.

local Theme = require(script.Parent.Parent.theme.theme)
local Env = require(script.Parent.Parent.core.env)

local Lifetime = require(script.Parent.Parent.core.lifetime)
local Spec = require(script.Parent.Parent.foundation.spec)
local Motion = require(script.Parent.Parent.core.motion)

local Overlay = {}
local activeDialog

local function own(parent, root, font, animations)
  local lifetime = parent and parent:child() or Lifetime.new()
  lifetime:connect(root.Destroying, function() lifetime:destroy() end)
  lifetime:onDestroy(function() root:Destroy() end)
  local function apply(object)
    if object:IsA("TextLabel") or object:IsA("TextButton") or object:IsA("TextBox") then
      Spec.applyFont(object, font, object.Font == Enum.Font.GothamBold and "strong" or (object.Font == Enum.Font.GothamMedium and "label" or "body"))
    end
  end
  lifetime:connect(root.DescendantAdded, apply)
  local scale = Instance.new("UIScale")
  scale.Scale = animations == false and 1 or 0.96
  scale.Parent = root
  Motion.new(lifetime, animations):to(scale, { Scale = 1 }, 0.18)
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
  local card = Instance.new("Frame")
  card.Name = "Notification"
  card.BackgroundColor3 = theme.Notification
  card.BackgroundTransparency = theme.TransparencyTable.Notification or 0.2
  card.BorderSizePixel = 0
  card.Size = UDim2.new(1, 0, 0, 64)
  card.AutomaticSize = Enum.AutomaticSize.Y
  card.Parent = root
  lifetime = own(lifetime, card, font, config.Animations)
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Notification or 14)
  corner.Parent = card
  local stroke = Instance.new("UIStroke")
  stroke.Color = Theme.borderColor(theme.Notification)
  stroke.Thickness = 1
  stroke.Parent = card
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = title
  titleLabel.TextColor3 = theme.NotificationTitle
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
  contentLabel.TextColor3 = theme.NotificationText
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
  local function close()
    if destroyed then
      return
    end
    destroyed = true
    motion:to(card:FindFirstChildOfClass("UIScale"),{Scale=.94},.12,function() lifetime:destroy() end)
  end
  Theme.blur(card,lifetime)
  stroke.Color = Color3.new(1,1,1)
  local gradient = Instance.new("UIGradient")
  gradient.Color = Theme.borderGradient(theme.Notification,1,true)
  gradient.Rotation = 20
  gradient.Parent = stroke
  titleLabel.Size = UDim2.new(1,config.Icon and -74 or -50,0,18)
  titleLabel.TextTruncate = Enum.TextTruncate.AtEnd
  local dismiss = Instance.new("TextButton")
  dismiss.Name = "Dismiss"
  dismiss.BackgroundTransparency = 1
  dismiss.Text = "×"
  dismiss.TextSize = 20
  dismiss.TextColor3 = theme.Text
  dismiss.Size = UDim2.fromOffset(28,28)
  dismiss.Position = UDim2.new(1,-32,0,3)
  dismiss.Parent = card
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
    if motion.Enabled then motion:to(line,{Size=UDim2.fromOffset(0,2)},duration) end
    local ok = pcall(function()
      lifetime:delay(duration, close)
    end)
    if not ok and lifetime then
      lifetime:onDestroy(close)
    end
  end
  return { Close = close, Instance = card }
end

-- Dialog modal. Buttons = { { Title, Callback } }.
function Overlay.dialog(lifetime, config, owner, font, animations)
  config = config or {}
  local gui = getOverlayGui(owner or lifetime)
  if not gui then
    return nil
  end
  local theme = Theme.current
  if activeDialog then activeDialog:Close(true) end
  local height = config.Height or 180
  local holder = Instance.new("Frame")
  holder.Name = "DialogHolder"
  holder.BackgroundColor3 = theme.DialogHolder
  holder.BackgroundTransparency = theme.TransparencyTable.DialogHolder or 0.35
  holder.BorderSizePixel = 0
  holder.Size = UDim2.fromScale(1, 1)
  holder.Active = true
  holder.ZIndex = 20
  holder.Parent = gui
  lifetime = own(lifetime, holder, font, false)
  local outside = Instance.new("TextButton")
  outside.Name = "Backdrop"
  outside.Text = ""
  outside.BackgroundTransparency = 1
  outside.Size = UDim2.fromScale(1,1)
  outside.Selectable = false
  outside.Parent = holder
  local box = Instance.new("Frame")
  box.Active = true
  box.ZIndex = 2
  box.Name = "Dialog"
  box.BackgroundColor3 = theme.Dialog
  box.BackgroundTransparency = theme.TransparencyTable.Dialog or 0.02
  box.BorderSizePixel = 0
  box.AnchorPoint = Vector2.new(0.5, 0.5)
  box.Position = UDim2.fromScale(0.5, 0.5)
  box.Size = UDim2.fromOffset(360, height)
  box.Parent = holder
  local motion = Motion.new(lifetime, animations)
  local scale = Instance.new("UIScale")
  scale.Parent = box
  local function fit()
    local size = gui.AbsoluteSize
    local goal = math.clamp(math.min((size.X-20)/360,(size.Y-20)/height),.1,1)
    scale.Scale = goal*.94
    motion:to(scale,{Scale=goal})
  end
  fit()
  lifetime:connect(gui:GetPropertyChangedSignal("AbsoluteSize"),fit)
  holder.BackgroundTransparency = 1
  motion:to(holder,{BackgroundTransparency=theme.TransparencyTable.DialogHolder})
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Card or 10)
  corner.Parent = box
  local stroke = Instance.new("UIStroke")
  stroke.Color = Theme.borderColor(theme.Dialog)
  stroke.Thickness = 1
  stroke.Parent = box
  local titleLabel = Instance.new("TextLabel")
  titleLabel.Name = "Title"
  titleLabel.BackgroundTransparency = 1
  titleLabel.Text = config.Title or "Dialog"
  titleLabel.TextColor3 = theme.Text
  titleLabel.Font = Enum.Font.GothamBold
  titleLabel.TextSize = 15
  titleLabel.TextXAlignment = Enum.TextXAlignment.Left
  titleLabel.Position = UDim2.fromOffset(16, 12)
  titleLabel.Size = UDim2.new(1, -32, 0, 22)
  titleLabel.Parent = box
  local contentLabel = Instance.new("TextLabel")
  contentLabel.Name = "Content"
  contentLabel.BackgroundTransparency = 1
  contentLabel.Text = config.Content or ""
  contentLabel.TextColor3 = theme.TextMuted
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
  local dialog = { Instance = box }
  activeDialog = dialog
  local input = game:GetService("UserInputService")
  local focus = input:GetFocusedTextBox()
  if focus then focus:ReleaseFocus() end
  local service = game:GetService("GuiService")
  local previous = service.SelectedObject
  lifetime:onDestroy(function()
    destroyed = true
    if activeDialog == dialog then
      activeDialog = nil
      service.SelectedObject = previous
    end
  end)
  function dialog:Close(immediate)
    if immediate then lifetime:destroy() return end
    if destroyed then return end
    destroyed = true
    motion:to(scale,{Scale=scale.Scale*.94},.1)
    motion:to(holder,{BackgroundTransparency=1},.1,function() lifetime:destroy() end)
  end
  lifetime:connect(outside.Activated,function() dialog:Close() end)
  lifetime:connect(input.InputBegan,function(key)
    if key.KeyCode == Enum.KeyCode.Escape or key.KeyCode == Enum.KeyCode.ButtonB then dialog:Close() end
  end)
  if config.Render then config.Render(box,lifetime,dialog) end
  if #buttons == 0 then buttons = {{Title="OK"}} end
  local buttonWidth = math.min(110, math.floor(336/#buttons)-8)
  local totalWidth = #buttons * buttonWidth + (#buttons - 1) * 8
  local startX = 360 - totalWidth - 16
  for index, buttonConfig in ipairs(buttons) do
    local button = Instance.new("TextButton")
    button.Name = "Button"
    button.BackgroundColor3 = index == 1 and theme.DialogButtonPrimary or theme.DialogButton
    button.BorderSizePixel = 0
    button.Text = buttonConfig.Title or "OK"
    button.TextColor3 = theme.Text
    button.Font = Enum.Font.GothamMedium
    button.TextSize = 13
    button.Position = UDim2.fromOffset(startX + (index - 1) * (buttonWidth + 8), height-48)
    button.Size = UDim2.fromOffset(buttonWidth, 32)
    button.Parent = box
    Motion.feedback(button,motion,theme)
    if index == 1 and (previous or input.GamepadEnabled) then service.SelectedObject = button end
    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, theme.RadiusTable.Control or 8)
    buttonCorner.Parent = button
    if lifetime then
      lifetime:connect(button.Activated, function()
        if destroyed or (buttonConfig.Validate and not buttonConfig.Validate()) then return end
        local callback = buttonConfig.Callback
        dialog:Close()
        if type(callback) == "function" then
          pcall(callback)
        end
      end)
    end
  end
  if lifetime then
    lifetime:onDestroy(function()
      dialog:Close()
    end)
  end
  return dialog
end

function Overlay.busy() return activeDialog ~= nil end

return Overlay
