--!strict
--!optimize 2
-- [[ pointer ]]

local Pointer = {}
local entries, scrolls, connections = {}, {}, {}
local accepted = setmetatable({}, { __mode = "k" })
local pending = setmetatable({}, { __mode = "k" })
local session, lastPosition, lastTime
function Pointer.recentPosition()
  if lastTime and os.clock() - lastTime < 5 then return lastPosition end
  return nil
end
local function primary(event) return event and (event.UserInputType == Enum.UserInputType.MouseButton1 or event.UserInputType == Enum.UserInputType.Touch) end

-- point inside
local function pointInside(area, pos)
  if not pos then return false end
  local p, s = area.AbsolutePosition, area.AbsoluteSize
  return pos.X >= p.X and pos.X <= p.X + s.X and pos.Y >= p.Y and pos.Y <= p.Y + s.Y
end

-- available
local function available(area)
  local node = area
  while node do
    if node:IsA("GuiObject") and (node.Visible == false or node.Interactable == false or node:GetAttribute("ExodusHiding")) then return false end
    if node:IsA("ScreenGui") and node.Enabled == false then return false end
    node = node.Parent
  end
  return area.Parent ~= nil
end

-- topmost
local function topmost(area, pos)
  local node = area
  while node and not node:IsA("BasePlayerGui") do
    node = node.Parent
  end
  if not node then return true end
  local ok, objects = pcall(function() return node:GetGuiObjectsAtPosition(pos.X, pos.Y) end)
  if not ok then return true end
  for _, object in ipairs(objects) do
    local ancestor = object
    while ancestor and ancestor ~= node do
      if entries[ancestor] and available(ancestor) then return ancestor == area end
      ancestor = ancestor.Parent
    end
  end
  return true
end

-- scroll lock
local function lockScroll()
  for scroll, state in pairs(scrolls) do
    state.saved = scroll.ScrollingEnabled
    scroll.ScrollingEnabled = false
  end
end
local function unlockScroll()
  for scroll, state in pairs(scrolls) do
    if state.saved ~= nil then scroll.ScrollingEnabled = state.saved end
    state.saved = nil
  end
end

-- release
local function release(cancelled)
  if not session then return end
  local old = session
  session = nil
  if cancelled then accepted[old.event] = nil end
  if old.owner then
    unlockScroll()
    if old.drag and old.owner.finish then old.owner.finish() end
    for _, observer in ipairs(old.owner.observers or {}) do
      if observer.finish then observer.finish() end
    end
  end
end

-- claim
local function claim(entry, event)
  if
    not session
    or session.event ~= event
    or session.owner
    or session.moved
    or not event.Position
    or event.Position.X ~= session.x
    or event.Position.Y ~= session.y
    or not available(entry.area)
    or not pointInside(entry.area, event.Position)
    or not topmost(entry.area, event.Position)
  then
    return
  end
  session.owner = entry
  lockScroll()
  if entry.start then session.drag = entry.start(event) ~= false end
  if not session or session.owner ~= entry then return end
  if entry.click then accepted[event] = { owner = entry } end
  for _, observer in ipairs(entry.observers or {}) do
    if observer.press then observer.press(event) end
  end
end

-- stop if unused
local function stopIfUnused()
  if next(entries) or next(scrolls) then return end
  release(true)
  for _, connection in ipairs(connections) do
    connection:Disconnect()
  end
  table.clear(connections)
  table.clear(pending)
  table.clear(accepted)
end

-- ensure
local function ensure()
  if #connections > 0 then return end
  local input = game:GetService("UserInputService")
  local function connect(signal, fn)
    if signal then table.insert(connections, signal:Connect(fn)) end
  end
  connect(input.InputBegan, function(event)
    if not primary(event) or not event.Position then return end
    lastPosition, lastTime = event.Position, os.clock()
    local candidate = pending[event]
    pending[event] = nil
    accepted[event] = nil
    if session then return end
    session = { event = event, x = event.Position.X, y = event.Position.Y }
    if candidate then claim(candidate, event) end
  end)
  connect(input.InputChanged, function(event)
    local current = session
    if not current or not event.Position then return end
    if
      current.event ~= event
      and not (current.event.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement)
    then
      return
    end
    if event.Position.X ~= current.x or event.Position.Y ~= current.y then current.moved = true end
    if not current.owner then return end
    local entry = current.owner
    if not available(entry.area) then
      release(true)
      return
    end
    if current.drag then
      if entry.stopOutside and not pointInside(entry.area, event.Position) then
        current.drag = false
        accepted[current.event] = nil
        if entry.finish then entry.finish() end
      else
        entry.changed(event)
      end
    elseif not pointInside(entry.area, event.Position) then
      accepted[current.event] = nil
    end
  end)
  connect(input.InputEnded, function(event)
    pending[event] = nil
    if
      session
      and (
        session.event == event
        or (event.UserInputType == Enum.UserInputType.MouseButton1 and session.event.UserInputType == Enum.UserInputType.MouseButton1)
      )
    then
      release(event.UserInputState == Enum.UserInputState.Cancel)
    end
  end)
  connect(input.WindowFocusReleased, function()
    release(true)
    table.clear(pending)
  end)
end

-- register
local function register(area)
  local entry = entries[area]
  if entry then return entry end
  ensure()
  entry = { area = area }
  entries[area] = entry
  entry.began = area.InputBegan:Connect(function(event)
    if not primary(event) or not event.Position then return end
    if session then
      claim(entry, event)
    else
      local old = pending[event]
      if not old or topmost(area, event.Position) then pending[event] = entry end
    end
  end)
  entry.destroying = area.Destroying:Connect(function()
    if session and session.owner == entry then release(true) end
    entries[area] = nil
    entry.began:Disconnect()
    entry.destroying:Disconnect()
    stopIfUnused()
  end)
  return entry
end

-- pointer / watch
function Pointer.watch(area, press, finish)
  local entry = register(area)
  entry.click = true
  if press or finish then
    entry.observers = entry.observers or {}
    table.insert(entry.observers, { press = press, finish = finish })
  end
end

-- pointer / scroll
function Pointer.scroll(area)
  if scrolls[area] then return end
  local state = {}
  scrolls[area] = state
  if session and session.owner then
    state.saved = area.ScrollingEnabled
    area.ScrollingEnabled = false
  end
  area.Destroying:Connect(function()
    scrolls[area] = nil
    stopIfUnused()
  end)
end

-- pointer cancellation and scrolling
function Pointer.cancelInside(area)
  local node = session and session.owner and session.owner.area
  while node do
    if node == area then
      release(true)
      return
    end
    node = node.Parent
  end
end
function Pointer.setScrolling(area, enabled)
  local state = scrolls[area]
  if state and session and session.owner then
    state.saved = enabled
    area.ScrollingEnabled = false
  else
    area.ScrollingEnabled = enabled
  end
end

-- pointer / drag
function Pointer.drag(life, area, start, changed, finish, stopOutside)
  local entry = register(area)
  entry.start, entry.changed, entry.finish, entry.stopOutside = start, changed, finish, stopOutside
  local function cancel()
    if session and session.owner == entry then release(true) end
  end
  life:onDestroy(cancel)
  return cancel
end

-- pointer / activate
function Pointer.activate(life, button, fn)
  Pointer.watch(button)
  local last
  local function activate(event, ...)
    if primary(event) then
      local claim = accepted[event]
      if not claim or claim.owner.area ~= button or last == claim or not available(button) then return end
      last = claim
    end
    fn(event, ...)
  end
  if life then return life:connect(button.Activated, activate) end
  return button.Activated:Connect(activate)
end

return Pointer
