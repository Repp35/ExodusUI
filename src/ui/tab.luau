--!optimize 2
-- Tab, Section, Group e Row da ExodusUi.
-- Tab cria o botao da nav + a pagina. Section/Group/Row agrupam elementos.

local Layout = require(script.Parent.Parent.foundation.layout)
local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Navigation = require(script.Parent.navigation)
local Elements = require(script.Parent.elements)

local Scope = require(script.Parent.Parent.core.scope)

local Motion = require(script.Parent.Parent.core.motion)
local Expand = require(script.Parent.Parent.foundation.expand)
local Tab = {}

local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or Spec.RADIUS.control)
  c.Parent = parent
  return c
end

local function stroke(parent, color)
  return Motion.outline(parent, color or Theme.current.Outline)
end

-- O espaço entre blocos faz parte da altura animada. Todos os tipos
-- de filho recebem o mesmo recuo, inclusive quando há vários no cartão.
local function makeContainer(ctx, parent, inset)
  local clip = Instance.new("Frame")
  clip.Name = "Container"
  clip.LayoutOrder = 1
  clip.BackgroundTransparency = 1
  clip.AutomaticSize = Enum.AutomaticSize.Y
  clip.Size = UDim2.new(1, 0, 0, 0)
  clip.ClipsDescendants = true
  clip.Parent = parent
  local body = Instance.new("Frame")
  body.Name = "Items"
  body.BackgroundTransparency = 1
  body.AutomaticSize = Enum.AutomaticSize.Y
  body.Size = UDim2.new(1, 0, 0, 0)
  body.Parent = clip
  Layout.stack(body, nil, inset or Spec.LINE_H)
  return clip, body
end

-- Uma lista de componentes para janela, aba, seção, grupo, linha e filhos.
local components = {
  "Toggle", "Checkbox", "Stepper", "Slider", "Input", "Number", "Dropdown",
  "Segmented", "RateSelector", "Rate", "Colorpicker", "Keybind", "Readout",
  "ProgressBar", "Custom", "Chart", "Video", "Viewport", "Radio", "Passthrough",
  "Button", "Label", "Paragraph", "Display", "Alert", "Divider", "Image", "Spacer",
  "Row", "Pair",
}
local standalone = {
  AddButton=true, AddLabel=true, AddParagraph=true, AddDisplay=true,
  AddAlert=true, AddDivider=true, AddImage=true, AddSpacer=true, AddPair=true,
}

function Tab.shortcuts(target, resolve)
  for _, kind in ipairs(components) do
    local name = "Add" .. kind
    target[name] = function(_, ...)
      local container = resolve()
      if container then return container[name](container, ...) end
    end
  end
end

local function arguments(name, first, second)
  if standalone[name] then
    if type(first) == "string" then
      if name == "AddLabel" then return {Text=first} end
      if name == "AddButton" then return {Title=first, Callback=second} end
      if name == "AddImage" then return {Image=first} end
      return {Title=first, Content=second}
    end
    return first
  end
  local id, options = first, second
  if type(first) == "table" then
    id, options = first.Id or first.Title, first
  end
  if type(options) == "function" then options = {Callback=options} end
  if type(options) ~= "table" then options = {} end
  if not options.Title and not options.Text and type(id) == "string" then
    options = table.clone(options)
    options.Title = id
  end
  return id, options
end

local function makeAdder(ctx, parent)
  local adder = {}
  local order = 0
  local unfiltered = setmetatable({}, { __mode = "k" })
  for _, kind in ipairs(components) do
    local create = Elements["add" .. kind]
    if create then
      adder["Add" .. kind] = function(_, ...)
        return create(ctx, parent, ...)
      end
    elseif kind ~= "Row" and kind ~= "Pair" then
      adder["Add"..kind] = function(_,id,config)
        local options = table.clone(config)
        options.Type = kind
        if kind == "Radio" then
          options.Values = options.Values or {}
          options.Height = Layout.span(#options.Values,Spec.CONTROL_H,Spec.CARD_GAP,0)
          if options.Default == nil then options.Default = options.Values[1] end
        else
          options.IgnoreConfig = true
          if kind == "Chart" then options.Default = options.Default or {} end
        end
        return Elements.addCustom(ctx,parent,id,options)
      end
    end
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
  function adder:AddRow()
    local row = Tab.createRow(ctx, parent)
    order += 1
    row.Instance.LayoutOrder = order
    return row
  end
  -- Dois componentes no mesmo cartao, em slots esquerdo/direito.
  -- A largura disponível define se os dois controles cabem na mesma linha. Os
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
    pair.Size = inRow and UDim2.new(0.5, -Spec.ROW_CARD_INSET, 0, 0) or UDim2.new(1, 0, 0, 0)
    pair.Parent = parent
    corner(pair, Theme.current.RadiusTable.Card or 10)
    local edge = stroke(pair)
    local function slot(anchorX, offsetX)
      local frame = Instance.new("Frame")
      frame.Name = "Slot"
      frame.BackgroundTransparency = 1
      frame.AutomaticSize = Enum.AutomaticSize.Y
      frame.Position = UDim2.new(anchorX, offsetX, 0, 0)
      frame.Size = UDim2.new(0.5, -Spec.CARD_GAP / 2, 0, 0)
      Layout.stack(frame, 0)
      frame.Parent = pair
      return frame
    end
    -- Dentro do par, os componentes nao tem contorno proprio.
    local slotCtx = table.clone(ctx)
    slotCtx.noCardOutline = true
    local left = makeAdder(slotCtx, slot(0, 0))
    local right = makeAdder(slotCtx, slot(0.5, Spec.CARD_GAP / 2))
    local pairScope = Scope.attach(ctx, pair)
    pairScope.paints[1] = function()
      edge.Color = Theme.current.Outline
      pair.BackgroundColor3 = Theme.current.Element
    end
    local pairLayout = Instance.new("UIListLayout")
    pairLayout.Padding = UDim.new(0, Spec.CARD_GAP)
    pairLayout.Parent = pair
    local function arrange()
      local available = Layout.width(pair)
      local stackPair = available > 0 and available < 2 * Layout.MinColumn
      pairLayout.FillDirection = stackPair and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
      local scale, offset = Layout.column(stackPair and 1 or 2)
      for _, child in ipairs(pair:GetChildren()) do
        if child.Name == "Slot" then child.Size = UDim2.new(scale,offset,0,0) end
      end
    end
    pairScope.lifetime:connect(pair:GetPropertyChangedSignal("AbsoluteSize"), arrange)
    arrange()
    local handle = { Instance = pair, Left = left, Right = right }
    function handle:Destroy() pcall(function() pair:Destroy() end) end
    return handle
  end
  -- Attach the same lazy children API to every element, including nested rows.
  for name, create in pairs(table.clone(adder)) do
    if name:sub(1,3) ~= "Add" or name == "AddRow" then continue end
    adder[name] = function(self,...)
      if ctx.lifetime._destroyed then return nil end
      local first, second = arguments(name, ...)
      local handle = ctx.window:_construct(create, self, first, second)
      if not handle then return nil end
      local card = handle.Instance
      order += 1
      card.LayoutOrder = order
      local reserveArrow = Layout.bind(card)
      local title = card:FindFirstChild("Title")
      local config = second or first
      if type(config) == "table" and config.Locked and handle.SetLocked then handle:SetLocked(true) end
      function handle:SetTextColor(color, role) Spec.setTextColor(card, color, role) end
      if type(config) == "table" then
        if config.TextColor then handle:SetTextColor(config.TextColor) end
        if config.TitleColor then handle:SetTextColor(config.TitleColor, "Title") end
        if config.DescriptionColor then handle:SetTextColor(config.DescriptionColor, "Description") end
      end
      local folded, inline, combined, wrapper, branch, motion, expandController
      local function ensureWrapper()
        if wrapper then return end
        wrapper = Instance.new("Frame")
        wrapper.Name = "Branch"
        wrapper.BackgroundTransparency = 1
        wrapper.AutomaticSize = Enum.AutomaticSize.Y
        wrapper.Size = UDim2.new(card.Size.X.Scale, card.Size.X.Offset, 0, 0)
        wrapper.Visible = card.Visible
        wrapper.LayoutOrder = card.LayoutOrder
        Layout.stack(wrapper, 0)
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
        local clip, body = makeContainer(ctx, wrapper, Spec.CHILD_INDENT)
        body.Name = alwaysVisible and "InlineChildren" or "Children"
        clip.LayoutOrder = alwaysVisible and 4 or 3
        clip.Visible = alwaysVisible
        -- Filhos de verdade (os de dentro, abertos pelo `^`): quando o
        -- pai e trancado, eles trancam junto. Os sempre-visiveis podem
        -- pertencer a mais de um pai e ficam como estao.
        local containerHandles = {}
        local childCtx = table.clone(branch)
        -- Experimento (Spec.CHILD_OUTLINE): os filhos tem contorno
        -- proprio, igual a um componente solto. Sem ele, o contorno
        -- do pai (o bloco combinado) ja cobre. Vale para o dobravel
        -- e o sempre visivel.
        if not Spec.CHILD_OUTLINE then childCtx.noCardOutline = true end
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
        children._clip = clip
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
      local function ensureCombined()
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
              edge.Transparency = locked and Spec.OUTLINE_TRANSPARENCY_LOCKED or Spec.OUTLINE_TRANSPARENCY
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
      end
      function handle:AddInline()
        if not card.Parent then return nil end
        ensureWrapper()
        if combined then return combined end
        ensureCombined()
        combined = childContainer(true)
        combined.Instance.Name = "InlineControls"
        combined._clip.LayoutOrder = 2
        return combined
      end
      function handle:IsExpanded() return expandController and expandController:IsExpanded() or false end
      local function addChildren(options)
        if not card.Parent then return nil end
        options = options or {}
        ensureWrapper()
        if options.AlwaysVisible then
          -- Sempre visivel renderiza DENTRO do cartao do pai, igual o
          -- dobravel: o pai cresce pra baixo, sem variacao solta. So
          -- muda a renderizacao; continua sempre visivel e podendo
          -- pertencer a mais de uma opcao.
          ensureCombined()
          inline = inline or childContainer(true, options.Parents)
          inline.Instance.Name = "InlineChildren"
          inline._clip.LayoutOrder = 4
          return inline
        end
        ensureCombined()
        if folded then return folded end
        local life = branch.lifetime
        local arrowX = 0
        if handle.Kind == "Label" or handle.Kind == "Divider" then
          card.Size = UDim2.new(1, 0, 0, Spec.CARD_H)
          if handle.Kind == "Label" then
            local pad = Instance.new("UIPadding")
            pad.PaddingLeft = UDim.new(0, Spec.EXPAND_HITBOX + Spec.EXPAND_GAP)
            pad.Parent = card
            arrowX = -(Spec.EXPAND_HITBOX + Spec.EXPAND_GAP)
          else
            local line = Instance.new("Frame")
            line.BorderSizePixel = 0
            line.BackgroundColor3 = Theme.current.Divider
            line.Position = UDim2.fromOffset(Spec.EXPAND_HITBOX + Spec.EXPAND_GAP, Spec.CARD_H / 2)
            line.Size = UDim2.new(1, -(Spec.EXPAND_HITBOX + Spec.EXPAND_GAP), 0, Spec.LINE_H)
            line.Parent = card
            card.BackgroundTransparency = 1
          end
        end
        -- Sem contorno na seta: ela e so o chevron, o contorno ficaria
        -- uma caixa em volta dele. O giro do chevron ja mostra o estado.
        folded = childContainer(false)
        expandController = Expand.createController({
          lifetime = life, motion = motion, container = folded._clip,
          parent = card, anchor = Vector2.new(0, 0),
          position = UDim2.fromOffset(arrowX, (Spec.CARD_H - Spec.EXPAND_HITBOX) / 2),
          name = "Expand", open = options.Expanded == true,
        })
        expandController.button.ZIndex = Spec.LAYER.ExpandArrow
        if reserveArrow then reserveArrow() end
        ctx.window._containers[folded.Instance] = handle
        handle._foldedChildren = folded._handles
        function handle:SetExpanded(show) expandController:SetExpanded(show) end
        return folded
      end
      function handle:AddChildren(options)
        return ctx.window:_construct(addChildren, options)
      end
      if type(config) == "table" then
        ctx.lib:_localize(title,config.TitleKey,config.Title)
        ctx.lib:_localize(card:FindFirstChild("Description"),config.DescriptionKey,config.Description)
      end
      Navigation.track(ctx, handle, config)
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
  local function arrange()
    local cards = {}
    for _, child in ipairs(row:GetChildren()) do
      if child:IsA("GuiObject") and child.Visible then table.insert(cards, child) end
    end
    if #cards == 0 then return end
    local columns = math.clamp(math.floor((Layout.width(row) + Spec.CARD_GAP)/(Layout.MinColumn + Spec.CARD_GAP)), 1, #cards)
    local fraction, offset = Layout.column(columns)
    for _, child in ipairs(cards) do
      child.Size = UDim2.new(fraction,offset,child.Size.Y.Scale,child.Size.Y.Offset)
    end
  end
  layout.Wraps = true
  ctx.lifetime:connect(row:GetPropertyChangedSignal("AbsoluteSize"), arrange)
  ctx.lifetime:connect(row.ChildAdded, arrange)
  ctx.lifetime:connect(row.ChildRemoved, arrange)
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
  if type(config) == "string" then config = {Title=config} end
  config = type(config) == "table" and config or {}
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
  Layout.stack(group, 0, Spec.GAP, Spec.GAP)
  corner(group, theme.RadiusTable.Card or 10)
  local groupStroke = stroke(group)
  ctx.paints[1] = function()
    group.BackgroundColor3 = Theme.current.Surface
    groupStroke.Color = Theme.current.Outline
  end
  -- Titulo do Group colapsavel: fica num Header de EXPAND_HITBOX (40)
  -- de altura, com o chevron no mesmo controlador do filho
  -- (Expand.createController) — mesma hitbox (40x40), mesma animacao,
  -- mesmo giro. Sem colapsar, o titulo continua direto no Group (18px).
  local title
  if config.Title then
    local titleParent = group
    local titleSize = UDim2.new(1, 0, 0, Spec.CARD_TITLE_H)
    local titleAnchor = Vector2.new(0, 0)
    local titlePosition = UDim2.fromOffset(0, 0)
    if config.Collapsible then
      local header = Instance.new("Frame")
      header.Name = "Header"
      header.BackgroundTransparency = 1
      header.Size = UDim2.new(1, 0, 0, Spec.EXPAND_HITBOX)
      header.Parent = group
      titleParent = header
      titleSize = UDim2.new(1, -(Spec.EXPAND_HITBOX + Spec.CHEVRON_GAP), 0, Spec.CARD_TITLE_H)
      titleAnchor = Vector2.new(0, 0.5)
      titlePosition = UDim2.new(0, 0, 0.5, 0)
    end
    title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Text = config.Title
    title.TextColor3 = Spec.textColor(title, theme.Text)
    title.Font = Enum.Font.GothamMedium
    title.TextSize = Spec.TEXT.body
    title.TextXAlignment = Enum.TextXAlignment.Left
    -- Titulo do grupo quebra pra linha de baixo e o grupo cresce
    -- (AutomaticSize Y); nunca sai da tela.
    title.TextWrapped = true
    title.AutomaticSize = Enum.AutomaticSize.Y
    title.AnchorPoint = titleAnchor
    title.Position = titlePosition
    title.Size = titleSize
    title.Parent = titleParent
  end
  local container, body = makeContainer(ctx, group)
  -- Dentro de Group colapsavel, os componentes nao tem contorno
  -- proprio: o contorno do Group ja cobre. Experimento
  -- (Spec.CHILD_OUTLINE): com ele, eles tem contorno proprio.
  local adderCtx = ctx
  if config.Collapsible and not Spec.CHILD_OUTLINE then
    adderCtx = table.clone(ctx)
    adderCtx.noCardOutline = true
  end
  local groupHandle = makeAdder(adderCtx, body)
  ctx.window._containers[group] = groupHandle
  groupHandle.Instance = group
  groupHandle.Kind = "Group"
  local groupMotion = Motion.new(ctx.lifetime,ctx.animations)
  -- Controlador compartilhado com o filho (Expand.createController):
  -- o MESMO botão do chevron (40x40), a MESMA animação
  -- (Expand.setExpanded) e o MESMO estado. O cabeçalho do Group é um
  -- Header de 40px; o botão fica ancorado à direita dele.
  local expandController
  local collapsed = config.Collapsed == true
  function groupHandle:SetCollapsed(value)
    if expandController then
      expandController:SetExpanded(value ~= true)
    else
      collapsed = value == true
      Expand.setExpanded(groupMotion, container, not collapsed, nil)
    end
  end
  function groupHandle:IsCollapsed()
    if expandController then return not expandController:IsExpanded() end
    return collapsed
  end
  if config.Collapsible and title then
    expandController = Expand.createController({
      lifetime = ctx.lifetime, motion = groupMotion, container = container,
      parent = title.Parent, anchor = Vector2.new(1, 0.5),
      position = UDim2.new(1, 0, 0.5, 0),
      name = "Collapse", open = not collapsed,
    })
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
  Layout.stack(section, 0)
  local heading = Instance.new("TextLabel")
  heading.Name = "Heading"
  heading.BackgroundTransparency = 1
  heading.Text = titleText or ""
  heading.Visible = heading.Text ~= ""
  heading.TextColor3 = Spec.textColor(heading, theme.TextMuted)
  heading.TextTransparency = theme.TransparencyTable.SectionText
  heading.Font = Enum.Font.GothamBold
  heading.TextSize = Spec.SECTION_TEXT_SIZE
  heading.TextXAlignment = Enum.TextXAlignment.Left
  -- Titulo da secao quebra pra linha de baixo e a secao cresce
  -- (AutomaticSize Y); nunca sai da tela.
  heading.TextWrapped = true
  heading.AutomaticSize = Enum.AutomaticSize.Y
  heading.Size = UDim2.new(1, 0, 0, Spec.SECTION_HEADING_H)
  heading.Parent = section
  local inset = Instance.new("UIPadding")
  inset.PaddingLeft = UDim.new(0, Spec.INSET)
  inset.Parent = heading
  -- Sem barrinha ao lado do titulo: o titulo fica so com o texto.
  ctx.paints[1] = function()
    heading.TextColor3 = Spec.textColor(heading, Theme.current.TextMuted)
    heading.TextTransparency = Theme.current.TransparencyTable.SectionText
  end
  local container, body = makeContainer(ctx, section)
  local sectionHandle = makeAdder(ctx, body)
  ctx.window._containers[section] = sectionHandle
  sectionHandle.Instance = section
  sectionHandle.Kind = "Section"
  local sectionMotion = Motion.new(ctx.lifetime,ctx.animations)
  local collapsed = false
  function sectionHandle:SetCollapsed(value)
    collapsed = value == true
    -- Mesma expansao do filho: altura + fade.
    Expand.setExpanded(sectionMotion, container, not collapsed)
  end
  function sectionHandle:IsCollapsed() return collapsed end
  function sectionHandle:SetTextColor(color, role) Spec.setTextColor(section, color, role) end
  function sectionHandle:SetTitle(text)
    heading.Text = text or ""
    heading.Visible = heading.Text ~= ""
  end
  function sectionHandle:Destroy()
    ctx.lifetime:destroy()
    pcall(function()
      section:Destroy()
    end)
  end
  return sectionHandle
end

-- A aba e suas páginas internas compartilham o mesmo cabeçalho e API.
-- Apenas a aba raiz tem navegação e rolagem próprias.
function Tab.create(ctx, pageParent, navButton, config, parentTab)
  config = config or {}
  local theme = Theme.current
  local embedded = parentTab ~= nil
  local page = Instance.new(embedded and "Frame" or "ScrollingFrame")
  page.Name = embedded and "SubPage" or "Page"
  page.BackgroundTransparency = 1
  page.BorderSizePixel = 0
  if embedded then
    page.AutomaticSize = Enum.AutomaticSize.Y
    page.Size = UDim2.new(1, 0, 0, 0)
    page.Visible = config.Visible ~= false
  else
    page.ScrollBarThickness = Spec.SCROLLBAR
    page.ScrollBarImageColor3 = theme.Scrollbar
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.ScrollingDirection = Enum.ScrollingDirection.Y
    page.Size = UDim2.fromScale(1, 1)
    page.Visible = false
  end
  page.Parent = pageParent
  ctx = Scope.attach(ctx, page)
  if not embedded then
    ctx.paints[1] = function() page.ScrollBarImageColor3 = Theme.current.Scrollbar end
  end
  local pad = embedded and 0 or Spec.PAD
  Layout.stack(page, Spec.BLOCK_GAP, pad, pad)

  local header = Instance.new("Frame")
  header.Name = "PageHeader"
  header.LayoutOrder = -2
  header.BackgroundTransparency = 1
  header.AutomaticSize = Enum.AutomaticSize.Y
  header.Size = UDim2.new(1, 0, 0, 0)
  Layout.stack(header, Spec.PAGE_HEADING_GAP, 0, 0)
  header.Parent = page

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
    label.Size = UDim2.new(1,0,0,size+Spec.PAGE_HEADING_PAD)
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
  local defaultTitle = embedded and "Page" or "Tab"
  local pageTitle = heading("PageTitle",config.Title or defaultTitle,-2,Spec.TEXT.pageTitle,Enum.Font.GothamBold)
  local pageDescription
  local function setDescription(text)
    if not pageDescription and (text == nil or text == "") then return end
    if not pageDescription then
      pageDescription = heading("PageDescription",text,-1,Spec.TEXT.body,Enum.Font.Gotham)
    else
      pageDescription.Text = text or ""
    end
    pageDescription.Visible = pageDescription.Text ~= ""
  end
  setDescription(config.Description)
  local tab = {Instance = page, Kind = embedded and "Page" or "Tab", ParentPage = parentTab}
  tab.RootTab = embedded and parentTab.RootTab or tab
  function tab:SetTextColor(color, role)
    Spec.setTextColor(page, color, role)
    if navButton then Spec.setTextColor(navButton, color, role) end
  end
  if config.TextColor then tab:SetTextColor(config.TextColor) end
  if config.TitleColor then tab:SetTextColor(config.TitleColor, "PageTitle") end
  if config.DescriptionColor then tab:SetTextColor(config.DescriptionColor, "PageDescription") end
  tab.NavButton = navButton
  tab.Title = config.Title or defaultTitle
  tab.Description = config.Description
  ctx.lib:_localize(pageTitle,config.TitleKey,tab.Title)
  ctx.lib:_localize(pageDescription,config.DescriptionKey,tab.Description)
  if navButton then ctx.lib:_localize(navButton:FindFirstChild("Title"),config.TitleKey,tab.Title) end
  local destroyed = false
  if embedded then ctx.window._containers[page] = tab end
  local before, after = {}, {}
  local function arrangePages()
    if destroyed then return end
    for index, child in ipairs(before) do
      child.Instance.LayoutOrder = -2 - (#before - index + 1)
    end
    for index, child in ipairs(after) do
      child.Instance.LayoutOrder = index
    end
  end
  function tab:_removePage(child)
    for _, list in ipairs({before, after}) do
      local index = table.find(list, child)
      if index then table.remove(list, index) break end
    end
    arrangePages()
  end
  function tab:AddPage(properties)
    if destroyed then return end
    if type(properties) == "string" then properties = {Title = properties} end
    properties = type(properties) == "table" and properties or {}
    local child = Tab.create(ctx, page, nil, properties, tab)
    function child:SetPosition(position)
      if not child.Instance.Parent then return end
      local nextPosition = position == "Before" and "Before" or "After"
      if child.Position == nextPosition then return end
      tab:_removePage(child)
      child.Position = nextPosition
      table.insert(nextPosition == "Before" and before or after, child)
      arrangePages()
    end
    child:SetPosition(properties.Position)
    return child
  end
  function tab:GetPages()
    local result = table.clone(before)
    for _, child in ipairs(after) do table.insert(result, child) end
    return result
  end
  ctx.lifetime:onDestroy(function()
    destroyed = true
    if embedded then
      ctx.window._containers[page] = nil
      parentTab:_removePage(tab)
      return
    end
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

  local quick
  Tab.shortcuts(tab, function()
    if destroyed then return end
    if not quick or not quick.Instance.Parent then quick = tab:AddSection() end
    return quick
  end)
  function tab:AddSection(title)
    if not destroyed then return Tab.createSection(ctx, page, title) end
  end
  function tab:AddGroup(config)
    if not destroyed then return Tab.createGroup(ctx, page, config) end
  end
  function tab:Select()
    if destroyed then return end
    if not embedded then
      ctx.window:SelectTab(tab)
      return
    end
    local ancestor = tab
    while ancestor.ParentPage do
      if not ancestor.Instance.Visible then return end
      ancestor = ancestor.ParentPage
    end
    if not ancestor.NavButton.Visible then return end
    ancestor:Select()
    ctx.lifetime:delay(0, function()
      if ctx.window._selectedTab == ancestor then Navigation.scrollTo(ctx, ancestor.Instance, page) end
    end)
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
    if destroyed then return end
    tab.Description = text
    setDescription(text)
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
      holder.Position = UDim2.new(0, Spec.NAV_ICON_X, 0.5, 0)
      holder.Size = UDim2.fromOffset(Spec.ICON, Spec.ICON)
      hasIcon = Assets.createIcon(holder, icon) ~= nil
      if hasIcon then holder.Parent = navButton else holder:Destroy() end
    end

    local label = navButton:FindFirstChild("Title")
    if label then
      local inset = hasIcon and (Spec.NAV_ICON_X + Spec.ICON + Spec.CARD_GAP) or Spec.NAV_ICON_X
      label.Position = UDim2.fromOffset(inset, 0)
      label.Size = UDim2.new(1, -inset - Spec.NAV_LABEL_RIGHT, 1, 0)
    end
  end
  function tab:SetVisible(visible)
    if destroyed then return end
    local show = visible ~= false
    if embedded then
      page.Visible = show
      return
    end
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
