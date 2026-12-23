--!strict
--!optimize 2
-- [[ shortcuts ]]

local State = require(script.Parent.Parent.foundation.state)
local Shortcuts = {}

-- shortcuts / key
function Shortcuts.key(input)
  local kind = input.UserInputType
  if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2 or kind == Enum.UserInputType.MouseButton3 then return kind end
  if input.KeyCode ~= Enum.KeyCode.Unknown then return input.KeyCode end
end
function Shortcuts.valid(key)
  return typeof(key) == "EnumItem" and (key.EnumType == Enum.KeyCode or (key.EnumType == Enum.UserInputType and key.Name:match("^MouseButton[123]$") ~= nil))
end

-- shortcuts / attach
function Shortcuts.attach(window, lifetime, busy)
  local actions, controls = {}, {}
  local capturing
  function window:_shortcut(handle, control)
    controls[handle] = control
    control.life:onDestroy(function()
      if capturing == control then capturing = nil end
      controls[handle] = nil
      control.release()
    end)
    return function()
      local old = capturing
      capturing = nil
      if old then old.finish() end
      if old ~= control then
        capturing = control
        return true
      end
      return false
    end
  end
  local input = game:GetService("UserInputService")
  local function release(action)
    if action.mode == "Hold" and action.active then
      action.active = false
      pcall(action.callback, false)
    end
  end
  function window:UnbindAction(id)
    local action = actions[id]
    if not action then return false end
    actions[id] = nil
    release(action)
    return true
  end
  function window:BindAction(id, key, callback, mode)
    if type(id) ~= "string" or not Shortcuts.valid(key) or type(callback) ~= "function" then return false end
    self:UnbindAction(id)
    actions[id] = { key = key, callback = callback, mode = mode or "Press", active = false }
    return true
  end
  lifetime:connect(input.InputBegan, function(event, processed)
    if window._closing then return end
    local key = Shortcuts.key(event)
    if not key then return end
    if capturing then
      local capture = capturing
      capturing = nil
      if key == Enum.KeyCode.Escape or not capture.available() then
        capture.finish()
      else
        capture.finish(key)
      end
      return
    end
    if processed or State.isBlocked() then return end
    for handle, control in pairs(controls) do
      if key == handle.Value and control.available() then control.press(key) end
    end
    if busy() then return end
    for _, action in pairs(actions) do
      if action.key == key then
        if action.mode == "Toggle" then
          action.active = not action.active
        else
          action.active = true
        end
        pcall(action.callback, action.active)
      end
    end
  end)
  lifetime:connect(input.InputEnded, function(event)
    local key = Shortcuts.key(event)
    for _, control in pairs(controls) do
      control.release(key)
    end
    for _, action in pairs(actions) do
      if action.key == key then release(action) end
    end
  end)
  local function releaseAll()
    for _, control in pairs(controls) do
      control.release()
    end
    for _, action in pairs(actions) do
      release(action)
    end
  end
  lifetime:connect(input.WindowFocusReleased, releaseAll)
  lifetime:onDestroy(releaseAll)
end

return Shortcuts
