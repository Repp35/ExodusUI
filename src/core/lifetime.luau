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
  self._destroyed = false
  return self
end

-- Registra uma conexao (RBXScriptConnection), uma funcao de limpeza ou
-- qualquer valor com metodo Disconnect/Destroy. Devolve o proprio item.
function Lifetime:add(item)
  if item == nil then
    return nil
  end
  if self._destroyed then
    pcall(function()
      if type(item) == "function" then
        item()
      elseif type(item.Disconnect) == "function" then
        item:Disconnect()
      elseif type(item.Destroy) == "function" then
        item:Destroy()
      end
    end)
    return item
  end
  self._items[#self._items + 1] = item
  return item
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
    self._items[#self._items + 1] = fn
  end
end

function Lifetime:child()
  local child = Lifetime.new()
  self:add(function()
    child:destroy()
  end)
  return child
end

function Lifetime:destroy()
  if self._destroyed then
    return
  end
  self._destroyed = true
  local items = self._items
  self._items = {}
  for index = #items, 1, -1 do
    local item = items[index]
    pcall(function()
      if type(item) == "function" then
        item()
      elseif type(item.Disconnect) == "function" then
        item:Disconnect()
      elseif type(item.Destroy) == "function" then
        item:Destroy()
      elseif type(item.cancel) == "function" then
        item:cancel()
      end
    end)
  end
end

Lifetime.Destroy = Lifetime.destroy

return Lifetime
