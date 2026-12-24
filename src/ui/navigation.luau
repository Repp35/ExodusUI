--!strict
--!optimize 2
-- [[ navigation ]]

local State = require(script.Parent.Parent.foundation.state)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Layout = require(script.Parent.Parent.foundation.layout)
local Navigation = {}

-- search normalization
local function normalize(text)
  local value = string.lower(tostring(text or ""))
  return (
    value:gsub("[\195][\128-\191]", function(letter)
      for _, pair in ipairs({
        { "áàãâäÁÀÃÂÄ", "a" },
        { "éêèÉÊÈ", "e" },
        { "íÍ", "i" },
        { "óôõÓÔÕ", "o" },
        { "úüÚÜ", "u" },
        {
          "çÇ",
          "c",
        },
      }) do
        if pair[1]:find(letter, 1, true) then return pair[2] end
      end
      return letter
    end)
  )
end

-- dependency
local function dependency(handle, rule, method)
  if not rule or not handle[method] then return end
  local id = type(rule) == "table" and rule.Id or rule
  if type(id) ~= "string" or id == handle.Id then return end
  local function update(value)
    local show = value == true
    if type(rule) == "table" then
      if rule.Equals ~= nil then show = value == rule.Equals end
      if rule.Not then show = not show end
    end
    handle[method](handle, show)
  end
  State.watch(id, handle.Instance, update)
end

-- navigation / track
function Navigation.track(ctx, handle, config)
  if type(config) ~= "table" then return end
  handle.IgnoreConfig = handle.IgnoreConfig or config.IgnoreConfig == true
  dependency(handle, config.VisibleWhen, "SetVisible")
  dependency(handle, config.EnabledWhen, "SetEnabled")
  if ctx.dialog then return end
  local node = handle.Instance
  local aliases = config.Aliases or ""
  if type(aliases) == "table" then aliases = table.concat(aliases, " ") end
  ctx.window._index[node] = { handle = handle, aliases = normalize(aliases), title = config.Title or config.Text }
  node.Destroying:Connect(function() ctx.window._index[node] = nil end)
end

-- navigation / scroll to
function Navigation.scrollTo(ctx, page, node)
  if not page.Parent or not node.Parent then return end
  local currentY = page.CanvasPosition and page.CanvasPosition.Y or 0
  local y = currentY + (node.AbsolutePosition.Y - page.AbsolutePosition.Y) / Layout.scale(page)
  ctx.motion:to(page, { CanvasPosition = Vector2.new(0, math.max(0, y - Spec.INSET)) })
end

-- navigation / attach
function Navigation.attach(window, ctx)
  window._index = {}
  window._containers = setmetatable({}, { __mode = "k" })
  function window:Search(query)
    local results = {}
    local term = normalize(query):match("^%s*(.-)%s*$")
    if term == "" then return results end
    for node, record in pairs(self._index) do
      local label = node:FindFirstChild("Title")
      local desc = node:FindFirstChild("Description")
      local title = label and label.Text or record.title or record.handle.Id
      if not title or not node.Parent then continue end
      local text = normalize(title .. " " .. (desc and desc.Text or "") .. " " .. (record.handle.Id or "")) .. " " .. record.aliases
      if not text:find(term, 1, true) then continue end
      local parent, route, tab, topic = node.Parent, {}, nil, nil
      while parent do
        local container = self._containers[parent]
        if container then
          if container.Kind == "Page" then
            if not parent.Visible then break end
            topic = topic or container
          end
          table.insert(route, 1, container)
        end
        if parent.Name == "Page" then
          for _, page in ipairs(self._tabs) do
            if page.Instance == parent then
              tab = page
              break
            end
          end
          break
        end
        parent = parent.Parent
      end
      if not tab or not tab.NavButton.Visible then continue end
      local result = { Title = title, Handle = record.handle, Tab = tab, Page = topic or tab }
      function result:Select()
        if not node.Parent then return end
        tab:Select()
        local delay = Motion.Duration.Expand
        for _, container in ipairs(route) do
          if container.SetExpanded then
            delay = math.max(delay, container:SetExpanded(true) or 0)
          elseif container.SetCollapsed then
            delay = math.max(delay, container:SetCollapsed(false) or 0)
          end
        end
        ctx.lifetime:delay(ctx.animations and delay or 0, function()
          if not node.Parent then return end
          if window._selectedTab ~= tab then return end
          Navigation.scrollTo(ctx, tab.Instance, node)
          local edge = node:FindFirstChildOfClass("UIStroke")
          if edge then
            local base = edge.Transparency
            edge.Transparency = Spec.OUTLINE_PRESS_TRANSPARENCY
            ctx.motion:to(edge, { Transparency = base }, Motion.Duration.MiniReveal)
          end
        end)
      end
      table.insert(results, result)
    end
    table.sort(results, function(a, b) return a.Title < b.Title end)
    return results
  end
  function window:OpenSearch()
    return self:Dialog({
      Title = "Pesquisar",
      Buttons = { { Title = "Fechar" } },
      Build = function(dialog)
        local section = dialog:AddSection()
        local field = section:AddInput("__ExodusSearch", { Title = "Buscar", Placeholder = "Pesquisar componentes", IgnoreConfig = true })
        if not field then return end
        local box = field.Instance:FindFirstChild("Input")
        local rows, limit = {}, 30
        local motion = Motion.new(dialog._lifetime, ctx.animations)
        local more, previousTerm
        local function show(node)
          node.Visible = false
          Motion.reveal(motion, node, true, nil, Motion.Curve.Enter, Motion.Duration.Surface)
        end
        local function hide(node)
          if node.Visible then Motion.reveal(motion, node, false, nil, nil, 0) end
        end
        local function render()
          local term = normalize(box.Text):match("^%s*(.-)%s*$")
          if term ~= previousTerm then
            previousTerm = term
            limit = 30
            dialog.Body.CanvasPosition = Vector2.new(0, 0)
          end
          local results = window:Search(term)
          for index = 1, math.min(limit, #results) do
            local result = results[index]
            local row = rows[index]
            if not row then
              row = {}
              rows[index] = row
              row.button = section:AddButton({
                Title = result.Title,
                Description = result.Tab.Title,
                Callback = function()
                  if not row.result or not row.button.Instance.Visible then return end
                  dialog:Close()
                  row.result:Select()
                end,
              })
            end
            local changed = not row.result or row.result.Handle ~= result.Handle
            if changed then hide(row.button.Instance) end
            row.result = result
            row.button:SetTitle(result.Title)
            local path, page = {}, result.Page
            while page do
              table.insert(path, 1, page.Title)
              page = page.ParentPage
            end
            row.button:SetDescription(table.concat(path, " / "))
            if changed or not row.button.Instance.Visible then show(row.button.Instance) end
          end
          for index = math.min(limit, #results) + 1, #rows do
            rows[index].result = nil
            hide(rows[index].button.Instance)
          end
          if #results > limit and not more then
            more = section:AddButton({
              Title = "Ver mais resultados",
              Callback = function()
                limit += 30
                render()
              end,
            })
            more.Instance.LayoutOrder = 100000
            show(more.Instance)
          end
          if more then
            if #results <= limit then
              hide(more.Instance)
            elseif not more.Instance.Visible then
              show(more.Instance)
            end
          end
        end
        dialog._lifetime:connect(box:GetPropertyChangedSignal("Text"), render)
        render()
        pcall(function() box:CaptureFocus() end)
      end,
    })
  end
end

return Navigation
