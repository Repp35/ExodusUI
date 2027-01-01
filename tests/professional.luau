--!strict
--!optimize 2
-- [[ professional ]]

-- integration
local function integration()
  local lib = loadLibrary()
  local tab, section
  local window = lib:CreateWindow({
    Title = "Suite",
    DeferMount = true,
    Build = function(win)
      assert(not win.Instance.Visible)
      tab = win:AddTab({ Title = "Opções", TitleKey = "page" })
      section = tab:AddSection("Preferências")
    end,
  })
  assert(not window.Instance.Visible)
  window:Mount()
  assert(window:IsMinimized() and not window.Instance.Visible)
  window.Gui:FindFirstChild("Launcher"):FindFirstChild("Reopen").Activated:Fire()
  assert(window.Instance.Visible)
  lib:RegisterLocale("en", { page = "Settings", speed = "Speed" })
  local dependent =
    section:AddNumber("speed", { Title = "Velocidade", TitleKey = "speed", Default = 3, VisibleWhen = "show", EnabledWhen = { Id = "show", Equals = true } })
  assert(not dependent.Instance.Visible and not dependent._enabled)
  local show = section:AddToggle("show", { Title = "Exibir", Default = false })
  show:SetValue(true)
  assert(dependent.Instance.Visible and dependent._enabled)
  dependent:SetValue(10)
  dependent:Reset()
  assert(dependent.Value == 3)
  local sub = show:AddChildren()
  local child = sub:AddToggle("nested", { Title = "Iluminação", Aliases = { "Luz", "Lamp" } })
  assert(#window:Search("iluminacao") == 1 and #window:Search("lamp") == 1)
  assert(#window:Search("ILUMINAÇÃO") == 1)
  window:Search("luz")[1]:Select()
  assert(show:IsExpanded())
  assert(lib:SetLocale("en") and find(dependent.Instance, "Title").Text == "Speed")
  local originalTabs = #window:GetTabs()
  local audio = tab:AddPage({ Title = "Áudio", Description = "Volume" })
  local advanced = audio:AddPage("Avançado")
  local intro = tab:AddPage({ Title = "Introdução", Position = "Before" })
  local final = tab:AddPage("Final")
  assert(#window:GetTabs() == originalTabs and not audio.NavButton and audio.RootTab == tab)
  assert(audio.Instance.Parent == tab.Instance and audio.Instance:IsA("Frame") and audio.Instance.AutomaticSize == Enum.AutomaticSize.Y)
  assert(advanced.Instance.Parent == audio.Instance and #tab:GetPages() == 3 and #audio:GetPages() == 1)
  local header = tab.Instance:FindFirstChild("PageHeader")
  assert(intro.Instance.LayoutOrder < header.LayoutOrder and audio.Instance.LayoutOrder > 0 and final.Instance.LayoutOrder > audio.Instance.LayoutOrder)
  assert(audio.Instance:FindFirstChild("PageHeader"):FindFirstChild("PageDescription").Text == "Volume")
  advanced:SetDescription("Ajustes")
  assert(advanced.Instance:FindFirstChild("PageHeader"):FindFirstChild("PageDescription").Text == "Ajustes")
  final:SetPosition("Before")
  assert(intro.Instance.LayoutOrder < final.Instance.LayoutOrder and final.Instance.LayoutOrder < header.LayoutOrder and tab:GetPages()[2] == final)
  local level = advanced:AddGroup("Som"):AddSlider("topicVolume", { Title = "Volume interno", Default = 20 })
  assert(lib.Options.topicVolume == level)
  local results = window:Search("Volume interno")
  assert(#results == 1 and results[1].Tab == tab and results[1].Page == advanced)
  results[1]:Select()
  assert(window._selectedTab == tab)
  audio:SetVisible(false)
  assert(#window:Search("Volume interno") == 0)
  audio:SetVisible(true)
  advanced:Select()
  assert(window._selectedTab == tab)
  audio:Destroy()
  assert(not lib.Options.topicVolume and #tab:GetPages() == 2 and #window:GetTabs() == originalTabs and #window:Search("Volume interno") == 0)
  intro:Destroy()
  final:Destroy()
  local dialog = window:OpenSearch()
  local searchBox = find(dialog.Instance, "Input")
  assert(dialog and searchBox)
  assert(#window:Search("") == 0 and #window:Search("   ") == 0)
  assert(not findOpt(dialog.Instance, "Button", "Iluminação"), "empty search has no component results")
  local function query(text)
    searchBox.Text = text
    searchBox:GetPropertyChangedSignal("Text"):Fire()
  end
  deferTweens = true
  query("  LUZ  ")
  local result = find(dialog.Instance, "Button", "Iluminação").Parent
  assert(result.Visible and result:FindFirstChild("Reveal"), "matching result appears with the standard reveal")
  assert(not findOpt(dialog.Instance, "Button", "Speed"), "unrelated components are not shown")
  query("no matching component")
  assert(not result.Visible, "irrelevant rows disappear immediately even mid-animation")
  query("lamp")
  finishTweens()
  assert(result.Visible and result:FindFirstChild("Reveal").Scale == 1)
  query("")
  assert(not result.Visible, "clearing search hides every result")
  deferTweens = false
  dialog:Close()
  assert(not lib.Options.__ExodusSearch)
  local preload = lib:PreloadAssets({ "exodus.logo", "exodus.close" })
  assert(preload["exodus.close"] and preload["exodus.logo"])
  local closeIcon = find(find(window.Instance, "Close"), "Icon")
  lib:SetAsset("exodus.close", "rbxassetid://43", { Recolorable = true })
  assert(closeIcon.Image == "rbxassetid://43")
  local profiles = window:AddConfigTab({ Minis = true })
  assert(profiles and lib.Options["Config.Profiles"])
  assert(not lib.Options["Config.Profiles"]:IsExpanded(), "profile children start collapsed")
  for _, name in ipairs({ "Dark", "Light", "Ghost Inc" }) do
    assert(lib:SetTheme(name).Name == name)
    assert(window.Instance.BackgroundColor3 == lib:GetTheme().Background)
  end
  local picker = lib:GetOption("Config.Theme")
  local textInput = section:AddInput("ThemeField", { Default = "texto" })
  local numeric = section:AddNumber("ThemeNumber", { Default = 50 })
  local rate = section:AddRateSelector("ThemeRate", { Modes = { { Value = "CPF", Option = "ThemeNumber" } }, Default = "CPF" })
  local searchable = section:AddDropdown("ThemeSearch", { Values = { "A", "B" }, Searchable = true })
  local fields = { find(textInput.Instance, "Input"), find(numeric.Instance, "Number"), find(rate.Instance, "ValueInput"), find(searchable.Instance, "Search") }
  for _, name in ipairs({ "Claro", "Escuro", "Kawaii", "Ghost Inc" }) do
    lib:SetTheme(name)
    for _, field in ipairs(fields) do
      assert(field.BackgroundColor3 == lib:GetTheme().Input, "all text fields follow theme background")
      assert(field.TextColor3 == lib:GetTheme().InputText, "all text fields follow theme text")
      assert(field.PlaceholderColor3 == lib:GetTheme().TextMuted, "all text fields follow theme placeholder")
      assert(field.BackgroundTransparency == lib:GetTheme().TransparencyTable.Input, "all text fields follow theme opacity")
    end
  end
  local function within(object, ancestor)
    while object do
      if object == ancestor then return true end
      object = object.Parent
    end
    return false
  end
  assert(within(lib.Options["Config.Accent"].Instance, picker:AddChildren().Instance), "theme colors belong to theme children")
  assert(within(lib.Options["Config.TextColor"].Instance, picker:AddChildren().Instance), "text color follows theme settings")
  assert(
    within(lib.Options["Config.ProfileDestination"].Instance, lib.Options["Config.Profiles"]:AddChildren().Instance),
    "profile management belongs to selected profile"
  )
  assert(
    within(find(profiles.Instance, "Button", "Criar perfil"), lib.Options["Config.ProfileName"]:AddChildren().Instance),
    "create action belongs to new profile name"
  )
  picker:SetValue("Claro")
  assert(picker:SetValue("Exodus") and picker.Value == "Ghost Inc" and lib:GetTheme().Name == "Ghost Inc")
  local listeners = input.InputBegan:Count()
  local pick = section:AddDropdown("pick", { Title = "List", Values = { "abc", "def" }, Searchable = true })
  assert(input.InputBegan:Count() == listeners, "dropdown reuses the pointer dispatcher")
  assert(find(pick.Instance, "Search"))
  assert(find(pick.Instance, "Option").TextXAlignment == Enum.TextXAlignment.Center)
  assert(find(find(pick.Instance, "Dropdown"), "Label").TextXAlignment == Enum.TextXAlignment.Center)
  do
    local shadow = window.Instance:FindFirstChild("ExodusShadow")
    local previousSize = window.Instance.AbsoluteSize
    window.Instance.AbsoluteSize = Vector2.new(300, 220)
    for _, distance in ipairs({ 40, 6, -10, 40 }) do
      window.Instance.AbsolutePosition = Vector2.new(distance, 40)
      window.Instance:GetPropertyChangedSignal("AbsolutePosition"):Fire()
      assert((shadow.Transparency == 1) == (distance <= 8))
    end
    window.Instance.AbsoluteSize = previousSize
    window.Instance.AbsolutePosition = Vector2.new(0, 0)
    window.Instance:GetPropertyChangedSignal("AbsolutePosition"):Fire()
  end
  do
    local field = find(pick.Instance, "Dropdown")
    local choices = find(pick.Instance, "Choices")
    for _, width in ipairs({ 1200, 130, 360 }) do
      pick.Instance.AbsoluteSize = Vector2.new(width, 44)
      pick.Instance:GetPropertyChangedSignal("AbsoluteSize"):Fire()
      assert(field.Size.X.Offset <= 160 and field.Size.X.Offset > 0)
      assert(choices.Size.X.Offset == field.Size.X.Offset and choices.Position.X.Offset == field.Position.X.Offset)
      assert(choices.AnchorPoint.X == 1 and choices.Position.X.Scale == 1)
    end
  end
  local radio = section:AddRadio("radio", { Title = "Mode", Values = { "A", "B" } })
  assert(radio and radio.Value == "A")
  radio:SetValue("B")
  assert(radio.Value == "B")
  local graph = section:AddChart("chart", { Title = "Histórico", Samples = 3 })
  for n = 1, 6 do
    graph:Push(n)
  end
  assert(#graph.Value == 3 and graph.Value[1] == 4)
  local cleaned = false
  assert(lib:RegisterComponent("Example", function(api)
    api.Lifetime:onDestroy(function() cleaned = true end)
    return function(value) api.Body:SetAttribute("Value", value) end
  end))
  local custom = section:AddCustom("custom", { Title = "Custom", Type = "Example", Default = 5 })
  custom:SetValue(8)
  assert(custom.Body:GetAttribute("Value") == 8)
  custom:Destroy()
  assert(cleaned and not lib.Options.custom)
  lib:SetMiniDefaults({ Locked = true, Config = section })
  local mini =
    window:AddMini("M", { AlwaysVisible = true, BuildSettings = function(container) container:AddToggle("extra", { Title = "Opção adicional" }) end })
  assert(mini:IsLocked() and mini.ConfigChildren and lib.Options.extra)
  mini.ConfigToggle:SetValue(true)
  assert(mini:IsVisible())
  window:SetMinis({ Locked = false, Scale = 1.2 })
  assert(not mini:IsLocked())
  mini:SetPosition(UDim2.fromOffset(4000, -500))
  assert(mini.Instance.Position.X.Offset == 4000 and mini.Instance.Position.Y.Offset == -500)
  window.Instance.Position = UDim2.fromOffset(-200, -400)
  window:Fit()
  assert(window.Instance.Position.X.Offset == -200, "windows can leave the screen by default")
  lib.Options["Config.KeepOnScreen"]:SetValue(true)
  assert(mini.Instance.Position.X.Offset < 580 and mini.Instance.Position.Y.Offset == 0)
  window.Instance.Position = UDim2.fromOffset(-200, -400)
  window:Fit()
  assert(math.abs(window.Instance.Position.X.Offset) <= 16)
  lib.Options["Config.KeepOnScreen"]:SetValue(false)
  mini:SetPosition(UDim2.fromOffset(-500, -500))
  assert(mini.Instance.Position.X.Offset == -500)
  window.Instance.Position = UDim2.fromOffset(-200, -400)
  window:Fit()
  assert(window.Instance.Position.X.Offset == -200)
  do
    local note = lib:Notify({ Channel = "bubble", Stacked = true, Duration = 0, Title = "Phantom Ball", Content = "Exodus Hub" })
    local heading, caption = find(note.Instance, "Title"), find(note.Instance, "Content")
    assert(heading.Text == "Phantom Ball" and caption.Text == "Exodus Hub")
    assert(caption.Position.Y.Offset > 0 and note.Instance.Size.Y.Offset > 26)
    note:SetTitle("A longer title that wraps across several lines")
    note:SetText("Updated caption")
    assert(caption.Text == "Updated caption" and caption.Position.Y.Offset > 0)
    note:Close()
  end
  for _, channel in ipairs({ "bubble", "banner", "left", "toast", "corner" }) do
    local note = lib:Notify({ Channel = channel, Duration = 0, Title = "OK", Type = "success" })
    if channel == "bubble" then
      assert(note.Instance.Parent.Name == "Bubbles" and note.Instance.Name == "Bubble")
      local card = note.Instance
      local stack = card.Parent
      assert(stack.AnchorPoint.X == 0.5 and stack.AnchorPoint.Y == 1)
      assert(stack.Position.X.Scale == 0.5 and stack.Position.Y.Scale == 1 and stack.Position.Y.Offset == -24)
      assert(stack:FindFirstChildOfClass("UIListLayout").VerticalAlignment == Enum.VerticalAlignment.Bottom)
      assert(card:FindFirstChildOfClass("UICorner").CornerRadius.Offset == 8)
      assert(card.Size.X.Offset <= 280 and card.Size.Y.Offset == 26 and find(card, "Content").TextSize == 11)
      note:SetText("Pronto")
      assert(find(note.Instance, "Content").Text == "OK · Pronto")
    elseif channel == "toast" or channel == "corner" then
      local pos = note.Instance.Parent.Position
      assert(pos.X.Scale == 1 and pos.Y.Scale == 1 and pos.X.Offset < 0 and pos.Y.Offset < 0)
    end
    note:Close()
  end
  local counter = 0
  window:BindAction("check", Enum.KeyCode.ButtonY, function()
    counter += 1
  end)
  input.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonY }, false)
  assert(counter == 1 and window:UnbindAction("check"))
  input.InputBegan:Fire({ KeyCode = Enum.KeyCode.ButtonY }, false)
  assert(counter == 1)
  local down
  local key =
    section:AddKeybind("shortcut", { Title = "Atalho", Mode = "Hold", Default = Enum.UserInputType.MouseButton2, Callback = function(v) down = v end })
  local event = { UserInputType = Enum.UserInputType.MouseButton2, KeyCode = Enum.KeyCode.Unknown }
  input.InputBegan:Fire(event, false)
  assert(down)
  input.InputEnded:Fire(event)
  assert(down == false)
  key:SetValue(Enum.KeyCode.ButtonX)
  event = { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.ButtonX }
  input.InputBegan:Fire(event, false)
  assert(down)
  input.InputEnded:Fire(event)
  local files = {}
  shared.writefile = function(path, bytes) files[path] = bytes end
  shared.readfile = function(path) return files[path] end
  shared.listfiles = function() return { "ExodusUi/a.json", "ExodusUi/b.png" } end
  shared.delfile = function(path) files[path] = nil end
  assert(lib:SaveConfig("a") and not lib:SaveConfig("../a"))
  assert(
    services.snapshot.show == show.Value and type(services.snapshot.show) == "boolean",
    "save contains functional value only, without child expansion state"
  )
  local previousSnapshot = services.snapshot
  show:SetExpanded(false)
  show:SetValue(false)
  services.snapshot = { show = { __exodusType = "Branch", Value = true, Expanded = true } }
  assert(lib:ImportConfig("json") == 1 and show.Value and not show:IsExpanded(), "legacy config restores function without opening children")
  services.snapshot = previousSnapshot
  assert(not services.snapshot.chart and not services.snapshot["Config.Profiles"])
  assert(#lib:ListConfigs() == 1 and lib:ListConfigs()[1] == "a")
  assert(lib:SetAutoloadConfig("a"))
  assert(lib:DuplicateConfig("a", "b") and lib:RenameConfig("a", "c"))
  assert(lib:GetAutoloadConfig() == "c" and lib:DeleteConfig("b"))
  dependent:SetValue(30)
  assert(lib:LoadAutoloadConfig() > 0 and dependent.Value == 3)
  assert(lib:ExportConfig() and lib:ImportConfig("json") > 0)
  local narrow = section:AddPair()
  narrow.Instance.AbsoluteSize = Vector2.new(240, 130)
  narrow.Instance:GetPropertyChangedSignal("AbsoluteSize"):Fire()
  assert(narrow.Instance:FindFirstChildOfClass("UIListLayout").FillDirection == Enum.FillDirection.Vertical)
  narrow.Instance.AbsoluteSize = Vector2.new(500, 130)
  narrow.Instance:GetPropertyChangedSignal("AbsoluteSize"):Fire()
  assert(narrow.Instance:FindFirstChildOfClass("UIListLayout").FillDirection == Enum.FillDirection.Horizontal)
  local dlg = window:Dialog({ Title = "Fechar" })
  local backdrop = dlg.Holder:FindFirstChild("Backdrop")
  for _, kind in ipairs({ Enum.UserInputType.Touch, Enum.UserInputType.MouseButton1 }) do
    local press = { UserInputType = kind, Position = Vector2.new(2, 15) }
    beginPointer(backdrop, press)
    backdrop.Activated:Fire(press)
    press.Position = Vector2.new(2, 125)
    input.InputEnded:Fire(press)
    backdrop.Activated:Fire(press)
    assert(dlg.Instance.Parent and not dlg._lifetime._destroyed, "a backdrop drag must not close the dialog")
  end
  local tap = { UserInputType = Enum.UserInputType.Touch, Position = Vector2.new(2, 15) }
  beginPointer(backdrop, tap)
  input.InputEnded:Fire(tap)
  backdrop.Activated:Fire(tap)
  assert(dlg._lifetime._destroyed, "short tap on backdrop closes the dialog")
  dlg = window:Dialog({ Title = "Fechar" })
  local edge = dlg.Instance:FindFirstChildOfClass("UIStroke")
  deferTweens = true
  dlg:Close()
  local original = edge.Transparency
  for tween in pairs(pendingTweens) do
    if tween._object.Name == "Opacity" then tween._object.Value = 0.5 end
  end
  assert(edge.Transparency > original and edge.Transparency < 1, "dialog outline fades")
  finishTweens()
  local other = lib:CreateWindow({ Title = "Second", Animations = true, Theme = { Base = Color3.new(0, 0, 0) } })
  assert(lib:GetTheme().Text.R == 1 and other.Instance.BackgroundColor3.R == 0)
  lib:Destroy()
  assert(not other._destroyed)
  assert(not window._destroyed and lib.Options.speed)
  finishTweens()
  assert(window._destroyed and other._destroyed and not next(lib.Options))
  deferTweens = false
  assert(input.InputBegan:Count() == 0 and input.InputChanged:Count() == 0)
end
integration()
print("Layout, search, profiles, components, input and transition checks passed")

-- layout measurements
local function verticalLayout(root, factor)
  local boxes = {}
  local function place(node, y)
    local height = node.Size.Y.Offset
    local list = node:FindFirstChildOfClass("UIListLayout")
    local pad = node:FindFirstChildOfClass("UIPadding")
    local children = {}
    for _, item in ipairs(node:GetChildren()) do
      if item:IsA("GuiObject") and item.Visible then table.insert(children, item) end
    end
    table.sort(children, function(a, b) return (a.LayoutOrder or 0) < (b.LayoutOrder or 0) end)
    local offset = pad and pad.PaddingTop.Offset or 0
    local content = offset
    if node.AutomaticSize == Enum.AutomaticSize.Y then
      for index, item in ipairs(children) do
        if list and index > 1 then
          offset += list.Padding.Offset
        end
        local h = place(item, y + offset)
        content = math.max(content, offset + h)
        if list then
          offset += h
        end
      end
      height = math.max(height, content + (pad and pad.PaddingBottom.Offset or 0))
    end
    boxes[node] = { top = y * factor, bottom = (y + height) * factor }
    node.AbsoluteSize = Vector2.new(300 * factor, height * factor)
    return height
  end
  place(root, 0)
  return boxes
end

-- entrance and components
local function entranceAndComponents()
  local frames = signal()
  services.RunService = { RenderStepped = frames }
  local lib = loadLibrary()
  local window = lib:CreateWindow({ Title = "Som", Visible = true })
  local panel = window.Instance
  local edge = panel:FindFirstChildOfClass("UIStroke")
  local scale = panel:FindFirstChildOfClass("UIScale")
  local initialScale = scale.Scale
  local launcher = window.Gui:FindFirstChild("Launcher")
  local mini = window:AddMini("Player", { Visible = true })
  local played
  local audio = window:AddToggle("Som", function(on) played = on end)
  local rating = window:AddRate("Nota")
  assert(window.Title == "Som" and #window:GetTabs() == 1 and find(audio.Instance, "Title").Text == "Som")
  audio:SetValue(true)
  assert(played and rating.Value == 0)
  local page = window:AddTab("Opções")
  local compact = page:AddInput({ Id = "Nome", Description = "Seu nome" })
  local clicked = false
  click(find(page:AddButton("Confirmar", function() clicked = true end).Instance, "Button"))
  assert(clicked and #window:GetTabs() == 2 and compact)
  local text = find(audio.Instance, "Title")
  local star = find(rating.Instance, "Star")
  assert(panel.Visible and panel.BackgroundTransparency == 1 and edge.Transparency == 1)
  assert(text.TextTransparency == 1 and star.ImageTransparency == 1, "text and PNGs begin transparent")
  assert(not launcher.Visible and not mini.Instance.Visible and not panel.Interactable)
  frames:Fire(3)
  assert(panel.BackgroundTransparency == 1, "first rendered frame is transparent")
  local previous = 1
  local resting = lib:GetTheme().TransparencyTable.Panel or 0.03
  for n = 1, 24 do
    frames:Fire(1 / 60)
    assert(panel.BackgroundTransparency <= previous and previous - panel.BackgroundTransparency < 0.07)
    previous = panel.BackgroundTransparency
    if n == 12 then
      assert(math.abs(previous - (1 + resting) / 2) < 0.001 and scale.Scale == initialScale)
      assert(edge.Transparency < 1 and edge.Transparency > 0.5)
      assert(math.abs(text.TextTransparency - 0.5) < 0.001 and math.abs(star.ImageTransparency - 0.5) < 0.001)
      window:Fit()
      window:Show()
      assert(panel.BackgroundTransparency == previous, "fit and show preserve the intro")
    end
  end
  frames:Fire(1 / 60)
  assert(panel.BackgroundTransparency == resting and panel.Interactable and frames:Count() == 0)
  assert(launcher.Visible and mini.Instance.Visible and panel.ZIndex > launcher.ZIndex and panel.ZIndex > mini.Instance.ZIndex)
  assert(text.TextTransparency == 0 and star.ImageTransparency == 0, "native text and PNG opacity restored")
  assert(panel.DescendantAdded:Count() == 0, "fade releases its listener")
  for _, node in ipairs(window.Gui:GetDescendants()) do
    if node:IsA("UIStroke") then assert(not node:FindFirstChildOfClass("UIGradient"), "outline must be uniform") end
    assert(not node:IsA("CanvasGroup"), "native rendering for " .. node.Name)
  end
  do
    local originalSize, originalPosition = panel.Size, panel.Position
    deferTweens = true
    for _, action in ipairs({ "Maximize", "Restore" }) do
      window[action](window)
      local resizing, moving
      for tween in pairs(pendingTweens) do
        if tween._object == panel and tween._info[1] == 0.32 then
          if tween._properties.Size then resizing = true end
          if tween._properties.Position then moving = true end
        end
      end
      assert(resizing and moving and scale.Scale == initialScale, "mode changes animate bounds without zoom")
      finishTweens()
    end
    assert(panel.Size.X.Offset == originalSize.X.Offset and panel.Position == originalPosition)
    deferTweens = false
  end
  local viewport = window:GetTabs()[1].Instance
  viewport.CanvasPosition = Vector2.new(0, 192)
  local nested = Instance.new("ScrollingFrame")
  nested.Name = "NestedScroll"
  nested.CanvasPosition = Vector2.new(31, 16)
  nested.Parent = viewport
  Instance.cloneTree = true
  local image = star.Image
  local border = rating.Instance:FindFirstChildOfClass("UIStroke")
  for _, theme in ipairs({ "Light", "Dark", "Exodus" }) do
    lib:SetTheme(theme)
    rating:SetValue(0)
    assert(find(star, "Fill").ImageTransparency == 1)
    click(star)
    assert(star.Image == image and image ~= "" and find(star, "Fill").ImageTransparency == 0)
    rating:SetVisible(false)
    rating:SetVisible(true)
    assert(border.Transparency < 1 and star.Image == image and find(star, "Fill").Image ~= image)
  end
  Instance.cloneTree = false
  local reveal = panel:FindFirstChild("ThemeReveal")
  local views = {}
  for _, node in ipairs(reveal:GetDescendants()) do
    if node.Name == "NestedScroll" then
      assert(node.CanvasPosition.X == 31 and node.Parent.CanvasPosition.Y == 192)
      node.CanvasPosition = Vector2.new(0, 0)
      table.insert(views, node)
    end
  end
  assert(#views == 2 and not viewport:GetAttribute("ExodusSnapshotOffset"))
  local circle = reveal:FindFirstChild("Circle")
  assert(circle.Size.X.Offset == 0 and circle:FindFirstChildOfClass("UICorner").CornerRadius.Scale == 0.5)
  for _ = 1, 25 do
    frames:Fire(1 / 60)
  end
  for _, node in ipairs(views) do
    assert(node.CanvasPosition.Y == 16 and node.Parent.CanvasPosition.Y == 192)
  end
  assert(viewport.CanvasPosition.Y == 192)
  nested:Destroy()
  assert(circle.Size.X.Offset > 0 and circle.Size.X.Offset == circle.Size.Y.Offset)
  for _ = 1, 30 do
    frames:Fire(1 / 60)
  end
  assert(not panel:FindFirstChild("ThemeReveal") and frames:Count() == 0)
  local sub = audio:AddChildren({ Expanded = true })
  local child = sub:AddToggle("Normal")
  local always = audio:AddChildren({ AlwaysVisible = true }):AddToggle("Fixo")
  local parentSurface = audio.Instance.Parent
  assert(not audio.Instance:FindFirstChild("ExodusShadow") and not audio.Instance:FindFirstChild("GlassWash"))
  for _, surface in ipairs({ parentSurface, child.Instance, always.Instance }) do
    assert(surface:FindFirstChild("ExodusShadow") and surface:FindFirstChild("GlassWash").Rotation == 55)
  end
  assert(audio:IsExpanded() and child.Instance.Size.Y.Offset == always.Instance.Size.Y.Offset)
  local function measureEnd(parent, last)
    local branch = parent.Instance.Parent
    local boxes = verticalLayout(branch, scale.Scale)
    local bottom = boxes[branch].bottom
    return math.round((bottom - boxes[last.Instance].bottom) / scale.Scale)
  end
  local other = window:AddToggle("Preferências")
  local inline = other:AddInline():AddToggle("Permanente")
  local open = other:AddChildren({ Expanded = true }):AddToggle("Opção")
  local rhythm = child.Instance.Parent:FindFirstChildOfClass("UIListLayout").Padding.Offset
  assert(rhythm > 0)
  for _ = 1, 3 do
    assert(measureEnd(other, open) == rhythm and measureEnd(audio, always) == rhythm)
    other:SetExpanded(false)
    assert(measureEnd(other, inline) == rhythm and measureEnd(audio, always) == rhythm)
    other:SetExpanded(true)
  end
  local clip = sub.Instance.Parent
  local natural = child.Instance.Size.Y.Offset + 2 * rhythm
  local original = sub.Instance.AbsoluteSize
  local previous = 0
  for _, height in ipairs({ 80, 320, 600, 1600 }) do
    sub.Instance.AbsoluteSize = Vector2.new(300, height * scale.Scale)
    local closing = audio:SetExpanded(false)
    local opening = audio:SetExpanded(true)
    assert(opening > previous and opening <= 0.561 and math.abs(opening - closing - 0.02) < 0.001)
    previous = opening
  end
  assert(math.abs(previous - 0.56) < 0.001)
  sub.Instance.AbsoluteSize = original
  assert(clip.Visible and clip.AutomaticSize == Enum.AutomaticSize.Y)
  deferTweens = true
  audio:SetExpanded(false)
  local collapse
  for tween in pairs(pendingTweens) do
    if tween._object == clip then collapse = tween end
  end
  assert(clip.Visible and clip.Size.Y.Offset == natural and collapse and collapse._properties.Size.Y.Offset == 0)
  assert(collapse._info[1] == 0.25 and collapse._info[3] == Enum.EasingDirection.Out)
  local before = child.Instance.BackgroundTransparency
  assert(clip.DescendantAdded:Count() == 0, "expansion must not capture the subtree")
  clip.Size = UDim2.new(1, 0, 0, math.round(natural / 2))
  assert(child.Instance.BackgroundTransparency == before)
  local midway = clip.Size.Y.Offset
  audio:SetExpanded(true)
  assert(clip.Visible and clip.Size.Y.Offset == midway and midway >= natural / 2 and midway < natural)
  finishTweens()
  assert(clip.Visible and child.Instance.BackgroundTransparency == before and clip.AutomaticSize == Enum.AutomaticSize.Y)
  audio:SetExpanded(false)
  assert(clip.Visible)
  finishTweens()
  assert(not clip.Visible and clip.Size.Y.Offset == 0 and child.Instance.BackgroundTransparency == before)
  assert(measureEnd(audio, always) == rhythm)
  audio:SetExpanded(true)
  finishTweens()
  audio:SetExpanded(false)
  window:Hide()
  for tween in pairs(pendingTweens) do
    if tween._object.Name == "Opacity" then tween._object.Value = 0.5 end
  end
  frames:Fire(0.01)
  for _ = 1, 13 do
    frames:Fire(0.01)
  end
  local nested = find(child.Instance, "Title")
  assert(math.abs(nested.TextTransparency - 0.5) < 0.001, "parent opacity is applied once during collapse")
  window:Show()
  audio:SetExpanded(true)
  finishTweens()
  for _ = 1, 14 do
    frames:Fire(1 / 60)
  end
  assert(nested.TextTransparency == 0 and panel.BackgroundTransparency == resting and panel.Visible)
  assert(star.ImageTransparency == 0 and find(star, "Fill").ImageTransparency == 0)
  deferTweens = false
  local stars = page:AddRate("Muitas", { Max = 20, Description = "Nota" })
  stars:AddChildren():AddLabel("Mais opções")
  local grid = find(stars.Instance, "Stars"):FindFirstChildOfClass("UIGridLayout")
  for _, width in ipairs({ 140, 180, 240, 300, 420, 580, 860 }) do
    for _, item in ipairs({ compact, stars }) do
      item.Instance.AbsoluteSize = Vector2.new(width * scale.Scale, 60)
      item.Instance:GetPropertyChangedSignal("AbsoluteSize"):Fire()
    end
    local row = find(stars.Instance, "Stars")
    local count = grid.FillDirectionMaxCells
    assert(count > 0 and row.Size.X.Offset <= width - 24)
    assert(row.Size.Y.Offset == math.ceil(20 / count) * 32 - 4)
    if row.AnchorPoint.X == 0 then assert(row.Position.Y.Offset + row.Size.Y.Offset + 6 == stars.Instance.Size.Y.Offset) end
    assert(find(compact.Instance, "Input").Size.X.Offset <= width - 24)
  end
  local realDelay, waiting = task.delay, {}
  task.delay = function(seconds, fn)
    if seconds ~= 0.05 then return realDelay(seconds, fn) end
    local thread = coroutine.create(fn)
    table.insert(waiting, thread)
    return thread
  end
  local building = lib:CreateWindow({ Visible = true })
  local custom = building:AddCustom("Construção", {
    Build = function()
      assert(coroutine.resume(table.remove(waiting, 1)))
      assert(not building.Instance.Visible)
    end,
  })
  assert(custom and not building.Instance.Visible)
  assert(coroutine.resume(table.remove(waiting, 1)))
  assert(building.Instance.Visible and building.Instance.BackgroundTransparency == 1)
  task.delay = realDelay
  building:Destroy()
  for _ = 1, 18 do
    frames:Fire(1 / 60)
  end
  assert(building._destroyed)
  local paused = lib:CreateWindow({ Visible = true })
  frames:Fire(1 / 60)
  frames:Fire(5)
  assert(paused.Instance.BackgroundTransparency > 0.90, "stall cannot skip the fade")
  paused:Hide()
  frames:Fire(1)
  assert(paused.Instance.Visible, "exit retains the panel until its fade finishes")
  for _ = 1, 18 do
    frames:Fire(1 / 60)
  end
  assert(not paused.Instance.Visible and frames:Count() == 0)
  local slowed = lib:CreateWindow({ IntroDuration = 0.8, Visible = true })
  frames:Fire(1 / 30)
  for _ = 1, 12 do
    frames:Fire(1 / 30)
  end
  assert(math.abs(slowed.Instance.BackgroundTransparency - (1 + resting) / 2) < 0.001)
  for _ = 1, 13 do
    frames:Fire(1 / 30)
  end
  assert(slowed.Instance.Interactable and frames:Count() == 0)
  local closed = lib:CreateWindow({ IntroDuration = 2, Visible = true })
  closed:Destroy()
  for _ = 1, 18 do
    frames:Fire(1 / 60)
  end
  assert(closed._destroyed and frames:Count() == 0)
  local off = lib:CreateWindow({ Animations = false, Visible = true })
  assert(off.Instance.Visible and frames:Count() == 0)
  local quiet = lib:CreateWindow({ DeferMount = true })
  local floating = quiet:AddMini("Ativa", { Visible = true })
  local enabled = quiet:AddToggle("Ativo", { Default = true })
  local reopen = quiet.Gui:FindFirstChild("Launcher")
  quiet:Mount()
  assert(not quiet.Instance.Visible and quiet:IsMinimized())
  assert(floating:IsVisible() and floating.Instance.Visible and enabled.Value and reopen.Visible)
  assert(floating.Button.BackgroundTransparency == 1 and reopen:FindFirstChild("Reopen").BackgroundTransparency == 1)
  for _ = 1, 9 do
    frames:Fire(1 / 60)
  end
  assert(reopen:FindFirstChild("Reopen").BackgroundTransparency < 1 and floating.Button.BackgroundTransparency < 1)
  for _ = 1, 8 do
    frames:Fire(1 / 60)
  end
  assert(frames:Count() == 0)
  reopen:FindFirstChild("Reopen").Activated:Fire()
  assert(quiet.Instance.Visible and not quiet.Instance.Interactable and quiet.Instance.BackgroundTransparency == 1)
  for _ = 1, 13 do
    frames:Fire(1 / 60)
  end
  assert(math.abs(quiet.Instance.BackgroundTransparency - (1 + resting) / 2) < 0.001)
  assert(floating.Instance.Visible and floating:IsEnabled() and enabled.Value)
  for _ = 1, 13 do
    frames:Fire(1 / 60)
  end
  assert(quiet.Instance.Interactable and quiet.Instance.BackgroundTransparency == resting)
  quiet:Hide()
  for _ = 1, 8 do
    frames:Fire(1 / 60)
  end
  local midway = quiet.Instance.BackgroundTransparency
  assert(midway > resting and midway < 1)
  quiet:Show()
  assert(quiet.Instance.BackgroundTransparency == midway)
  for _ = 1, 14 do
    frames:Fire(1 / 60)
  end
  assert(quiet.Instance.BackgroundTransparency == resting and floating:IsVisible() and enabled.Value)
  quiet:Close()
  assert(not quiet._destroyed and quiet.Instance.Visible)
  for _ = 1, 8 do
    frames:Fire(1 / 60)
  end
  assert(quiet.Instance.BackgroundTransparency > resting and quiet.Instance.BackgroundTransparency < 1 and not quiet._destroyed)
  for _ = 1, 10 do
    frames:Fire(1 / 60)
  end
  assert(quiet._destroyed and frames:Count() == 0)
  lib:Destroy(true)
  services.RunService = nil
end
entranceAndComponents()
print("First frame, fade, outline, automatic layout and child reversal checks passed")

-- exclusive touch and mobile
local function exclusiveTouchAndMobile()
  local lib = loadLibrary()
  input.TouchEnabled, input.KeyboardEnabled, input.MouseEnabled = true, false, false
  local window = lib:CreateWindow({ Visible = true, Animations = false })
  local scale = window.Instance:FindFirstChildOfClass("UIScale").Scale
  local size, view = window.Instance.Size, window.Gui.AbsoluteSize
  assert(math.abs(size.X.Offset * 1.24 - 840) < 1e-6 and math.abs(size.Y.Offset * 1.24 - 520) < 1e-6)
  assert(size.X.Offset * scale <= view.X * 0.78 + 0.01 and size.Y.Offset * scale <= view.Y * 0.78 + 0.01)
  do
    local pages = find(window.Instance, "Pages")
    local limit = pages:FindFirstChildOfClass("UISizeConstraint")
    assert(limit.MaxSize.X == 468)
    window:Maximize()
    assert(math.abs(window.Instance.Size.X.Offset * scale - (view.X - 48)) < 0.001)
    window:SetFullscreen(true)
    assert(math.abs(window.Instance.Size.Y.Offset * scale - view.Y) < 0.001)
    assert(window.Instance:FindFirstChildOfClass("UIScale").Scale == scale and limit.MaxSize.X == 468)
    window:Restore()
    assert(window.Instance.Size.X.Offset == size.X.Offset)
  end
  window:ResetSize(0.75)
  assert(math.abs(window.Instance.Size.X.Offset / size.X.Offset - 0.75) < 0.001)
  assert(math.abs(window.Instance.Size.Y.Offset / size.Y.Offset - 0.75) < 0.001)
  assert(window.Instance:FindFirstChildOfClass("UIScale").Scale == scale)
  window:ResetSize()
  assert(window.Instance.Size.X.Offset == size.X.Offset and window.Instance.Size.Y.Offset == size.Y.Offset)
  local tab = window:AddTab("Touch")
  local slider = tab:AddSlider("Slider", { Min = 0, Max = 100, Default = 0 })
  local toggle = tab:AddToggle("Toggle", { Default = false })
  local hit = find(slider.Instance, "SliderHit")
  local switch = find(toggle.Instance, "Click")
  local scroll = tab.Instance
  assert(scroll.ElasticBehavior == Enum.ElasticBehavior.WhenScrollable)
  hit.AbsolutePosition = Vector2.new(100, 100)
  hit.AbsoluteSize = Vector2.new(200, 30)
  switch.AbsolutePosition = Vector2.new(100, 150)
  switch.AbsoluteSize = Vector2.new(100, 30)
  local finger = { UserInputType = Enum.UserInputType.Touch, Position = Vector2.new(150, 110) }
  beginPointer(hit, finger)
  assert(scroll.ScrollingEnabled and slider.Value == 0, "touch down leaves the list free")
  finger.Position = Vector2.new(152, 140)
  input.InputChanged:Fire(finger)
  input.InputEnded:Fire(finger)
  assert(scroll.ScrollingEnabled and slider.Value == 0, "vertical slider swipe scrolls")
  finger.Position = Vector2.new(120, 110)
  beginPointer(hit, finger)
  finger.Position = Vector2.new(150, 110)
  input.InputChanged:Fire(finger)
  assert(not scroll.ScrollingEnabled and slider.Value == 25, "horizontal drag captures the slider")
  local other = { UserInputType = Enum.UserInputType.Touch, Position = Vector2.new(130, 160) }
  beginPointer(switch, other)
  switch.Activated:Fire(other)
  input.InputEnded:Fire(other)
  assert(not toggle.Value and not scroll.ScrollingEnabled, "second touch cannot click or unlock scroll")
  finger.Position = Vector2.new(350, 110)
  input.InputChanged:Fire(finger)
  finger.Position = Vector2.new(200, 110)
  input.InputChanged:Fire(finger)
  assert(slider.Value == 50 and not scroll.ScrollingEnabled, "drag follows the finger back onto the rail")
  input.InputEnded:Fire(finger)
  assert(scroll.ScrollingEnabled, "scroll restored")
  beginPointer(switch, other)
  assert(scroll.ScrollingEnabled, "toggle never locks the list")
  switch.Activated:Fire(other)
  assert(not toggle.Value)
  other.Position = Vector2.new(130, 174)
  input.InputChanged:Fire(other)
  other.Position = Vector2.new(130, 160)
  input.InputEnded:Fire(other)
  switch.Activated:Fire(other)
  assert(not toggle.Value, "returning to the start cannot turn a swipe into a click")
  beginPointer(switch, other)
  testTime += 0.5
  input.InputEnded:Fire(other)
  switch.Activated:Fire(other)
  assert(not toggle.Value, "holding is not tapping")
  beginPointer(switch, other)
  input.InputEnded:Fire(other)
  switch.Activated:Fire(other)
  assert(toggle.Value and scroll.ScrollingEnabled, "direct tap activates and restores scroll")
  switch.Activated:Fire(other)
  assert(toggle.Value, "one physical click runs only once")
  beginPointer(switch, other)
  input.WindowFocusReleased:Fire()
  assert(scroll.ScrollingEnabled, "focus loss releases scroll")
  local layout = scroll:FindFirstChildOfClass("UIListLayout")
  local function content(height)
    layout.AbsoluteContentSize = Vector2.new(100, height)
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Fire()
  end
  content(1000)
  assert(scroll.ScrollingEnabled and scroll.CanvasSize.Y.Offset > 0)
  content(10)
  assert(not scroll.ScrollingEnabled and scroll.CanvasSize.Y.Offset == 0 and scroll.CanvasPosition.Y == 0)
  local field = find(tab:AddInput("TouchInput", {}).Instance, "Input")
  assert(field.BackgroundTransparency > 0 and field.BackgroundTransparency < 1 and field:FindFirstChild("TapToEdit"))
  assert(window.Instance.BackgroundTransparency <= 0.1)
  local guard = field:FindFirstChild("TapToEdit")
  local focused = false
  function field:CaptureFocus() focused = true end
  beginPointer(guard, other)
  other.Position = Vector2.new(130, 200)
  input.InputChanged:Fire(other)
  input.InputEnded:Fire(other)
  guard.Activated:Fire(other)
  assert(not focused, "swiping over input keeps keyboard closed")
  beginPointer(guard, other)
  guard.Activated:Fire(other)
  assert(not focused)
  input.InputEnded:Fire(other)
  assert(focused, "a completed tap opens the keyboard")
  local nextTab = window:AddTab("Other")
  local nav = nextTab.NavButton
  beginPointer(nav, other)
  other.Position = Vector2.new(130, 160)
  input.InputChanged:Fire(other)
  input.InputEnded:Fire(other)
  nav.Activated:Fire(other)
  assert(window._selectedTab == tab, "sidebar swipes keep the selected tab")
  beginPointer(nav, other)
  input.InputEnded:Fire(other)
  nav.Activated:Fire(other)
  assert(window._selectedTab == nextTab)
  window:SelectTab(tab)
  local footer = window.Instance:FindFirstChild("Footer")
  local row = footer:FindFirstChildOfClass("UIListLayout")
  for _, width in ipairs({ 100, 2000, 120 }) do
    row.AbsoluteContentSize = Vector2.new(width, 30)
    row:GetPropertyChangedSignal("AbsoluteContentSize"):Fire()
    assert(footer.ScrollingEnabled == (width == 2000))
    if width < 2000 then assert(footer.CanvasSize.X.Offset == 0 and footer.CanvasPosition.X == 0) end
  end
  beginPointer(switch, other)
  input.InputEnded:Fire(other)
  assert(not scroll.ScrollingEnabled, "a deliberately disabled scroll stays disabled")
  lib:Destroy(true)
  input.TouchEnabled, input.KeyboardEnabled, input.MouseEnabled = nil, nil, nil
end
exclusiveTouchAndMobile()
print("Exclusive touch, scroll, mobile scale and independent resize checks passed")
do
  local lib = loadLibrary()
  local window = lib:CreateWindow()
  local holder = find(window.Instance, "LogoHolder")
  local title = holder.Parent:FindFirstChild("Title")
  local launcher = find(window.Gui, "Reopen")
  assert(window.Title == "" and not holder.Visible and not holder:FindFirstChild("Icon"))
  assert(find(launcher, "Letter").Visible)
  local left = title.Position.X.Offset
  window:SetTitle("Teste")
  window:SetLogo({ Default = "rbxassetid://123", Kawaii = "rbxassetid://456", Claro = false })
  assert(holder.Visible and title.Position.X.Offset > left and find(holder, "Icon").Image == "rbxassetid://123")
  lib:SetTheme("Kawaii")
  assert(find(holder, "Icon").Image == "rbxassetid://456" and find(launcher, "Icon").Image == "rbxassetid://456")
  lib:SetTheme("Claro")
  assert(not holder.Visible and title.Position.X.Offset == left and find(launcher, "Letter").Visible)
  lib:SetLogo("rbxassetid://789")
  local other = lib:CreateWindow()
  assert(find(find(other.Instance, "LogoHolder"), "Icon").Image == "rbxassetid://789")
  lib:SetTheme("Escuro")
  assert(find(find(other.Instance, "LogoHolder"), "Icon").Image == "rbxassetid://789")
  lib:Destroy(true)
end
local function desktopVisuals()
  input.MouseEnabled, input.KeyboardEnabled, input.TouchEnabled = true, true, false
  Instance.nativeBlur = true
  local lib = loadLibrary()
  local win = lib:CreateWindow({ Logo = true, Title = "Visual", NativeBlur = true, Visible = true, Animations = false })
  local panel = win.Instance
  win.Gui.AbsoluteSize = Vector2.new(1280, 800)
  win:Fit()
  assert(panel.Size.X.Offset == 840 and panel.Size.Y.Offset == 520)
  local blur = panel:FindFirstChild("ExodusBlur")
  assert(blur and blur.Enabled and blur.Strength == Enum.UIBlurStrength.Heavy)
  assert(panel:FindFirstChild("Reflection") and panel:FindFirstChild("ExodusShadow"))
  local tab = win:AddTab({ Title = "Principal", Icon = "exodus.settings" })
  local row = tab:AddSubPage("Visual"):AddRow()
  local left = row:AddSection("Tema")
  local right = row:AddGroup("Preferências", { Default = false })
  local toggle = left:AddToggle("keep", { Default = true })
  assert(right:IsCollapsed() and #win:GetTabs() == 1)
  local logo = find(panel, "LogoHolder"):FindFirstChild("Icon")
  local original = logo.Image
  for _, name in ipairs({ "Kawaii", "Escuro", "Claro", "Ghost Inc" }) do
    assert(lib:SetTheme(name))
    assert(toggle.Value and lib.Options.keep == toggle)
    local caption = find(tab.NavButton, "Title").TextColor3
    assert(find(tab.NavButton, "Icon").ImageColor3 == caption)
    if name == "Claro" then assert(caption.R == 1) end
    if name == "Escuro" then
      assert(caption == lib:GetTheme().InverseText and caption.R > 0.1 and caption.R < 0.2)
    elseif name ~= "Claro" then
      assert(caption.R > 0.8 and find(toggle.Instance, "Thumb").BackgroundColor3.R > 0.8)
    end
    assert(panel:FindFirstChild("ExodusBlur") == blur)
    local artwork = panel:FindFirstChild("ThemeArtwork")
    assert(artwork.Visible, "each built-in theme loads its artwork")
    assert(artwork.ImageTransparency == 0.45, "all artwork keeps the same partial transparency")
    local surface = assert(artwork:FindFirstChild("ThemeSurface"))
    assert(surface.Visible == (name ~= "Kawaii"), "no tint over the transparent illustration")
    assert(surface.BackgroundColor3 == lib:GetTheme().Panel)
    assert(surface.BackgroundTransparency == 0.35, "only the wallpaper tint gets enough transparency to reveal the image")
    assert(surface.ZIndex == artwork.ZIndex)
    assert(surface.Parent == artwork, "tint is confined to the artwork bounds")
    assert(surface:FindFirstChildOfClass("UICorner").CornerRadius.Offset == lib:GetTheme().RadiusTable.Panel)
    assert(panel.BackgroundTransparency <= 0.06, "window surface is less transparent")
    if name == "Kawaii" then
      assert(logo.ImageRectSize.X == 0 and logo.ImageRectOffset.X == 0)
      assert(artwork.Image:find("natsuki%-kawaii") and logo.Image:find("ghost%-kawaii"))
      assert(artwork.ScaleType == Enum.ScaleType.Fit)
      assert(artwork:FindFirstChildOfClass("UIAspectRatioConstraint").AspectRatio == 1000 / 829)
      assert(artwork.AnchorPoint.X == 1 and artwork.Position.X.Scale == 1)
      assert(lib:GetTheme().TitleBar.R ~= lib:GetTheme().Element.R)
    elseif name == "Ghost Inc" then
      assert(artwork.Image:find("ghost%-twilight%.png") and artwork.ScaleType == Enum.ScaleType.Fit)
      assert(not artwork:FindFirstChildOfClass("UIAspectRatioConstraint"))
      assert(logo.Image == original and logo.ImageRectSize.X == 0)
    else
      local file = name == "Claro" and "light%-torii" or "dark%-portrait"
      assert(artwork.Image:find(file) and artwork.ScaleType == Enum.ScaleType.Fit)
      assert(logo.Image:find("ghost%-neutral"))
      local palette = lib:GetTheme()
      assert(palette.ReloadButton == palette.HeaderButtonActive)
      if name == "Claro" then
        assert(palette.Accent.R == 0 and palette.Accent.G == 0 and palette.Accent.B == 0)
      else
        assert(palette.Accent.R == 1 and palette.Accent.G == 1 and palette.Accent.B == 1)
        assert(palette.AccentInk == palette.InverseText and palette.Checkmark == palette.InverseText)
        assert(find(toggle.Instance, "Thumb").BackgroundColor3 == palette.InverseText)
        assert(find(tab.NavButton, "Title").TextColor3 == palette.InverseText)
      end
      assert(palette.SelectorColors.Toggle == palette.SelectionThumb and palette.CloseButton.R > palette.CloseButton.B)
      assert(not panel:FindFirstChild("Glass").Enabled)
    end
  end
  lib:SetTheme("Claro")
  win:AddConfigTab({ IdPrefix = "Style" })
  local picker = lib.Options["Style.Accent"]
  local gold, green = Color3.fromRGB(255, 206, 25), Color3.fromRGB(8, 147, 80)
  local slider = tab:AddSlider("StyledSlider", { Default = 20, Accent = green })
  local check = tab:AddCheckbox("StyledCheck", { Default = true })
  local track = find(toggle.Instance, "Track")
  local fill = find(slider.Instance, "Fill")
  assert(picker.Value.R == 0 and fill.BackgroundColor3 == green)
  picker:SetValue(gold)
  assert(track.BackgroundColor3 == gold and fill.BackgroundColor3 == green)
  assert(find(check.Instance, "Checkmark").ImageColor3 == lib:GetTheme().Text)
  check:SetAccent(Color3.new(0, 0, 0))
  assert(find(check.Instance, "Checkmark").ImageColor3.R == 1)
  lib:SetTheme("Escuro")
  assert(picker.Value == lib:GetTheme().Accent and picker.Value ~= gold)
  picker:SetValue(green)
  assert(track.BackgroundColor3 == green)
  lib:SetAccent(nil)
  assert(track.BackgroundColor3.R == 1 and picker.Value.R == 1)
  lib:SetTheme("Light")
  assert(picker.Value == gold and track.BackgroundColor3 == gold)
  slider:SetAccent(nil)
  assert(fill.BackgroundColor3 == gold)
  lib:SetAccent(nil)
  assert(picker.Value.R == 0 and track.BackgroundColor3.R == 0 and fill.BackgroundColor3.R == 0)
  local auto = lib:SetTheme({ Base = Color3.new(1, 1, 1) })
  assert(not find(panel, "ThemeSurface").Visible, "theme without artwork keeps its single original background")
  assert(auto.Text.R == 0 and auto.Accent.R == 0 and auto.Checkmark.R == 1)
  local mint = Color3.fromRGB(170, 255, 210)
  lib:CreateTheme("Mint", { Base = Color3.new(0, 0, 0), Variation = Color3.new(1, 1, 1), Contrast = mint })
  local palette = lib:SetTheme("Mint")
  assert(palette.Text == mint and palette.InputText == mint and palette.Icon == mint)
  assert(palette.Checkmark.R == 0 and palette.HeaderButtonActive.R == 1)
  tab:SetIcon("exodus.catalog.back")
  assert(find(tab.NavButton, "Icon").ImageColor3.R == 0)
  lib:SetAccent(Color3.new(0, 0, 0))
  assert(find(tab.NavButton, "Icon").ImageColor3 == mint)
  lib:CreateTheme("Flat", { Blur = { Enabled = false } })
  lib:SetTheme("Flat")
  assert(not panel:FindFirstChild("ExodusBlur"))
  lib:SetTheme("Exodus")
  win:Maximize()
  assert(win:IsMaximized() and panel.Size.X.Offset == 1232 and panel.Size.Y.Offset == 752)
  win:SetViewportMode(true)
  assert(win:IsFullscreen() and panel.Size.X.Offset == 1280 and panel.Size.Y.Offset == 800)
  win:Restore()
  assert(panel.Size.X.Offset == 840 and panel.Size.Y.Offset == 520)
  local grip = panel:FindFirstChild("ResizeGrip")
  local scale = panel:FindFirstChildOfClass("UIScale")
  beginPointer(grip, { UserInputType = Enum.UserInputType.MouseButton1, Position = Vector2.new(445, 200) })
  gripMove(Vector2.new(445, 252))
  assert(scale.Scale == 1 and panel.Size.X.Offset == 840 and panel.Size.Y.Offset == 572)
  gripRelease()
  assert(not win:IsFullscreen())
  lib:Destroy(true)
  input.MouseEnabled, input.KeyboardEnabled, input.TouchEnabled = nil, nil, nil
  Instance.nativeBlur = nil
end
desktopVisuals()
print("Desktop geometry, native blur, themed artwork and nested columns passed")
local function cameraFallback()
  local world, camera = Instance.new("Workspace"), Instance.new("Camera")
  local previousRun = services.RunService
  local frames = signal()
  services.Workspace, services.Lighting, services.RunService = world, Instance.new("Lighting"), { PreRender = frames }
  local oldVector, oldFrame = Vector3, CFrame
  Vector3 = { new = function(x, y, z) return { X = x, Y = y, Z = z } end }
  CFrame = {
    new = function(x, y, z)
      return setmetatable({ x, y, z }, { __mul = function(_, b) return b end })
    end,
  }
  camera.CFrame = CFrame.new(0, 0, 0)
  camera.ViewportSize, camera.NearPlaneZ, camera.FieldOfView = Vector2.new(1280, 720), -0.5, 70
  world.CurrentCamera = camera
  Instance.nativeBlur = nil
  local standard = loadLibrary()
  local plain = standard:CreateWindow({ Visible = true, Animations = false })
  plain.Instance:GetPropertyChangedSignal("Visible"):Fire()
  assert(standard:GetTheme().TransparencyTable.Panel == 0.06)
  assert(frames:Count() == 0 and #camera:GetChildren() == 0)
  standard:Destroy(true)
  Instance.nativeBlur = true
  local lib = loadLibrary()
  local w = lib:CreateWindow({ Visible = true, Animations = false, CameraGlass = true })
  local visible = w.Instance:GetPropertyChangedSignal("Visible")
  visible:Fire()
  assert(frames:Count() == 1 and camera:FindFirstChild("ExodusNear").FarIntensity == 0)
  assert(not w.Instance:FindFirstChild("ExodusBlur"))
  local near = camera:FindFirstChild("ExodusNear")
  assert(near.Enabled and near.FocusDistance > 1 and near.NearIntensity == 0.8)
  local folder = camera:FindFirstChild("ExodusBackdrop")
  assert(#folder:GetChildren() == 7)
  frames:Fire()
  w.Instance.AbsolutePosition = Vector2.new(10, 25)
  frames:Fire()
  assert(folder.Parent == camera)
  w:Hide()
  visible:Fire()
  assert(frames:Count() == 0 and #camera:GetChildren() == 0)
  local existing = Instance.new("DepthOfFieldEffect")
  existing.Enabled, existing.Parent = true, services.Lighting
  w:Show()
  visible:Fire()
  assert(camera:FindFirstChild("ExodusBackdrop") and camera:FindFirstChild("ExodusNear") and existing.Enabled)
  lib:Destroy(true)
  assert(frames:Count() == 0 and #camera:GetChildren() == 0 and existing.Enabled)
  Instance.nativeBlur = nil
  services.Workspace, services.Lighting, services.RunService = nil, nil, previousRun
  Vector3, CFrame = oldVector, oldFrame
end
cameraFallback()
print("Camera fallback lifecycle and existing effects passed")
local function stagedBuild()
  local lib = loadLibrary()
  local window = lib:CreateWindow({ DeferMount = true, Visible = true })
  local waits = 0
  local previous = task.wait
  task.wait = function()
    waits += 1
    assert(window._mountPending)
    coroutine.yield()
  end
  local thread = coroutine.create(function()
    local tab = window:AddTab("Build")
    for i = 1, 15 do
      tab:AddToggle("Batch" .. i, { Title = "Item " .. i })
    end
    window:Mount()
  end)
  while coroutine.status(thread) ~= "dead" do
    local ok, err = coroutine.resume(thread)
    assert(ok, err)
  end
  task.wait = previous
  assert(waits >= 2 and not window._mountPending and lib.Options.Batch15)
  lib:Destroy(true)
end
stagedBuild()
print("Staged component construction checks passed")
do
  local originalHttp, originalOs = game.HttpGet, os
  local failed, offset = true, 0
  os = setmetatable({ clock = function() return originalOs.clock() + offset end }, { __index = originalOs })
  game.HttpGet = function(self, url)
    if failed and (url:find("natsuki-kawaii", 1, true) or url:find("ghost-kawaii", 1, true)) then error("temporary download failure") end
    return originalHttp(self, url)
  end
  local lib = loadLibrary()
  lib:SetTheme("Kawaii")
  local first = #delayedQueue + 1
  local win = lib:CreateWindow({ Title = "Kawaii retry", Logo = true, Animations = false })
  local art = win.Instance:FindFirstChild("ThemeArtwork")
  assert(not art.Visible, "failed artwork download is pending")
  failed, offset = false, 6
  local last = #delayedQueue
  for i = first, last do
    if coroutine.status(delayedQueue[i]) ~= "dead" then
      local ok, err = coroutine.resume(delayedQueue[i])
      assert(ok, err)
    end
  end
  assert(art.Visible and art.Image:find("natsuki%-kawaii"), "artwork recovers without another theme switch")
  assert(find(win.Instance, "LogoHolder"):FindFirstChild("Icon").Image:find("ghost%-kawaii"), "themed logo recovers after a temporary failure")
  assert(not art:FindFirstChild("ThemeSurface").Visible, "recovered illustration stays untinted")
  lib:Destroy(true)
  game.HttpGet, os = originalHttp, originalOs
end
print("Kawaii artwork and logo download recovery checks passed")
do
  local exists, read, write, http = shared.isfile, shared.readfile, shared.writefile, game.HttpGet
  local attempts, repaired = 0, false
  shared.isfile = function() return true end
  shared.readfile = function() return "\137PNG\r\n\26\npartial" end
  shared.writefile = function(path, data)
    if path:find("natsuki-kawaii", 1, true) then repaired = data:sub(-8, -5) == "IEND" end
  end
  game.HttpGet = function(self, url)
    if url:find("natsuki-kawaii", 1, true) then
      attempts += 1
      if attempts == 1 then return shared.readfile() end
    end
    return http(self, url)
  end
  local lib = loadLibrary()
  lib:SetTheme("Kawaii")
  local win = lib:CreateWindow({ Title = "Cache", Animations = false })
  assert(repaired and attempts == 2 and find(win.Instance, "ThemeArtwork").Visible)
  lib:Destroy(true)
  shared.isfile, shared.readfile, shared.writefile, game.HttpGet = exists, read, write, http
end
print("Truncated image cache and download recovery passed")
do
  local lib = loadLibrary()
  lib:SetTheme("Kawaii")
  local first = #delayedQueue + 1
  local win = lib:CreateWindow({ Title = "Decode", Logo = true, Animations = false })
  local art = find(win.Instance, "ThemeArtwork")
  local logo = find(win.Instance, "LogoHolder"):FindFirstChild("Icon")
  assert(art.Image:find("natsuki%-kawaii%.png") and logo.Image:find("ghost%-kawaii%.png"))
  local originalArt, originalLogo = art.Image, logo.Image
  art.IsLoaded, logo.IsLoaded = false, false
  for i = first, #delayedQueue do
    local t = delayedQueue[i]
    if coroutine.status(t) ~= "dead" then assert(coroutine.resume(t)) end
  end
  assert(art.Image:find("natsuki%-kawaii%.png") and logo.Image:find("ghost%-kawaii%.png"))
  assert(art.Image ~= originalArt and logo.Image ~= originalLogo, "failed image addresses must be replaced")
  lib:Destroy(true)
end
print("Theme artwork and logo retry passed")
do
  local http, service = game.HttpGet, game.GetService
  local mirrors = {}
  game.HttpGet = function(self, url)
    if url:find("/assets/themes/", 1, true) then
      if url:find("raw.githubusercontent.com", 1, true) then error("DNS resolve") end
      assert(url:find("cdn.jsdelivr.net", 1, true))
      mirrors[url:match("/([^/]+)%.png$")] = true
    end
    return http(self, url)
  end
  game.GetService = function(self, name)
    if name == "ContentProvider" then return { PreloadAsync = function() coroutine.yield() end } end
    return service(self, name)
  end
  local lib = loadLibrary()
  local win = lib:CreateWindow({ Title = "Network", Logo = true, Animations = true })
  for _, pair in ipairs({
    { "Claro", "light-torii", "ghost-neutral" },
    { "Escuro", "dark-portrait", "ghost-neutral" },
    {
      "Kawaii",
      "natsuki-kawaii",
      "ghost-kawaii",
    },
  }) do
    lib:SetTheme(pair[1])
    local art = find(win.Instance, "ThemeArtwork")
    local logo = find(win.Instance, "LogoHolder"):FindFirstChild("Icon")
    assert(art.Visible and art.Image:find(pair[2], 1, true) and mirrors[pair[2]], pair[1])
    assert(logo.Image:find(pair[3], 1, true) and mirrors[pair[3]], pair[3])
  end
  lib:Destroy(true)
  game.HttpGet, game.GetService = http, service
end
print("Theme switches with raw host offline and stalled preload passed")
