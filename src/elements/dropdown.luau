--!strict
--!optimize 2
-- [[ dropdown ]]

local Pointer = require(script.Parent.Parent.core.pointer)
local Expand = require(script.Parent.Parent.foundation.expand)
local Layout = require(script.Parent.Parent.foundation.layout)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Controls = require(script.Parent.Parent.ui.controls)
local Base = require(script.Parent.base)
local Elements = {}
local corner = Base.corner
local stroke = Base.stroke
local makeCard = Base.makeCard
local newHandle = Base.newHandle
local registerOrWarn = Base.registerOrWarn
local connectClick = Base.connectClick

-- elements / add dropdown
function Elements.addDropdown(ctx, parent, id, config)
  if type(config) ~= "table" then config = {} end
  local theme = Theme.current
  local values = config.Values or {}
  local multi = config.Multi == true
  local card, title, description, ctx = makeCard(ctx, parent, config)
  local button = Instance.new("TextButton")
  button.Name = "Dropdown"
  button.BackgroundColor3 = theme.DropdownFrame
  button.BorderSizePixel = 0
  button.Text = ""
  button.Parent = card
  corner(button, theme.RadiusTable.Control or Spec.RADIUS.control)
  local buttonLabel = Instance.new("TextLabel")
  buttonLabel.Name = "Label"
  buttonLabel.BackgroundTransparency = 1
  buttonLabel.Text = ""
  buttonLabel.TextColor3 = Spec.textColor(buttonLabel, theme.DropdownOptionText)
  buttonLabel.Font = Enum.Font.Gotham
  buttonLabel.TextSize = Spec.TEXT.body
  buttonLabel.TextXAlignment = Enum.TextXAlignment.Center
  buttonLabel.Position = UDim2.fromOffset(Spec.DROPDOWN_PAD, 0)
  buttonLabel.Size = UDim2.new(1, -(Spec.DROPDOWN_PAD + Spec.CHEVRON_SIZE + Spec.DROPDOWN_CHEVRON_RIGHT + Spec.CARD_GAP), 1, 0)
  buttonLabel.Parent = button
  local chevronHolder = Instance.new("Frame")
  chevronHolder.Name = "Chevron"
  chevronHolder.BackgroundTransparency = 1
  chevronHolder.AnchorPoint = Vector2.new(1, 0.5)
  chevronHolder.Position = UDim2.new(1, -Spec.DROPDOWN_CHEVRON_RIGHT, 0.5, 0)
  chevronHolder.Size = UDim2.fromOffset(Spec.CHEVRON_SIZE, Spec.CHEVRON_SIZE)
  chevronHolder.Parent = button
  Assets.createIcon(chevronHolder, "exodus.chevron")
  local listSurface = Instance.new("Frame")
  listSurface.Name = "Choices"
  listSurface.ClipsDescendants = true
  listSurface.BackgroundTransparency = 1
  listSurface.BorderSizePixel = 0
  listSurface.Size = UDim2.fromOffset(0, 0)
  listSurface.Visible = false
  listSurface.Parent = card
  local list = Instance.new("ScrollingFrame")
  list.Name = "Options"
  list.BackgroundColor3 = theme.DropdownHolder
  list.BorderSizePixel = 0
  list.Visible = false
  card.AutomaticSize = Enum.AutomaticSize.None
  buttonLabel.TextTruncate = Enum.TextTruncate.AtEnd
  list.AutomaticCanvasSize = Enum.AutomaticSize.Y
  list.CanvasSize = UDim2.new()
  list.ScrollBarThickness = Spec.SCROLLBAR
  list.Position = UDim2.fromOffset(Spec.DROPDOWN_LIST_INSET, Spec.DROPDOWN_LIST_INSET)
  list.Size = UDim2.new(1, -2 * Spec.DROPDOWN_LIST_INSET, 1, -2 * Spec.DROPDOWN_LIST_INSET)
  list.ZIndex = Spec.LAYER.Dropdown
  list.Parent = listSurface
  corner(list, theme.RadiusTable.Control or Spec.RADIUS.control)
  stroke(list)
  local listLayout = Instance.new("UIListLayout")
  listLayout.SortOrder = Enum.SortOrder.LayoutOrder
  listLayout.Padding = UDim.new(0, Spec.CARD_GAP)
  listLayout.Parent = list
  local padding = Instance.new("UIPadding")
  padding.PaddingTop = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingBottom = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingLeft = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.PaddingRight = UDim.new(0, Spec.DROPDOWN_LIST_PAD)
  padding.Parent = list
  list.ScrollingDirection = Enum.ScrollingDirection.Y
  Layout.scrollList(ctx.lifetime, list, listLayout, 2 * Spec.DROPDOWN_LIST_PAD)
  local handle
  local currentValues, known
  local function indexValues(items)
    currentValues, known = {}, {}
    for _, item in ipairs(items) do
      currentValues[#currentValues + 1] = item
      known[item] = true
    end
  end
  indexValues(values)
  local function displayText(value)
    if multi then
      if type(value) == "table" then
        local labels = {}
        for _, item in ipairs(value) do
          labels[#labels + 1] = tostring(item)
        end
        return table.concat(labels, ", ")
      end
      return tostring(value or "")
    end
    return tostring(value or "")
  end
  local opened = false
  local watchOutside
  local function expand(show)
    watchOutside(show)
    opened = show
    local height =
      math.min(Spec.DROPDOWN_MAX_H, Layout.span(#currentValues + (config.Searchable and 1 or 0), Spec.CONTROL_H, Spec.CARD_GAP, Spec.DROPDOWN_LIST_PAD))
    if opened then list.Visible = true end
    list.Interactable = opened
    Expand.clip(
      ctx.motion,
      listSurface,
      opened,
      height + 2 * Spec.DROPDOWN_LIST_INSET,
      chevronHolder,
      not opened and not listSurface.Visible,
      false,
      function() list.Visible = opened end
    )
  end
  watchOutside = Pointer.dismissible(ctx.lifetime, card, function() expand(false) end)
  local options = {}
  local query = ""
  if config.Searchable then
    local search = Instance.new("TextBox")
    search.Name = "Search"
    search.LayoutOrder = -1
    search.PlaceholderText = config.SearchPlaceholder or "Pesquisar"
    search.Text = ""
    search.TextSize = Spec.TEXT.body
    search.Size = UDim2.new(1, 0, 0, Spec.CONTROL_H)
    search.Parent = list
    Controls.field(search, ctx)
    ctx.lifetime:connect(search:GetPropertyChangedSignal("Text"), function()
      query = string.lower(search.Text)
      for item, value in pairs(options) do
        item.Visible = string.find(string.lower(tostring(value)), query, 1, true) ~= nil
      end
    end)
  end
  local listLifetime
  local function rebuildList()
    if listLifetime then listLifetime:destroy() end
    listLifetime = ctx.lifetime:child()
    table.clear(options)
    expand(opened)
    local listCtx = table.clone(ctx)
    listCtx.lifetime = listLifetime
    for _, child in ipairs(list:GetChildren()) do
      if child:IsA("TextButton") then child:Destroy() end
    end
    for _, option in ipairs(currentValues) do
      local optionButton = Instance.new("TextButton")
      optionButton.Name = "Option"
      optionButton.BackgroundColor3 = theme.DropdownOption
      optionButton.BorderSizePixel = 0
      optionButton.Text = tostring(option)
      optionButton.TextColor3 = Spec.textColor(optionButton, theme.DropdownOptionText)
      optionButton.Font = Enum.Font.Gotham
      optionButton.TextSize = Spec.TEXT.body
      optionButton.TextXAlignment = Enum.TextXAlignment.Center
      optionButton.TextTruncate = Enum.TextTruncate.AtEnd
      local inset = Instance.new("UIPadding")
      inset.PaddingLeft = UDim.new(0, Spec.DROPDOWN_PAD)
      inset.PaddingRight = UDim.new(0, Spec.DROPDOWN_PAD)
      inset.Parent = optionButton
      optionButton.Size = UDim2.new(1, 0, 0, Spec.CONTROL_H)
      options[optionButton] = option
      optionButton.Visible = string.find(string.lower(tostring(option)), query, 1, true) ~= nil
      local disabled = config.DisabledValues and table.find(config.DisabledValues, option)
      if disabled then optionButton.TextTransparency = 0.6 end
      corner(optionButton, theme.RadiusTable.Control)
      stroke(optionButton)
      optionButton.Parent = list
      connectClick(listCtx, optionButton, function()
        if disabled then return end
        if not handle._enabled then return end
        if multi then
          local selected = {}
          if type(handle.Value) == "table" then
            for _, item in ipairs(handle.Value) do
              selected[#selected + 1] = item
            end
          end
          local foundAt
          for index, item in ipairs(selected) do
            if item == option then foundAt = index end
          end
          if foundAt then
            table.remove(selected, foundAt)
          else
            selected[#selected + 1] = option
          end
          handle:SetValue(selected)
        else
          handle:SetValue(option)
        end
      end)
    end
  end
  local function apply(value)
    if not multi and config.Normalize then value = config.Normalize(value) end
    local chosen
    if multi then
      if type(value) ~= "table" then return false end
      chosen = {}
      local selected = {}
      for _, option in ipairs(value) do
        if known[option] and not chosen[option] then
          chosen[option] = true
          selected[#selected + 1] = option
        end
      end
      value = selected
    elseif #currentValues > 0 and not known[value] then
      warn("[ExodusUi] Dropdown '" .. id .. "': valor fora da lista, ignorado.")
      return false
    end
    local active = handle._accent or theme.DropdownSelected
    local ink = Theme.foreground(active)
    for item, option in pairs(options) do
      local selected = if multi then chosen[option] else option == value
      ctx.motion:to(item, { BackgroundColor3 = selected and active or theme.DropdownOption }, not opened and 0 or nil)
      item.TextColor3 = Spec.textColor(item, selected and ink or theme.DropdownOptionText)
    end
    buttonLabel.Text = displayText(value)
    return true, value
  end
  local defaultValue = config.Default
  if multi then
    defaultValue = type(defaultValue) == "table" and defaultValue or {}
  elseif defaultValue == nil then
    defaultValue = currentValues[1]
  end
  handle = newHandle(ctx, id, "Dropdown", defaultValue, apply, card, title)
  if not registerOrWarn(ctx, id, handle, card) then return nil end
  handle._onLock = function() expand(false) end
  function handle:SetValues(newValues)
    if type(newValues) ~= "table" then newValues = {} end
    indexValues(newValues)
    rebuildList()
    if multi then
      handle:SetValue(handle.Value)
    elseif known[handle.Value] then
      apply(handle.Value)
    else
      handle:SetValue(currentValues[1])
    end
  end
  rebuildList()
  apply(handle.Value)
  if type(config.Callback) == "function" then handle:OnChanged(config.Callback) end
  connectClick(ctx, button, function()
    if handle._enabled then expand(not opened) end
  end)
  ctx.paints[#ctx.paints + 1] = function()
    button.BackgroundColor3 = Theme.current.DropdownFrame
    buttonLabel.TextColor3 = Spec.textColor(buttonLabel, Theme.current.DropdownOptionText)
    list.BackgroundColor3 = Theme.current.DropdownHolder
  end
  return handle
end

return Elements
