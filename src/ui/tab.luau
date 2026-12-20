--!optimize 2
-- Tab, Section, Group e Row da ExodusUi.
-- Tab cria o botao da nav + a pagina. Section/Group/Row agrupam elementos.

local Spec = require(script.Parent.Parent.foundation.spec)
local Elements = require(script.Parent.elements)

local Scope = require(script.Parent.Parent.core.scope)

local Motion = require(script.Parent.Parent.core.motion)
local Layout = require(script.Parent.layout)
local Controls = require(script.Parent.controls)
local Tab = {}

local function makeContainer(parent, inset)
  local container = Instance.new("Frame")
  container.Name = "Container"
  container.LayoutOrder = 1
  container.BackgroundTransparency = 1
  container.AutomaticSize = Enum.AutomaticSize.Y
  container.Size = UDim2.new(1, 0, 0, 0)
  Layout.stack(container)
  if inset then Layout.padding(container, Spec.BRANCH_INSET, Spec.BRANCH_PADDING) end
  container.Parent = parent
  return container
end

-- Devolve um objeto com todos os Add* apontando para `parent`.
local function makeAdder(ctx, parent)
  local adder = {}
  local order = 0
  local entries = {}
  local query = ""
  local theme = ctx.theme
  local visibilityMotion = Motion.new(ctx.lifetime, ctx.animations)
  local function onScreen(instance)
    local node = instance
    while node and node:IsA("GuiObject") do
      if not node.Visible then return false end
      node = node.Parent
    end
    return true
  end
  local function applyFilter(entry, animated)
    if entry.Removing then return end
    local matches = query == "" or not entry.Title or entry.Title.Text:lower():find(query, 1, true) ~= nil
    local show = entry.Visible and matches
    if show == entry.Target then return end
    entry.Target = show
    if entry.Root.Visible ~= show or entry.Root:FindFirstChild("Reveal") then
      Motion.reveal(visibilityMotion, entry.Root, show, nil, not animated or not onScreen(entry.Root.Parent))
    end
  end
  function adder:SetFilter(text)
    query = string.lower(tostring(text or ""))
    for _, entry in pairs(entries) do applyFilter(entry) end
  end

  for _, kind in ipairs({
    "Checkbox", "Stepper", "Toggle", "Slider", "Input", "Number", "Dropdown", "Segmented", "RateSelector",
    "Rate", "Colorpicker", "Keybind", "Readout", "ProgressBar", "Button", "Label", "Paragraph",
    "Display", "Alert", "Divider", "Image", "Spacer",
  }) do
    local create = Elements["add" .. kind]
    adder["Add" .. kind] = function(_, ...) return create(ctx, parent, ...) end
  end
  function adder:AddRow()
    if ctx.lifetime._destroyed then return nil end
    local row = Tab.createRow(ctx, parent)
    order += 1
    row.Instance.LayoutOrder = order
    return row
  end
  -- Dois componentes no mesmo cartao, em slots esquerdo/direito.
  -- Algoritmo fixo (nada procedural): slot esquerdo ocupa a metade
  -- esquerda (0.5, -3px), slot direito a metade direita (0.5, +3px),
  -- gap fixo de CARD_GAP (6px) entre eles; ordem fixa (esquerdo,
  -- depois direito); altura do cartao = a do filho mais alto
  -- (AutomaticSize Y); UM contorno so, no cartao combinado; os
  -- componentes de dentro nao tem contorno proprio (mesma regra do
  -- AddInline/filhos). Uso:
  --   local pair = section:AddPair()
  --   pair.Left:AddRate("Rating", {...})
  --   pair.Right:AddToggle("Active", {...})
  function adder:AddPair()
    local pair = Instance.new("Frame")
    pair.Name = "Pair"
    pair.BackgroundColor3 = theme.Element
    pair.BackgroundTransparency = theme.TransparencyTable.Element or 0.1
    pair.BorderSizePixel = 0
    pair.AutomaticSize = Enum.AutomaticSize.Y
    local inRow = false
    pcall(function() inRow = parent:GetAttribute("InRow") == true end)
    pair.Size = inRow and UDim2.new(0.5, -4, 0, 0) or UDim2.new(1, 0, 0, 0)
    pair.Parent = parent
    Controls.corner(pair, theme.RadiusTable.Card)
    Motion.outline(pair, theme.Outline)
    local function slot(anchorX, offsetX)
      local frame = Instance.new("Frame")
      frame.Name = "Slot"
      frame.BackgroundTransparency = 1
      frame.AutomaticSize = Enum.AutomaticSize.Y
      frame.Position = UDim2.new(anchorX, offsetX, 0, 0)
      frame.Size = UDim2.new(0.5, -3, 0, 0)
      frame.Parent = pair
      return frame
    end
    -- Dentro do par, os componentes nao tem contorno proprio.
    local slotCtx = Scope.attach(ctx, pair)
    slotCtx.noCardOutline = true
    local leftSlot, rightSlot = slot(0, 0), slot(.5, 3)
    leftSlot.LayoutOrder, rightSlot.LayoutOrder = 1, 2
    Layout.stack(leftSlot)
    Layout.stack(rightSlot)
    local stacking = Layout.stack(pair)
    local function flow()
      local compact = pair.AbsoluteSize.X < 420
      stacking.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
      local width = compact and UDim2.fromScale(1, 0) or UDim2.new(.5, -3, 0, 0)
      leftSlot.Size, rightSlot.Size = width, width
    end
    slotCtx.lifetime:connect(pair:GetPropertyChangedSignal("AbsoluteSize"), flow)
    flow()
    local left = makeAdder(slotCtx, leftSlot)
    local right = makeAdder(slotCtx, rightSlot)
    local handle = { Instance = pair, Left = left, Right = right }
    function handle:Destroy() pcall(function() pair:Destroy() end) end
    return handle
  end
  -- Attach the same lazy children API to every element, including nested rows.
  for name, create in pairs(table.clone(adder)) do
    if name:sub(1,3) ~= "Add" or name == "AddRow" then continue end
    adder[name] = function(self,...)
      if ctx.lifetime._destroyed then return nil end
      local args = table.pack(...)
      local options = args.n == 2 and args[2] or nil
      if options ~= nil and type(options) ~= "table" then
        warn("[ExodusUi] Configuração inválida em " .. name)
        return nil
      end
      local handle = create(self,...)
      if not handle then return nil end
      local card = handle.Instance
      order += 1
      card.LayoutOrder = order
      local title = card:FindFirstChild("Title")
      local entry = { Root = card, Visible = card.Visible, Target = card.Visible, Title = title }
      entries[card] = entry
      card.Destroying:Connect(function() entries[card] = nil end)
      function handle:SetOrder(nextOrder)
        if type(nextOrder) ~= "number" or not (math.abs(nextOrder) < math.huge) or not card.Parent then return false end
        entry.Root.LayoutOrder = math.floor(nextOrder)
        return true
      end
      function handle:SetVisible(show)
        if not card.Parent then return end
        entry.Visible = show ~= false
        applyFilter(entry, true)
      end
      function handle:Remove()
        if entry.Removing or not card.Parent then return end
        entry.Removing = true
        if onScreen(entry.Root) then
          Motion.reveal(visibilityMotion, entry.Root, false, function() self:Destroy() end)
        else
          self:Destroy()
        end
      end
      local setTitle = handle.SetTitle
      if setTitle then
        function handle:SetTitle(text)
          if not card.Parent then return false end
          local result = setTitle(self, text)
          applyFilter(entry)
          return result
        end
      end
      applyFilter(entry)
      if card:IsA("Frame") and card.BackgroundTransparency < 1 and onScreen(card) then
        local resting = card.BackgroundTransparency
        visibilityMotion:to(card, { BackgroundTransparency = math.min(1, resting + .22) }, 0)
        visibilityMotion:to(card, { BackgroundTransparency = resting }, Motion.Duration.Control)
      end
      local description = card:FindFirstChild("Description")
      if title and (not description or not description.Visible) and card.Size.Y.Offset == Spec.CARD_H
        and not card:FindFirstChild("Content") and not card:FindFirstChild("Bar") then
        title.Position = UDim2.fromOffset(12,13)
      end
      local config = type(args[2]) == "table" and args[2] or args[1]
      if type(config) == "table" and config.Locked and handle.SetLocked then handle:SetLocked(true) end
      function handle:SetTextColor(color, role) Spec.setTextColor(card, color, role) end
      if type(config) == "table" then
        if config.TextColor then handle:SetTextColor(config.TextColor) end
        if config.TitleColor then handle:SetTextColor(config.TitleColor, "Title") end
        if config.DescriptionColor then handle:SetTextColor(config.DescriptionColor, "Description") end
      end
      local folded, inline, combined, wrapper, branch, expansion
      local function ensureWrapper()
        if wrapper then return end
        wrapper = Instance.new("Frame")
        wrapper.Name = "Branch"
        wrapper.BackgroundTransparency = 1
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, 0)
        wrapper.Visible = card.Visible
        wrapper.LayoutOrder = card.LayoutOrder
        Layout.stack(wrapper)
        wrapper.Parent = parent
        card.Size = UDim2.new(1, 0, card.Size.Y.Scale, card.Size.Y.Offset)
        card.LayoutOrder = 0
        card.Visible = true
        card.Parent = wrapper
        branch = Scope.attach(ctx, wrapper)
        entry.Root = wrapper
        entry.Target = nil
        branch.lifetime:connect(card.Destroying, function() if wrapper.Parent then wrapper:Destroy() end end)
        local destroy = handle.Destroy
        function handle:Destroy()
          branch.lifetime:destroy()
          destroy(self)
          wrapper:Destroy()
        end
        applyFilter(entry)
      end
      local function childContainer(alwaysVisible, parents, body)
        body = body or makeContainer(wrapper, true)
        if alwaysVisible then
          body.Name = "InlineChildren"
          body.LayoutOrder = 4
        end
        local containerHandles = {}
        local childCtx = Scope.attach(branch, body)
        childCtx.noCardOutline = true
        if not alwaysVisible then
          childCtx.registerCallback = function(childHandle, life)
            containerHandles[childHandle] = true
            life:onDestroy(function() containerHandles[childHandle] = nil end)
            if handle._locked then childHandle:_setParentLocked(true) end
          end
        else
          childCtx.registerCallback = nil
        end
        local children = makeAdder(childCtx, body)
        children._handles = containerHandles
        children.Instance = body
        local owners = { handle }
        function children:GetParents() return table.clone(owners) end
        function children:AddParent(owner)
          if type(owner) == "table" and owner.Instance and not table.find(owners, owner) then
            owners[#owners + 1] = owner
          end
        end
        for _, owner in ipairs(parents or {}) do children:AddParent(owner) end
        return children
      end
      -- Bloco combinado: o wrapper vira o cartao visual (fundo +
      -- contorno) e o filho renderiza DENTRO dele, com o pai crescendo
      -- pra baixo igual dropdown. Vale para os dois tipos de filho,
      -- sempre, sem variacao solta: o dobravel abre/fecha dentro do
      -- pai; o sempre visivel fica sempre aberto dentro do pai.
      local combinedStyled = false
      local combinedSeam = false
      local function ensureCombined(withSeam)
        if not combinedStyled then
          combinedStyled = true
          wrapper.BackgroundColor3 = theme.Element
          wrapper.BackgroundTransparency = theme.TransparencyTable.Element
          Controls.corner(wrapper, theme.RadiusTable.Card)
          -- Dentro de um par (ou outro container sem contorno), o
          -- contorno do cartao combinado ja cobre: o wrapper nao ganha
          -- contorno proprio.
          local edge
          if not ctx.noCardOutline then edge = Motion.outline(wrapper, theme.Outline) end
          branch.paints[1] = function()
            local locked = card:GetAttribute("Locked") == true
            wrapper.BackgroundColor3 = theme.Element
            wrapper.BackgroundTransparency = theme.TransparencyTable.Element
            if edge then
              edge.Color = theme.Outline
              edge.Transparency = locked and 0.75 or 0.46
            end
            card.BackgroundTransparency = 1
            local cardEdge = card:FindFirstChildOfClass("UIStroke")
            if cardEdge then cardEdge.Transparency = 1 end
          end
          wrapper:SetAttribute("NoOutline", ctx.noCardOutline == true)
          card:SetAttribute("CombinedCard", true)
          card.BackgroundTransparency = 1
          local cardEdge = card:FindFirstChildOfClass("UIStroke")
          if cardEdge then cardEdge.Transparency = 1 end
        end
        if withSeam and not combinedSeam then
          combinedSeam = true
          local seam = Instance.new("Frame")
          seam.Name = "InlineDivider"
          seam.BackgroundColor3 = theme.Divider
          seam.BackgroundTransparency = theme.TransparencyTable.Divider
          seam.BorderSizePixel = 0
          seam.LayoutOrder = 1
          seam.Size = UDim2.new(1, 0, 0, 1)
          seam.Parent = wrapper
        end
      end
      function handle:AddInline()
        if not card.Parent then return nil end
        ensureWrapper()
        if combined then return combined end
        ensureCombined(true)
        combined = childContainer(true)
        combined.Instance.Name = "InlineControls"
        combined.Instance.LayoutOrder = 2
        return combined
      end
      function handle:IsExpanded() return expansion ~= nil and expansion:IsOpen() end
      function handle:AddChildren(options)
        if not card.Parent then return nil end
        options = options or {}
        ensureWrapper()
        if options.AlwaysVisible then
          -- Sempre visivel renderiza DENTRO do cartao do pai, igual o
          -- dobravel: o pai cresce pra baixo, sem variacao solta. So
          -- muda a renderizacao; continua sempre visivel e podendo
          -- pertencer a mais de uma opcao.
          ensureCombined(true)
          inline = inline or childContainer(true, options.Parents)
          return inline
        end
        ensureCombined(false)
        if folded then return folded end
        local header = card
        if handle.Kind == "Label" or handle.Kind == "Divider" then
          header = Instance.new("Frame")
          header.Name = "BranchHeader"
          header.BackgroundTransparency = 1
          header.AutomaticSize = Enum.AutomaticSize.Y
          header.Size = UDim2.new(1, 0, 0, Spec.HIT)
          header.LayoutOrder = 0
          header.Parent = wrapper
          card.Parent = header
          card.Size = UDim2.new(1, -Spec.HIT, 0, handle.Kind == "Label" and Spec.HIT or 1)
          card.Position = UDim2.fromOffset(Spec.HIT, handle.Kind == "Label" and 0 or math.floor(Spec.HIT / 2))
          if handle.Kind == "Divider" then
            card.BackgroundTransparency = theme.TransparencyTable.Divider
            card.BackgroundColor3 = theme.Divider
          end
        end
        expansion = Layout.expander(branch, wrapper, "Children", 3, options.Expanded == true)
        expansion:Bind(header)
        card:SetAttribute("ExpandInset", Spec.HIT - 4)
        for _, child in ipairs(card:GetChildren()) do
          if child:IsA("GuiObject") and (child.Name == "Title" and not card:GetAttribute("ManagesExpandTitle")
            or child.Name == "Button" or child.Name == "OpenColor"
            or child.Name == "Bar" or (child.Name == "Content" and not card:GetAttribute("ManagesExpandContent"))) then
            child.Position += UDim2.fromOffset(Spec.HIT - 4, 0)
            child.Size -= UDim2.fromOffset(Spec.HIT - 4, 0)
          end
        end
        folded = childContainer(false, nil, expansion.Body)
        handle._foldedChildren = folded._handles
        function handle:SetExpanded(show) expansion.SetOpen(show) end
        return folded
      end
      return handle
    end
  end
  return adder
end

function Tab.createRow(ctx, parent)
  local row = Instance.new("Frame")
  row.Name = "Row"
  row.BackgroundTransparency = 1
  row.AutomaticSize = Enum.AutomaticSize.Y
  row.Size = UDim2.new(1, 0, 0, Spec.CARD_H)
  row.Parent = parent
  ctx = Scope.attach(ctx, row)
  row:SetAttribute("InRow", true)
  local layout = Instance.new("UIListLayout")
  layout.FillDirection = Enum.FillDirection.Horizontal
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, Spec.CARD_GAP)
  layout.Wraps = true
  layout.Parent = row
  local function fit()
    local compact = row.AbsoluteSize.X < 420
    layout.FillDirection = compact and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
    for _, child in ipairs(row:GetChildren()) do
      if child:IsA("GuiObject") then
        child.Size = UDim2.new(compact and 1 or .5, compact and 0 or -3, child.Size.Y.Scale, child.Size.Y.Offset)
      end
    end
  end
  ctx.lifetime:connect(row:GetPropertyChangedSignal("AbsoluteSize"), fit)
  ctx.lifetime:connect(row.ChildAdded, fit)
  fit()
  local rowHandle = makeAdder(ctx, row)
  rowHandle.Instance = row
  rowHandle.Kind = "Row"
  function rowHandle:Destroy()
    ctx.lifetime:destroy()
    pcall(function()
      row:Destroy()
    end)
  end
  return rowHandle
end

local function createBlock(ctx, parent, config, section)
  local theme = ctx.theme
  local root = Instance.new("Frame")
  root.Name = section and "Section" or "Group"
  root.BackgroundColor3 = theme.Surface
  root.BackgroundTransparency = section and 1 or .14
  root.BorderSizePixel = 0
  root.AutomaticSize = Enum.AutomaticSize.Y
  root.Size = UDim2.new(1, 0, 0, 0)
  root.Parent = parent
  ctx = Scope.attach(ctx, root)
  Layout.stack(root)
  if not section then
    Layout.padding(root, Spec.BRANCH_PADDING, Spec.BRANCH_PADDING)
    Controls.corner(root, theme.RadiusTable.Card)
  end
  local edge = not section and Motion.outline(root, theme.Outline) or nil
  local header = Instance.new("Frame")
  header.Name = "GroupHeader"
  header.BackgroundTransparency = 1
  header.AutomaticSize = Enum.AutomaticSize.Y
  header.Size = UDim2.new(1, 0, 0, config.Collapsible and Spec.HIT or 20)
  header.Parent = root
  local title = Instance.new("TextLabel")
  title.Name = section and "Heading" or "Title"
  title.BackgroundTransparency = 1
  title.Text = config.Title or ""
  title.TextWrapped = true
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.AutomaticSize = Enum.AutomaticSize.Y
  title.TextSize = section and Spec.SECTION_TEXT_SIZE + 1 or Spec.TEXT.control
  title.Font = Enum.Font.GothamBold
  title.Size = UDim2.new(1, 0, 0, config.Collapsible and Spec.HIT or 20)
  header.Visible = config.Collapsible or title.Text ~= ""
  if config.Collapsible then
    title.Position = UDim2.fromOffset(Spec.HIT, 0)
    title.Size = UDim2.new(1, -Spec.HIT, 0, Spec.HIT)
  end
  title.Parent = header
  local expansion = Layout.expander(ctx, root, "GroupBody", 2, not config.Collapsed, section or not config.Collapsible)
  if config.Collapsible then
    expansion:Bind(header)
    ctx.noCardOutline = true
  end
  local function paint()
    title.TextColor3 = Spec.textColor(title, section and theme.TextMuted or theme.Text)
    root.BackgroundColor3 = theme.Surface
    if edge then edge.Color = theme.Outline end
  end
  ctx.paints[1] = paint
  paint()

  local handle = makeAdder(ctx, expansion.Body)
  handle.Instance = root
  handle.Kind = section and "Section" or "Group"
  function handle:SetCollapsed(collapse) expansion.SetOpen(not collapse) end
  function handle:IsCollapsed() return not expansion:IsOpen() end
  function handle:SetVisible(show) root.Visible = show ~= false end
  function handle:SetOrder(order)
    if type(order) == "number" and math.abs(order) < math.huge then root.LayoutOrder = math.floor(order) end
  end
  function handle:SetTextColor(color, role) Spec.setTextColor(root, color, role) end
  function handle:SetTitle(text)
    title.Text = tostring(text or "")
    header.Visible = config.Collapsible or title.Text ~= ""
  end
  function handle:Destroy()
    ctx.lifetime:destroy()
    root:Destroy()
  end
  if config.TextColor then handle:SetTextColor(config.TextColor) end
  return handle
end

function Tab.createGroup(ctx, parent, config)
  return createBlock(ctx, parent, config or {}, false)
end

function Tab.createSection(ctx, parent, title)
  return createBlock(ctx, parent, type(title) == "table" and title or { Title = title }, true)
end

-- Cria uma Tab: botao da nav + pagina. `navButton` e criado pela Window.
function Tab.create(ctx, pageParent, navButton, config)
  config = config or {}
  local theme = ctx.theme
  local page = Instance.new("ScrollingFrame")
  page.Name = "Page"
  page.BackgroundTransparency = 1
  page.BorderSizePixel = 0
  page.ScrollBarThickness = Spec.SCROLLBAR
  page.ScrollBarImageColor3 = theme.Scrollbar
  page.AutomaticCanvasSize = Enum.AutomaticSize.Y
  page.CanvasSize = UDim2.new(0, 0, 0, 0)
  page.ScrollingDirection = Enum.ScrollingDirection.Y
  page.Size = UDim2.fromScale(1, 1)
  page.Visible = false
  page.Parent = pageParent
  ctx = Scope.attach(ctx, page)
  ctx.paints[1] = function() page.ScrollBarImageColor3 = theme.Scrollbar end
  local body = Layout.scroll(page, ctx.lifetime, Spec.BLOCK_GAP, Spec.PAD)
  local header = Instance.new("Frame")
  header.Name = "PageHeader"
  header.BackgroundTransparency = 1
  header.Size = UDim2.fromScale(1, 0)
  header.AutomaticSize = Enum.AutomaticSize.Y
  header.LayoutOrder = -2
  Layout.stack(header, 3)
  Layout.padding(header, Spec.BRANCH_INSET, 4)
  header.Parent = body

  local function heading(name,text,order,size,font)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.LayoutOrder = order
    label.BackgroundTransparency = 1
    label.Text = text
    label.Font = font
    label.TextSize = size
    label.TextXAlignment = Enum.TextXAlignment.Left
    local token = name == "PageTitle" and "PageTitle" or "TextMuted"
    label.TextColor3 = Spec.textColor(label, theme[token])
    label.Size = UDim2.new(1,0,0,size+4)
    label.TextWrapped = true
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.Parent = header
    local function paint()
      label.TextColor3 = Spec.textColor(label, theme[token])
      if name == "PageDescription" then label.TextTransparency = theme.TransparencyTable.PageDescription end
    end
    ctx.paints[1] = paint
    paint()
    return label
  end
  local pageTitle = heading("PageTitle",config.Title or "Tab",-2,17,Enum.Font.GothamBold)
  local description = heading("PageDescription", config.Description or "", -1, Spec.TEXT.body, Enum.Font.Gotham)
  description.Visible = description.Text ~= ""
  local tab = {}
  tab.Instance = page
  function tab:SetTextColor(color, role)
    Spec.setTextColor(page, color, role)
    Spec.setTextColor(navButton, color, role)
  end
  if config.TextColor then tab:SetTextColor(config.TextColor) end
  if config.TitleColor then tab:SetTextColor(config.TitleColor, "PageTitle") end
  if config.DescriptionColor then tab:SetTextColor(config.DescriptionColor, "PageDescription") end
  tab.NavButton = navButton
  tab.Title = config.Title or "Tab"
  local destroyed = false
  ctx.lifetime:onDestroy(function()
    destroyed = true
    if navButton then navButton:Destroy() end
    local window = ctx.window
    local index = table.find(window._tabs, tab)
    if index then table.remove(window._tabs, index) end
    if not window._destroyed then window:_headers() end
    if window._selectedTab == tab then
      window._selectedTab = nil
      if not window._destroyed then
        for _, other in ipairs(window._tabs) do
          if other.NavButton.Visible then
          window:SelectTab(other)
          break
        end
        end
      end
    end
  end)

  function tab:AddSection(title)
    if destroyed then return nil end
    return Tab.createSection(ctx, body, title)
  end
  function tab:AddGroup(config)
    if destroyed then return nil end
    return Tab.createGroup(ctx, body, config)
  end
  function tab:Select()
    if ctx.window and ctx.window.SelectTab then
      ctx.window:SelectTab(tab)
    end
  end
  function tab:SetTitle(text)
    tab.Title = text or ""
    pageTitle.Text = tab.Title
    if navButton then
      local label = navButton:FindFirstChild("Title")
      if label then
        label.Text = tab.Title
      end
    end
  end
  function tab:SetDescription(text)
    description.Text = tostring(text or "")
    description.Visible = description.Text ~= ""
  end
  function tab:SetOrder(order)
    if type(order) == "number" and math.abs(order) < math.huge then navButton.LayoutOrder = math.floor(order) end
  end
  function tab:SetIcon(icon)
    if destroyed or not navButton or (icon ~= nil and icon ~= false and type(icon) ~= "string") then return false end
    if tab.Header == "Info" and not icon then icon = "exodus.information" end
    tab.Icon = icon
    local previous = navButton:FindFirstChild("IconHolder")
    if previous then previous:Destroy() end

    local hasIcon = false
    if icon then
      local holder = Instance.new("Frame")
      holder.Name = "IconHolder"
      holder.BackgroundTransparency = 1
      holder.AnchorPoint = Vector2.new(0, 0.5)
      holder.Position = UDim2.new(0, 10, 0.5, 0)
      holder.Size = UDim2.fromOffset(18, 18)
      hasIcon = ctx.assets.createIcon(holder, icon) ~= nil
      if hasIcon then holder.Parent = navButton else holder:Destroy() end
    end

    local label = navButton:FindFirstChild("Title")
    if label then
      local inset = hasIcon and 34 or 10
      label.Position = UDim2.fromOffset(inset, 0)
      label.Size = UDim2.new(1, -inset - 8, 1, 0)
    end
    ctx.window:_headers()
    return true
  end
  function tab:SetVisible(visible)
    local show = visible ~= false
    if navButton then
      navButton.Visible = show
      ctx.window:_headers()
    end
    if not show then
      page.Visible = false
      if ctx.window._selectedTab == tab then
        ctx.window._selectedTab = nil
        for _, other in ipairs(ctx.window._tabs) do
          if other.NavButton.Visible then
            other:Select()
            break
          end
        end
      end
    elseif not ctx.window._selectedTab then tab:Select() end
  end
  function tab:Destroy()
    if destroyed then
      return
    end
    destroyed = true
    ctx.lifetime:destroy()
    pcall(function()
      page:Destroy()
    end)
    if navButton then
      pcall(function()
        navButton:Destroy()
      end)
    end
  end
  return tab
end

return Tab
