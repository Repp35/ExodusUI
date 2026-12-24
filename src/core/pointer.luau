--!strict
--!optimize 2
-- [[ pointer ]]

local Spec = require(script.Parent.Parent.foundation.spec)
local Pointer = {}
local entries, connections = {}, {}
local TAP_SECONDS, SLOP_SQ = 0.32, Spec.DRAG_START_SQ
local accepted = setmetatable({}, { __mode = "k" })
local pending = setmetatable({}, { __mode = "k" })
local dismissals = {}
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
local function displaced(current, pos)
  local dx, dy = pos.X - current.x, pos.Y - current.y
  return dx * dx + dy * dy >= SLOP_SQ, dx, dy
end
function Pointer.dismissible(life, area, close)
  local function setOpen(open) dismissals[area] = open and close or nil end
  life:onDestroy(function() dismissals[area] = nil end)
  return setOpen
end
local function release(cancelled, position)
  local old = session
  if not old then return end
  session = nil
  position = position or old.event.Position
  local tapped = not cancelled and not old.moved and not displaced(old, position) and (not old.touch or os.clock() - old.time <= TAP_SECONDS)
  if tapped and old.outside then
    for area, close in pairs(old.outside) do
      if dismissals[area] == close and not pointInside(area, position) then close() end
    end
  end
  local entry = old.owner
  if not entry then return end
  if old.lock then old.lock.ScrollingEnabled = old.saved end
  local event = old.event
  local tap = tapped and available(entry.area) and pointInside(entry.area, position)
  if old.drag and entry.finish then entry.finish(tap) end
  for _, observer in ipairs(entry.observers or {}) do
    if observer.finish then observer.finish() end
  end
  if not tap then return end
  if old.touch and entry.horizontal then entry.changed(event) end
  if entry.click then
    accepted[event] = { owner = entry }
    for _, run in ipairs(old.queued or {}) do
      run()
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
  lastPosition, lastTime = event.Position, os.clock()
  session.owner = entry
  if entry.start and not (session.touch and entry.horizontal) then session.drag = entry.start(event) ~= false end
  if not session or session.owner ~= entry then return end
  for _, observer in ipairs(entry.observers or {}) do
    if observer.press then observer.press(event) end
  end
end

-- stop if unused
local function stopIfUnused()
  if next(entries) then return end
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
  connect(input.InputBegan, function(event, processed)
    if event.KeyCode == Enum.KeyCode.Escape or event.KeyCode == Enum.KeyCode.ButtonB then
      for _, close in pairs(dismissals) do
        close()
      end
      return
    end
    if not primary(event) or not event.Position then return end
    local candidate = pending[event]
    pending[event] = nil
    accepted[event] = nil
    if session and session.owner then
      if not session.suspended then return end
      release(true)
    end
    session = { touch = event.UserInputType == Enum.UserInputType.Touch, time = os.clock(), event = event, x = event.Position.X, y = event.Position.Y }
    if not processed then
      for area, close in pairs(dismissals) do
        if not pointInside(area, event.Position) then
          session.outside = session.outside or {}
          session.outside[area] = close
        end
      end
    end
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
    local moved, dx, dy = displaced(current, event.Position)
    local firstMove = moved and not current.moved
    if moved then current.moved = true end
    if not current.owner then return end
    local entry = current.owner
    if not available(entry.area) then
      release(true)
      return
    end
    if current.touch and entry.stopOutside then
      if not pointInside(entry.area, event.Position) then
        if current.lock then
          current.lock.ScrollingEnabled = current.saved
          current.lock = nil
        end
        current.suspended = true
        current.moved = true
        return
      end
      if current.suspended then
        current.suspended = false
        if not current.drag then
          release(true)
          return
        end
        firstMove = entry.horizontal
      end
    end
    if firstMove and current.touch and entry.horizontal and (current.drag or math.abs(dx) > math.abs(dy) * 1.25) then
      local parent = entry.area.Parent
      while parent and not parent:IsA("ScrollingFrame") do
        parent = parent.Parent
      end
      if parent then
        current.lock, current.saved = parent, parent.ScrollingEnabled
        parent.ScrollingEnabled = false
      end
      current.drag = entry.start(event) ~= false
      return
    end
    if current.drag then
      if not current.moved and entry.threshold then return end
      if entry.stopOutside and not pointInside(entry.area, event.Position) then
        current.drag = false
        current.moved = true
        if entry.finish then entry.finish() end
      else
        entry.changed(event)
      end
    elseif not pointInside(entry.area, event.Position) then
      release(true)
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
      release(event.UserInputState == Enum.UserInputState.Cancel, event.Position)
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
    if session and session.event == event then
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
  if session and session.lock == area then
    session.saved = enabled
  else
    area.ScrollingEnabled = enabled
  end
end

-- pointer / drag
function Pointer.drag(life, area, start, changed, finish, options)
  options = options or {}
  local entry = register(area)
  entry.horizontal = options.horizontal
  entry.threshold = options.threshold
  entry.start, entry.changed, entry.finish, entry.stopOutside = start, changed, finish, options.stopOutside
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
      if session and session.event == event and session.owner == entries[button] then
        local args = table.pack(...)
        session.queued = session.queued or {}
        table.insert(session.queued, function() activate(event, table.unpack(args, 1, args.n)) end)
        return
      end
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
