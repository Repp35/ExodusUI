--!strict
--!optimize 2
-- [[ state ]]

local Env = require(script.Parent.Parent.core.env)
local Config = require(script.Parent.Parent.core.config)
local State = {}

-- config
local options = {}

local watchers = {}
local function bind(id, option)
  for _, watch in pairs(watchers[id] or {}) do
    watch(option)
  end
end

-- state / watch
function State.watch(id, root, callback)
  local listeners = watchers[id] or {}
  watchers[id] = listeners
  local disconnect
  local function connect(option)
    if disconnect then
      disconnect()
      disconnect = nil
    end
    if option and option.Subscribe then disconnect = option:Subscribe(callback) end
    if option then
      callback(option.Value)
    else
      callback(nil)
    end
  end
  listeners[connect] = connect
  connect(options[id])
  root.Destroying:Connect(function()
    if disconnect then disconnect() end
    listeners[connect] = nil
    if not next(listeners) then watchers[id] = nil end
  end)
end
local pendingRestore

-- restore value
local function restoreValue(id, handle)
  if pendingRestore == nil then
    pendingRestore = false
    local ok, env = pcall(Env.globalEnv)
    if ok and type(env) == "table" then
      local saved = env.ExodusUiSavedOptions
      if type(saved) == "table" then pendingRestore = saved end
    end
  end
  if type(pendingRestore) ~= "table" then return end
  local saved = pendingRestore[id]
  if saved == nil then return end
  pendingRestore[id] = nil
  pcall(Config.apply, { [id] = handle }, { [id] = saved })
end

-- state / register
function State.register(id, handle)
  if type(id) ~= "string" or id == "" then
    warn("[ExodusUi] Elemento com estado precisa de um Id (string).")
    return false
  end
  if options[id] ~= nil then
    warn("[ExodusUi] Id duplicado: '" .. id .. "' ja existe em Options. Ignorado.")
    return false
  end
  options[id] = handle
  restoreValue(id, handle)
  bind(id, handle)
  return true
end

-- state / unregister
function State.unregister(id, handle)
  if handle and options[id] ~= handle then return end
  options[id] = nil
  bind(id, nil)
end

-- option access
function State.getOptions() return options end
function State.get(id) return options[id] end
function State.clear() table.clear(options) end

-- state / clamp number
function State.clampNumber(value, min, max, default)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then return default end
  if min ~= nil then number = math.max(min, number) end
  if max ~= nil then number = math.min(max, number) end
  return number
end

-- state / snap step
function State.snapStep(value, step, min)
  if not step or step <= 0 then return value end
  local base = min or 0
  return base + math.floor((value - base) / step + 0.5) * step
end

-- state / is blocked
function State.isBlocked()
  local ok, uis = pcall(function() return game:GetService("UserInputService") end)
  local okGui, guiService = pcall(function() return game:GetService("GuiService") end)
  if ok and uis and uis:GetFocusedTextBox() ~= nil then return true end
  if okGui and guiService then
    if guiService.MenuIsOpen == true or guiService.SelectedObject ~= nil then return true end
  end
  return false
end

return State
