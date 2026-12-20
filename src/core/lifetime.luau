--!optimize 2
-- Lifetime interno da ExodusUi (B1).
-- Substitui o lifetime do hub: registra conexoes, tasks e
-- threads criadas pela UI e desconecta/destroi tudo em Destroy().
-- Nenhum modulo da UI importa nada do hub.

local Lifetime = {}
Lifetime.__index = Lifetime

function Lifetime.new()
  local self = setmetatable({}, Lifetime)
  self._items = {}
  self._after = {}
  self._sequence = 0
  self._destroyed = false
  return self
end

-- Registra uma conexao (RBXScriptConnection), uma funcao de limpeza ou
-- qualquer valor com metodo Disconnect/Destroy. Devolve o proprio item.
local function cleanup(item: any)
  if type(item) == "function" then
    item()
  elseif typeof(item) == "RBXScriptConnection" then
    item:Disconnect()
  elseif typeof(item) == "Instance" then
    item:Destroy()
  elseif type(item) == "thread" then
    pcall(task.cancel, item)
  elseif type(item) == "table" then
    local method = item.Disconnect or item.Destroy or item.cancel
    if method then method(item) end
  end
end

function Lifetime:add(item)
  if item == nil then return nil end
  if self._destroyed then
    pcall(cleanup, item)
  else
    self._sequence += 1
    self._items[item] = self._sequence
  end
  return item
end

function Lifetime:remove(item)
  self._items[item] = nil
end

function Lifetime:delay(seconds, fn)
  if self._destroyed then return nil end
  local thread
  thread = task.delay(seconds, function()
    self:remove(thread)
    if not self._destroyed then fn() end
  end)
  return self:add(thread)
end

-- Atalho: conecta um sinal e registra a conexao no lifetime.
function Lifetime:connect(signal, fn)
  if not signal or type(signal.Connect) ~= "function" then
    return nil
  end
  local ok, connection = pcall(function()
    return signal:Connect(fn)
  end)
  if not ok then
    return nil
  end
  return self:add(connection)
end

-- Registra uma funcao de limpeza a rodar no Destroy().
function Lifetime:onDestroy(fn)
  if type(fn) == "function" then
    self:add(fn)
  end
end

function Lifetime:afterDestroy(fn)
  if self._destroyed and not self._disposing then fn()
  else self._after[#self._after + 1] = fn end
end

function Lifetime:defer(fn)
  if self._destroyed then return nil end
  local thread
  thread = task.defer(function()
    self:remove(thread)
    if not self._destroyed then fn() end
  end)
  return self:add(thread)
end

function Lifetime:child()
  local child = Lifetime.new()
  self:add(child)
  child:onDestroy(function()
    self._items[child] = nil
  end)
  return child
end

function Lifetime:destroy()
  if self._destroyed then
    return
  end
  self._destroyed = true
  self._disposing = true
  local items = self._items
  self._items = {}
  local order = {}
  for item in pairs(items) do order[#order + 1] = item end
  table.sort(order, function(first, second) return items[first] > items[second] end)
  for _, item in ipairs(order) do pcall(cleanup, item) end
  self._disposing = false
  for _, callback in ipairs(self._after) do pcall(callback) end
  table.clear(self._after)
end

Lifetime.Destroy = Lifetime.destroy

return Lifetime
