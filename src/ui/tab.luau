--!optimize 2
-- Tab, Section, Group e Row da ExodusUi.
-- Tab cria o botao da nav + a pagina. Section/Group/Row agrupam elementos.

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)
local Spec = require(script.Parent.Parent.foundation.spec)
local Elements = require(script.Parent.elements)

local Tab = {}

local function corner(parent, radius)
  local c = Instance.new("UICorner")
  c.CornerRadius = UDim.new(0, radius or 8)
  c.Parent = parent
  return c
end

local function stroke(parent, color)
  local s = Instance.new("UIStroke")
  s.Color = color or Theme.borderColor(Theme.current.Element)
  s.Thickness = 1
  s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
  s.Parent = parent
  return s
end

-- Container com lista vertical de elementos.
local function makeContainer(parent)
  local container = Instance.new("Frame")
  container.Name = "Container"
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
  function adder:AddRow()
    return Tab.createRow(ctx, parent)
  end
  return adder
end

function Tab.createRow(ctx, parent)
  local row = Instance.new("Frame")
  row.Name = "Row"
  row.BackgroundTransparency = 1
  row.AutomaticSize = Enum.AutomaticSize.Y
  row.Size = UDim2.new(1, 0, 0, 44)
  row.Parent = parent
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
  corner(group, theme.RadiusTable.Card or 10)
  stroke(group)
  local groupPadding = Instance.new("UIPadding")
  groupPadding.PaddingTop = UDim.new(0, 10)
  groupPadding.PaddingBottom = UDim.new(0, 10)
  groupPadding.PaddingLeft = UDim.new(0, 10)
  groupPadding.PaddingRight = UDim.new(0, 10)
  groupPadding.Parent = group
  local title
  if config.Title then
    title = Instance.new("TextLabel")
    title.Name = "Title"
    title.BackgroundTransparency = 1
    title.Text = config.Title
    title.TextColor3 = theme.Text
    title.Font = Enum.Font.GothamSemibold
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Size = UDim2.new(1, 0, 0, 18)
    title.Parent = group
  end
  local container = makeContainer(group)
  local groupHandle = makeAdder(ctx, container)
  groupHandle.Instance = group
  groupHandle.Kind = "Group"
  function groupHandle:SetTitle(text)
    if title then
      title.Text = text or ""
    end
  end
  function groupHandle:Destroy()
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
  local heading = Instance.new("TextLabel")
  heading.Name = "Heading"
  heading.BackgroundTransparency = 1
  heading.Text = string.upper(titleText or "")
  heading.TextColor3 = theme.SectionAccent
  heading.TextTransparency = theme.TransparencyTable.SectionText or 0.25
  heading.Font = Enum.Font.GothamBold
  heading.TextSize = Spec.SECTION_TEXT_SIZE
  heading.TextXAlignment = Enum.TextXAlignment.Left
  heading.Size = UDim2.new(1, 0, 0, 16)
  heading.Parent = section
  local container = makeContainer(section)
  local sectionHandle = makeAdder(ctx, container)
  sectionHandle.Instance = section
  sectionHandle.Kind = "Section"
  function sectionHandle:SetTitle(text)
    heading.Text = string.upper(text or "")
  end
  function sectionHandle:Destroy()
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
  local pagePadding = Instance.new("UIPadding")
  pagePadding.PaddingTop = UDim.new(0, 12)
  pagePadding.PaddingBottom = UDim.new(0, 12)
  pagePadding.PaddingLeft = UDim.new(0, 12)
  pagePadding.PaddingRight = UDim.new(0, 12)
  pagePadding.Parent = page
  local pageLayout = Instance.new("UIListLayout")
  pageLayout.SortOrder = Enum.SortOrder.LayoutOrder
  pageLayout.Padding = UDim.new(0, Spec.BLOCK_GAP)
  pageLayout.Parent = page

  local tab = {}
  tab.Instance = page
  tab.NavButton = navButton
  tab.Title = config.Title or "Tab"
  local destroyed = false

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
    if navButton then
      local label = navButton:FindFirstChild("Title")
      if label then
        label.Text = tab.Title
      end
    end
  end
  function tab:SetIcon(icon)
    if navButton and icon then
      local holder = navButton:FindFirstChild("IconHolder")
      if holder then
        for _, child in ipairs(holder:GetChildren()) do
          child:Destroy()
        end
        Assets.createIcon(holder, icon)
      end
    end
  end
  function tab:SetVisible(visible)
    local show = visible ~= false
    if navButton then
      navButton.Visible = show
    end
    if not show then
      page.Visible = false
    end
  end
  function tab:Destroy()
    if destroyed then
      return
    end
    destroyed = true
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
