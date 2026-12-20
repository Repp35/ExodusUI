--!optimize 2
-- Tab, Section, Group e Row da ExodusUi.
-- Tab cria o botao da nav + a pagina. Section/Group/Row agrupam elementos.

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Elements = require(script.Parent.elements)

local Scope = require(script.Parent.Parent.core.scope)

local Motion = require(script.Parent.Parent.core.motion)
local Tab = {}

local function stack(root)
  local layout = Instance.new("UIListLayout")
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, Spec.CARD_GAP)
  layout.Parent = root
end

local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end

local function stroke(parent, color)
  return Motion.outline(parent, color or Theme.current.Outline)
end

-- Container com lista vertical de elementos.
local function makeContainer(parent, fade)
  local container = Instance.new(fade and "CanvasGroup" or "Frame")
  container.Name = "Container"
  container.LayoutOrder = 1
  container.BackgroundTransparency = 1
  container.AutomaticSize = Enum.AutomaticSize.Y
  container.Size = UDim2.new(1, 0, 0, 0)
  container.Parent = parent
  local layout = Instance.new("UIListLayout")
  layout.SortOrder = Enum.SortOrder.LayoutOrder
  layout.Padding = UDim.new(0, Spec.CARD_GAP)
  layout.Parent = container
  return container
end

-- Devolve um objeto com todos os Add* apontando para `parent`.
local function makeAdder(ctx, parent)
  local adder = {}
  local order = 0
  local unfiltered = setmetatable({}, { __mode = "k" })
  function adder:AddCheckbox(id, config)
    return Elements.addCheckbox(ctx, parent, id, config)
  end
  function adder:AddStepper(id, config)
    return Elements.addStepper(ctx, parent, id, config)
  end
  function adder:SetFilter(query)
    query = string.lower(tostring(query or ""))
    for _, child in ipairs(parent:GetChildren()) do
      if child:IsA("GuiObject") then
        local title = (child:FindFirstChild("Card") or child):FindFirstChild("Title")
        if title and title:IsA("TextLabel") then
          if unfiltered[child] == nil then unfiltered[child] = child.Visible end
          child.Visible = unfiltered[child] and (query == "" or string.find(string.lower(title.Text), query, 1, true) ~= nil)
          if query == "" then unfiltered[child] = nil end
        end
      end
    end
  end
  function adder:AddToggle(id, config)
    return Elements.addToggle(ctx, parent, id, config)
  end
  function adder:AddSlider(id, config)
    return Elements.addSlider(ctx, parent, id, config)
  end
  function adder:AddInput(id, config)
    return Elements.addInput(ctx, parent, id, config)
  end
  function adder:AddNumber(id, config)
    return Elements.addNumber(ctx, parent, id, config)
  end
  function adder:AddDropdown(id, config)
    return Elements.addDropdown(ctx, parent, id, config)
  end
  function adder:AddSegmented(id, config)
    return Elements.addSegmented(ctx, parent, id, config)
  end
  function adder:AddRateSelector(id, config)
    return Elements.addRateSelector(ctx, parent, id, config)
  end
  function adder:AddRate(id, config)
    return Elements.addRate(ctx, parent, id, config)
  end
  function adder:AddColorpicker(id, config)
    return Elements.addColorpicker(ctx, parent, id, config)
  end
  function adder:AddKeybind(id, config)
    return Elements.addKeybind(ctx, parent, id, config)
  end
  function adder:AddReadout(id, config)
    return Elements.addReadout(ctx, parent, id, config)
  end
  function adder:AddProgressBar(id, config)
    return Elements.addProgressBar(ctx, parent, id, config)
  end
  function adder:AddButton(config)
    return Elements.addButton(ctx, parent, config)
  end
  function adder:AddLabel(config)
    return Elements.addLabel(ctx, parent, config)
  end
  function adder:AddParagraph(config)
    return Elements.addParagraph(ctx, parent, config)
  end
  function adder:AddDisplay(config)
    return Elements.addDisplay(ctx, parent, config)
  end
  function adder:AddAlert(config)
    return Elements.addAlert(ctx, parent, config)
  end
  function adder:AddDivider()
    return Elements.addDivider(ctx, parent)
  end
  function adder:AddImage(config)
    return Elements.addImage(ctx, parent, config)
  end
  function adder:AddSpacer(config)
    return Elements.addSpacer(ctx, parent, config)
  end
  function adder:AddRow()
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
    pair.BackgroundColor3 = Theme.current.Element
    pair.BackgroundTransparency = Theme.current.TransparencyTable.Element or 0.1
    pair.BorderSizePixel = 0
    pair.AutomaticSize = Enum.AutomaticSize.Y
    local inRow = false
    pcall(function() inRow = parent:GetAttribute("InRow") == true end)
    pair.Size = inRow and UDim2.new(0.5, -4, 0, 0) or UDim2.new(1, 0, 0, 0)
    pair.Parent = parent
    corner(pair, Theme.current.RadiusTable.Card or 10)
    stroke(pair)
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
    local slotCtx = table.clone(ctx)
    slotCtx.noCardOutline = true
    local left = makeAdder(slotCtx, slot(0, 0))
    local right = makeAdder(slotCtx, slot(0.5, 3))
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
      local handle = create(self,...)
      if not handle then return nil end
      local card = handle.Instance
      order += 1
      card.LayoutOrder = order
      local title = card:FindFirstChild("Title")
      if title and not card:FindFirstChild("Description") and card.Size.Y.Offset == Spec.CARD_H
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
      local expanded = false
      local folded, inline, combined, wrapper, branch, motion
      local function ensureWrapper()
        if wrapper then return end
        wrapper = Instance.new("Frame")
        wrapper.Name = "Branch"
        wrapper.BackgroundTransparency = 1
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, 0)
        wrapper.Visible = card.Visible
        wrapper.LayoutOrder = card.LayoutOrder
        stack(wrapper)
        wrapper.Parent = parent
        card.Size = UDim2.new(1, 0, card.Size.Y.Scale, card.Size.Y.Offset)
        card.LayoutOrder = 0
        card.Visible = true
        card.Parent = wrapper
        branch = Scope.attach(ctx, wrapper)
        motion = Motion.new(branch.lifetime, ctx.animations)
        branch.lifetime:connect(card.Destroying, function() if wrapper.Parent then wrapper:Destroy() end end)
        local destroy = handle.Destroy
        function handle:Destroy()
          branch.lifetime:destroy()
          destroy(self)
          wrapper:Destroy()
        end
        function handle:SetVisible(show) Motion.reveal(motion, wrapper, show ~= false) end
      end
      local function childContainer(alwaysVisible, parents)
        local body = makeContainer(wrapper, not alwaysVisible and ctx.animations)
        body.Name = alwaysVisible and "InlineChildren" or "Children"
        body.LayoutOrder = alwaysVisible and 4 or 3
        body.Visible = alwaysVisible
        local indent = Instance.new("UIPadding")
        indent.PaddingLeft = UDim.new(0, 18)
        indent.PaddingRight = UDim.new(0, 18)
        -- Sem margem extra no fim: o gap entre o ultimo filho e o
        -- proximo componente e o CARD_GAP do layout da secao, igual ao
        -- gap entre quaisquer dois componentes.
        indent.PaddingTop = UDim.new(0, 0)
        indent.PaddingBottom = UDim.new(0, 0)
        indent.Parent = body
        -- Filhos de verdade (os de dentro, abertos pelo `^`): quando o
        -- pai e trancado, eles trancam junto. Os sempre-visiveis podem
        -- pertencer a mais de um pai e ficam como estao.
        local containerHandles = {}
        local childCtx = table.clone(branch)
        -- Filhos nao tem contorno proprio: o contorno do pai (o bloco
        -- combinado) ja cobre. Vale para o dobravel e o sempre visivel.
        childCtx.noCardOutline = true
        if not alwaysVisible then
          childCtx.registerCallback = function(childHandle)
            containerHandles[#containerHandles + 1] = childHandle
            if handle._locked then
              childHandle._lockedByParent = true
              childHandle:SetLocked(true)
            end
          end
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
          wrapper.BackgroundColor3 = Theme.current.Element
          wrapper.BackgroundTransparency = Theme.current.TransparencyTable.Element
          corner(wrapper, Theme.current.RadiusTable.Card)
          -- Dentro de um par (ou outro container sem contorno), o
          -- contorno do cartao combinado ja cobre: o wrapper nao ganha
          -- contorno proprio.
          local edge
          if not ctx.noCardOutline then edge = stroke(wrapper) end
          branch.paints[1] = function()
            local locked = card:GetAttribute("Locked") == true
            wrapper.BackgroundColor3 = Theme.current.Element
            wrapper.BackgroundTransparency = Theme.current.TransparencyTable.Element
            if edge then
              edge.Color = Theme.current.Outline
              edge.Transparency = locked and 0.75 or 0.46
            end
            card.BackgroundTransparency = 1
            local cardEdge = card:FindFirstChildOfClass("UIStroke")
            if cardEdge then cardEdge.Transparency = 1 end
          end
          card:SetAttribute("CombinedCard", true)
          card.BackgroundTransparency = 1
          local cardEdge = card:FindFirstChildOfClass("UIStroke")
          if cardEdge then cardEdge.Transparency = 1 end
        end
        if withSeam and not combinedSeam then
          combinedSeam = true
          local seam = Instance.new("Frame")
          seam.Name = "InlineDivider"
          seam.BackgroundColor3 = Theme.current.Divider
          seam.BackgroundTransparency = Theme.current.TransparencyTable.Divider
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
      function handle:IsExpanded() return expanded end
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
        local life = branch.lifetime
        local arrow = Instance.new("TextButton")
        arrow.Name = "Expand"
        arrow.Text = ""
        arrow.BackgroundTransparency = 1
        arrow.Size = UDim2.fromOffset(40,40)
        arrow.Position = UDim2.fromOffset(0,2)
        if handle.Kind == "Label" or handle.Kind == "Divider" then
          card.Size = UDim2.new(1, 0, 0, Spec.CARD_H)
          if handle.Kind == "Label" then
            local pad = Instance.new("UIPadding")
            pad.PaddingLeft = UDim.new(0,42)
            pad.Parent = card
            arrow.Position = UDim2.fromOffset(-42,2)
          else
            local line = Instance.new("Frame")
            line.BorderSizePixel = 0
            line.BackgroundColor3 = Theme.current.Divider
            line.Position = UDim2.fromOffset(42,22)
            line.Size = UDim2.new(1,-42,0,1)
            line.Parent = card
            card.BackgroundTransparency = 1
          end
        end
        arrow.ZIndex = 5
        -- Sem contorno na seta: ela e so o chevron, o contorno ficaria
        -- uma caixa em volta dele. O giro do chevron ja mostra o estado.
        arrow:SetAttribute("FeedbackSurface", "None")
        arrow.Parent = card
        local icon = Instance.new("Frame")
        icon.BackgroundTransparency = 1
        icon.Position = UDim2.fromOffset(12,12)
        icon.Size = UDim2.fromOffset(16,16)
        icon.Parent = arrow
        Assets.createIcon(icon,"exodus.chevron")
        for _,child in ipairs(card:GetChildren()) do
          if child.Name == "Title" or child.Name == "Description" or child.Name == "Button" or child.Name == "OpenColor" or child.Name == "Rail" or child.Name == "Bar" or child.Name == "Content" or child.Name == "Stars" or (child.Name == "Segments" and handle.Kind == "RateSelector") then
            child.Position += UDim2.fromOffset(36,0)
            child.Size -= UDim2.fromOffset(36,0)
          end
        end
        folded = childContainer(false)
        handle._foldedChildren = folded._handles
        function handle:SetExpanded(show)
          show = show == true
          if expanded == show then return end
          expanded = show
          motion:to(icon, { Rotation = expanded and 180 or 0 })
          -- Abrir e fechar com a MESMA duracao e o MESMO movimento:
          -- a altura anima junto com o fade (antes a altura pulava
          -- aberta na hora e so o fade demorava para fechar).
          local body = folded.Instance
          body.ClipsDescendants = true
          local sizeConstraint = body:FindFirstChildOfClass("UISizeConstraint")
          if not sizeConstraint then
            sizeConstraint = Instance.new("UISizeConstraint")
            sizeConstraint.Name = "ExpandSize"
            sizeConstraint.MinSize = Vector2.new(0, 0)
            sizeConstraint.MaxSize = Vector2.new(math.huge, 0)
            sizeConstraint.Parent = body
          end
          local layout = body:FindFirstChildOfClass("UIListLayout")
          local contentHeight = 0
          if layout then
            local ok, size = pcall(function() return layout.AbsoluteContentSize end)
            if ok and size then contentHeight = size.Y or 0 end
          end
          if contentHeight <= 0 and layout then
            -- Sem layout medido ainda: soma a altura dos filhos.
            local padding = layout.Padding and layout.Padding.Offset or 0
            local total, count = 0, 0
            for _, child in ipairs(body:GetChildren()) do
              if child:IsA("GuiObject") and child.Size and child.Size.Y then
                total += child.Size.Y.Offset or 0
                count += 1
              end
            end
            if count > 0 then contentHeight = total + padding * (count - 1) end
          end
          if contentHeight <= 0 then
            contentHeight = body.AbsoluteSize and body.AbsoluteSize.Y or 0
          end
          if show then
            sizeConstraint.MaxSize = Vector2.new(math.huge, 0)
            body.Visible = true
            motion:to(sizeConstraint, { MaxSize = Vector2.new(math.huge, contentHeight) }, Motion.Duration.Surface)
          else
            motion:to(sizeConstraint, { MaxSize = Vector2.new(math.huge, 0) }, Motion.Duration.Surface)
          end
          Motion.reveal(motion, body, show)
        end
        life:connect(arrow.Activated,function() handle:SetExpanded(not expanded) end)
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
  layout.Parent = row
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

function Tab.createGroup(ctx, parent, config)
  config = config or {}
  local theme = Theme.current
  local group = Instance.new("Frame")
  group.Name = "Group"
  group.BackgroundColor3 = theme.Surface
  group.BackgroundTransparency = 0.2
  group.BorderSizePixel = 0
  group.AutomaticSize = Enum.AutomaticSize.Y
  group.Size = UDim2.new(1, 0, 0, 0)
  group.Parent = parent
  ctx = Scope.attach(ctx, group)
  stack(group)
  corner(group, theme.RadiusTable.Card or 10)
  local groupStroke = stroke(group)
  ctx.paints[1] = function()
    group.BackgroundColor3 = Theme.current.Surface
    groupStroke.Color = Theme.current.Outline
  end
  local groupPadding = Instance.new("UIPadding")
  groupPadding.PaddingTop = UDim.new(0, Spec.GAP)
  groupPadding.PaddingBottom = UDim.new(0, Spec.GAP)
  groupPadding.PaddingLeft = UDim.new(0, Spec.GAP)
  groupPadding.PaddingRight = UDim.new(0, Spec.GAP)
  groupPadding.Parent = group
  local title
  if config.Title then
    title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Text = config.Title
    title.TextColor3 = Spec.textColor(title, theme.Text)
    title.Font = Enum.Font.GothamMedium
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    -- Titulo do grupo quebra pra linha de baixo e o grupo cresce
    -- (AutomaticSize Y); nunca sai da tela.
    title.TextWrapped = true
    title.AutomaticSize = Enum.AutomaticSize.Y
    title.Size = UDim2.new(1, 0, 0, 18)
    title.Parent = group
  end
  local container = makeContainer(group,config.Collapsible and ctx.animations)
  -- Dentro de Group colapsavel, os componentes nao tem contorno
  -- proprio: o contorno do Group ja cobre.
  local adderCtx = ctx
  if config.Collapsible then
    adderCtx = table.clone(ctx)
    adderCtx.noCardOutline = true
  end
  local groupHandle = makeAdder(adderCtx, container)
  groupHandle.Instance = group
  groupHandle.Kind = "Group"
  local groupMotion = Motion.new(ctx.lifetime,ctx.animations)
  local collapsed = false
  local chevronIcon
  function groupHandle:SetCollapsed(value)
    collapsed = value == true
    -- Mesmo chevron do filho: gira conforme abre/fecha.
    if chevronIcon then
      groupMotion:to(chevronIcon, { Rotation = collapsed and 0 or 180 })
    end
    Motion.reveal(groupMotion,container,not collapsed)
  end
  function groupHandle:IsCollapsed() return collapsed end
  if config.Collapsible and title then
    local click = Instance.new("TextButton")
    click.BackgroundTransparency = 1
    click.Text = ""
    click.Size = UDim2.fromScale(1, 1)
    click.Name = "Collapse"
    -- Sem contorno: o botao e invisivel e do tamanho do titulo; o
    -- contorno ficaria desenhado em volta do texto.
    click:SetAttribute("FeedbackSurface", "None")
    click.Parent = title
    chevronIcon = Instance.new("Frame")
    chevronIcon.Name = "Chevron"
    chevronIcon.BackgroundTransparency = 1
    chevronIcon.AnchorPoint = Vector2.new(1, 0.5)
    chevronIcon.Position = UDim2.new(1, -4, 0.5, 0)
    chevronIcon.Size = UDim2.fromOffset(16, 16)
    chevronIcon.Rotation = config.Collapsed and 0 or 180
    chevronIcon.Parent = title
    Assets.createIcon(chevronIcon, "exodus.chevron")
    ctx.lifetime:connect(click.Activated, function() groupHandle:SetCollapsed(not collapsed) end)
    groupHandle:SetCollapsed(config.Collapsed == true)
  end
  function groupHandle:SetTextColor(color, role) Spec.setTextColor(group, color, role) end
  if config.TextColor then groupHandle:SetTextColor(config.TextColor) end
  function groupHandle:SetTitle(text)
    if title then
      title.Text = text or ""
    end
  end
  function groupHandle:Destroy()
    ctx.lifetime:destroy()
    pcall(function()
      group:Destroy()
    end)
  end
  return groupHandle
end

function Tab.createSection(ctx, parent, titleText)
  local theme = Theme.current
  local section = Instance.new("Frame")
  section.Name = "Section"
  section.BackgroundTransparency = 1
  section.AutomaticSize = Enum.AutomaticSize.Y
  section.Size = UDim2.new(1, 0, 0, 0)
  section.Parent = parent
  ctx = Scope.attach(ctx, section)
  stack(section)
  local heading = Instance.new("TextLabel")
  heading.Name = "Heading"
  heading.BackgroundTransparency = 1
  heading.Text = titleText or ""
  heading.TextColor3 = Spec.textColor(heading, theme.TextMuted)
  heading.TextTransparency = theme.TransparencyTable.SectionText
  heading.Font = Enum.Font.GothamBold
  heading.TextSize = Spec.SECTION_TEXT_SIZE
  heading.TextXAlignment = Enum.TextXAlignment.Left
  -- Titulo da secao quebra pra linha de baixo e a secao cresce
  -- (AutomaticSize Y); nunca sai da tela.
  heading.TextWrapped = true
  heading.AutomaticSize = Enum.AutomaticSize.Y
  heading.Size = UDim2.new(1, 0, 0, 16)
  heading.Parent = section
  local inset = Instance.new("UIPadding")
  inset.PaddingLeft = UDim.new(0, 12)
  inset.Parent = heading
  -- Sem barrinha ao lado do titulo: o titulo fica so com o texto.
  ctx.paints[1] = function()
    heading.TextColor3 = Spec.textColor(heading, Theme.current.TextMuted)
    heading.TextTransparency = Theme.current.TransparencyTable.SectionText
  end
  local container = makeContainer(section)
  local sectionHandle = makeAdder(ctx, container)
  sectionHandle.Instance = section
  sectionHandle.Kind = "Section"
  local sectionMotion = Motion.new(ctx.lifetime,ctx.animations)
  local collapsed = false
  function sectionHandle:SetCollapsed(value)
    collapsed = value == true
    Motion.reveal(sectionMotion,container,not collapsed)
  end
  function sectionHandle:IsCollapsed() return collapsed end
  function sectionHandle:SetTextColor(color, role) Spec.setTextColor(section, color, role) end
  function sectionHandle:SetTitle(text)
    heading.Text = text or ""
  end
  function sectionHandle:Destroy()
    ctx.lifetime:destroy()
    pcall(function()
      section:Destroy()
    end)
  end
  return sectionHandle
end

-- Cria uma Tab: botao da nav + pagina. `navButton` e criado pela Window.
function Tab.create(ctx, pageParent, navButton, config)
  config = config or {}
  local theme = Theme.current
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
  ctx.paints[1] = function() page.ScrollBarImageColor3 = Theme.current.Scrollbar end
  local pagePadding = Instance.new("UIPadding")
  pagePadding.PaddingTop = UDim.new(0, Spec.PAD)
  pagePadding.PaddingBottom = UDim.new(0, Spec.PAD)
  pagePadding.PaddingLeft = UDim.new(0, Spec.PAD)
  pagePadding.PaddingRight = UDim.new(0, Spec.PAD)
  pagePadding.Parent = page
  local pageLayout = Instance.new("UIListLayout")
  pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
  pageLayout.Padding = UDim.new(0, Spec.BLOCK_GAP)
  pageLayout.Parent = page

  local function heading(name,text,order,size,font)
    local label = Instance.new("TextLabel")
    label.Name = name
    label.LayoutOrder = order
    label.BackgroundTransparency = 1
    label.Text = text
    label.Font = font
    label.TextSize = size
    local token = name == "PageTitle" and "PageTitle" or "TextMuted"
    label.TextColor3 = Spec.textColor(label, theme[token])
    label.Size = UDim2.new(1,0,0,size+4)
    label.TextWrapped = true
    label.AutomaticSize = Enum.AutomaticSize.Y
    label.Parent = page
    local function paint()
      label.TextColor3 = Spec.textColor(label, theme[token])
      if name == "PageDescription" then label.TextTransparency = theme.TransparencyTable.PageDescription end
    end
    ctx.paints[1] = paint
    paint()
    return label
  end
  local pageTitle = heading("PageTitle",config.Title or "Tab",-2,17,Enum.Font.GothamBold)
  if config.Description then
    heading("PageDescription",config.Description,-1,12,Enum.Font.Gotham)
  end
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
          if other.NavButton.Visible then window:SelectTab(other) break end
        end
      end
    end
  end)

  function tab:AddSection(title)
    return Tab.createSection(ctx, page, title)
  end
  function tab:AddGroup(config)
    return Tab.createGroup(ctx, page, config)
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
  function tab:SetIcon(icon)
    if destroyed or not navButton then return end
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
      hasIcon = Assets.createIcon(holder, icon) ~= nil
      if hasIcon then holder.Parent = navButton else holder:Destroy() end
    end

    local label = navButton:FindFirstChild("Title")
    if label then
      local inset = hasIcon and 34 or 10
      label.Position = UDim2.fromOffset(inset, 0)
      label.Size = UDim2.new(1, -inset - 8, 1, 0)
    end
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
          if other.NavButton.Visible then other:Select() break end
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
