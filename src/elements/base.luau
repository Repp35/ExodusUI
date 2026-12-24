--!strict
--!optimize 2
-- [[ base ]]

local Pointer = require(script.Parent.Parent.core.pointer)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local State = require(script.Parent.Parent.foundation.state)
local Scope = require(script.Parent.Parent.core.scope)
local Motion = require(script.Parent.Parent.core.motion)
local Controls = require(script.Parent.Parent.ui.controls)
local corner = Controls.corner
local stroke = Motion.outline

-- make card
local function makeCard(ctx, parent, config)
  local theme = Theme.current
  local inRow = parent:GetAttribute("InRow") == true
  local card = Instance.new("Frame")
  card.Name = "Card"
  if ctx.nested then card:SetAttribute("NestedCard", true) end
  card.BackgroundColor3 = ctx.nested and theme.NestedElement or theme.Element
  card.BackgroundTransparency = theme.TransparencyTable.Element or 0.1
  card.BorderSizePixel = 0
  card.AutomaticSize = Enum.AutomaticSize.None
  if inRow then
    card.Size = UDim2.new(0.5, -Spec.ROW_CARD_INSET, 0, Spec.CARD_H)
  else
    card.Size = UDim2.new(1, 0, 0, Spec.CARD_H)
  end
  card.Parent = parent
  ctx = Scope.attach(ctx, card)
  ctx.motion = Motion.new(ctx.lifetime, ctx.animations)
  corner(card, theme.RadiusTable.Card or Spec.RADIUS.card)
  local cardStroke
  if not ctx.noCardOutline then cardStroke = stroke(card) end
  if ctx.noCardOutline then card:SetAttribute("NoOutline", true) end
  local title = Instance.new("TextLabel")
  title.Name = "Title"
  title.BackgroundTransparency = 1
  title.Text = config.Title or config.Text or ""
  title.TextColor3 = Spec.textColor(title, theme.Text)
  title.Font = Enum.Font.GothamMedium
  title.TextSize = Spec.TEXT.control
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.TextTruncate = Enum.TextTruncate.AtEnd
  title.Parent = card
  local description
  if config.Description then
    description = Instance.new("TextLabel")
    description.Name = "Description"
    description.BackgroundTransparency = 1
    description.Text = config.Description
    description.TextColor3 = Spec.textColor(description, theme.TextMuted)
    description.TextTransparency = theme.TransparencyTable.SecondaryText or 0.4
    description.Font = Enum.Font.Gotham
    description.TextSize = Spec.TEXT.small
    description.TextTruncate = Enum.TextTruncate.AtEnd
    description.TextXAlignment = Enum.TextXAlignment.Left
    description.Parent = card
  end
  if ctx.paints then
    ctx.paints[#ctx.paints + 1] = function()
      local t = Theme.current
      local alert = card:GetAttribute("ExodusAlert")
      card.BackgroundColor3 = alert == "warn" and t.Warning
        or (alert == "error" and t.Error or (alert and t.ToastInfo or (ctx.nested and t.NestedElement or t.Element)))
      card.BackgroundTransparency = card:GetAttribute("CombinedCard") and 1 or (alert and 0.85 or t.TransparencyTable.Element)
      card:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0, t.RadiusTable.Card)
      if cardStroke then
        if not card:GetAttribute("CombinedCard") then
          cardStroke.Transparency = card:GetAttribute("Locked") == true and Spec.OUTLINE_TRANSPARENCY_LOCKED or Spec.OUTLINE_TRANSPARENCY
        end
      end
      title.TextColor3 = Spec.textColor(title, t.Text)
      if description then
        description.TextColor3 = Spec.textColor(description, t.TextMuted)
        description.TextTransparency = t.TransparencyTable.SecondaryText
      end
    end
  end
  return card, title, description, ctx
end
local function bindAccent(handle, repaint)
  function handle:SetAccent(color)
    if self._destroyed or (color ~= nil and typeof(color) ~= "Color3") then return false end
    self._accent = color
    if repaint then
      repaint()
    else
      self._apply(self.Value)
    end
    return true
  end
end

-- new handle
local function newHandle(ctx, id, kind, initial, apply, root, titleLabel)
  local handle = {}
  handle.Instance = root
  handle.Id = id
  handle.Kind = kind
  handle.Value = initial
  handle._apply = apply
  local default = initial
  function handle:Reset()
    if self.SetExpanded then self:SetExpanded(false) end
    if self.SetTransparency then self:SetTransparency(self._defaultTransparency or 0) end
    self:SetValue(typeof(default) == "table" and table.clone(default) or default)
  end
  handle._callbacks = {}
  function handle:Subscribe(fn)
    handle:OnChanged(fn)
    return function()
      local index = table.find(handle._callbacks, fn)
      if index then table.remove(handle._callbacks, index) end
    end
  end
  handle._enabled = true
  handle._userEnabled = true
  handle._locked = false
  handle._destroyed = false
  function handle:GetValue() return handle.Value end
  function handle:SetValue(value)
    if handle._destroyed then return end
    local ok, applied, normalized = pcall(apply, value)
    if not ok then return false end
    if applied == false then return false end
    if normalized ~= nil then value = normalized end
    if handle.Value == value then return true end
    handle.Value = value
    for _, callback in ipairs(handle._callbacks) do
      pcall(callback, value)
    end
    return true
  end
  function handle:OnChanged(fn)
    if type(fn) == "function" then handle._callbacks[#handle._callbacks + 1] = fn end
    return handle
  end
  function handle:SetTitle(text)
    if titleLabel then titleLabel.Text = text or "" end
  end
  function handle:SetDescription(text)
    local descriptionLabel = root and root:FindFirstChild("Description")
    if descriptionLabel then descriptionLabel.Text = text or "" end
  end
  function handle:SetVisible(visible)
    if root then Motion.reveal(ctx.motion, root, visible ~= false) end
  end
  local badge
  local function updateControl(object)
    if object.Name == "Expand" then return end
    if object:IsA("TextBox") then object.TextEditable = handle._enabled end
    if object:IsA("GuiButton") then
      object.Selectable = handle._enabled
      object.Interactable = handle._enabled
    end
  end
  ctx.lifetime:connect(root.DescendantAdded, updateControl)
  local function updateAvailability()
    handle._enabled = handle._userEnabled and not handle._locked
    root:SetAttribute("Blocked", not handle._enabled)
    if titleLabel then
      ctx.motion:to(titleLabel, {
        TextTransparency = handle._enabled and 0 or (handle._locked and Spec.LOCKED_TITLE_TRANSPARENCY or Theme.current.TransparencyTable.Disabled),
      })
    end
    for _, object in ipairs(root:GetDescendants()) do
      updateControl(object)
    end
    if handle._paintInput then handle._paintInput() end
  end
  function handle:SetEnabled(enabled)
    handle._userEnabled = enabled ~= false
    updateAvailability()
  end
  function handle:IsLocked() return handle._locked end
  function handle:SetLocked(locked)
    handle._locked = locked == true
    if handle._locked and handle._onLock then handle._onLock() end
    if handle._locked and not badge then
      badge = Instance.new("Frame")
      badge.Name = "Locked"
      badge.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
      badge.BackgroundTransparency = Spec.LOCKED_BADGE_TRANSPARENCY
      badge.BorderSizePixel = 0
      badge.Size = UDim2.fromScale(1, 1)
      badge.ZIndex = 4
      badge.Parent = root
      corner(badge, Theme.current.RadiusTable.Card)
      if not ctx.noCardOutline then Motion.outline(badge) end
      local lockIcon = Instance.new("Frame")
      lockIcon.Name = "LockIcon"
      lockIcon.BackgroundTransparency = 1
      lockIcon.AnchorPoint = Vector2.new(0.5, 0.5)
      lockIcon.Position = UDim2.fromScale(0.5, 0.5)
      lockIcon.Size = UDim2.fromOffset(24, 24)
      lockIcon.Parent = badge
      Assets.createIcon(lockIcon, "exodus.lock", { Size = UDim2.fromScale(1, 1) })
    end
    if badge then badge.Visible = handle._locked end
    root:SetAttribute("Locked", handle._locked)
    local function dimEdge(edge)
      if not edge then return end
      edge.Transparency = handle._locked and Spec.OUTLINE_TRANSPARENCY_LOCKED or Spec.OUTLINE_TRANSPARENCY
    end
    local combined = root:GetAttribute("CombinedCard") == true
    if not combined then dimEdge(root:FindFirstChildOfClass("UIStroke")) end
    if badge then dimEdge(badge:FindFirstChildOfClass("UIStroke")) end
    if combined and root.Parent then dimEdge(root.Parent:FindFirstChildOfClass("UIStroke")) end
    if handle._foldedChildren then
      for _, child in ipairs(handle._foldedChildren) do
        if child ~= handle and type(child.SetLocked) == "function" then
          if locked then
            child._lockedByParent = true
            child:SetLocked(true)
          elseif child._lockedByParent then
            child:SetLocked(false)
          end
        end
      end
    end
    if not locked then handle._lockedByParent = false end
    updateAvailability()
  end
  function handle:Destroy()
    if handle._destroyed then return end
    handle._destroyed = true
    State.unregister(id, handle)
    table.clear(handle._callbacks)
    ctx.lifetime:destroy()
    pcall(function()
      if root then root:Destroy() end
    end)
  end
  ctx.lifetime:onDestroy(function()
    handle._destroyed = true
    State.unregister(id, handle)
    table.clear(handle._callbacks)
  end)
  if ctx and ctx.registerCallback then ctx.registerCallback(handle) end
  return handle
end

-- register or warn
local function registerOrWarn(ctx, id, handle, card)
  if not State.register(id, handle) then
    if card then pcall(function() card:Destroy() end) end
    return nil
  end
  if handle.Kind == "Toggle" or handle.Kind == "Dropdown" or handle.Kind == "Segmented" or handle.Kind == "RateSelector" or handle.Kind == "Rate" then
    bindAccent(handle)
  end
  local ok, accepted, normalized = pcall(handle._apply, handle.Value)
  if ok and accepted ~= false and normalized ~= nil then handle.Value = normalized end
  ctx.paints[#ctx.paints + 1] = function()
    if not handle._destroyed and handle.Kind ~= "Input" and handle.Kind ~= "Number" and handle.Kind ~= "Stepper" then handle._apply(handle.Value) end
  end
  return handle
end

-- click binding
local function connectClick(ctx, button, fn) Pointer.activate(ctx.lifetime, button, fn) end
local Base = {
  corner = corner,
  stroke = stroke,
  makeCard = makeCard,
  bindAccent = bindAccent,
  newHandle = newHandle,
  registerOrWarn = registerOrWarn,
  connectClick = connectClick,
}

return Base
