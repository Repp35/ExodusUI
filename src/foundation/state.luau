--!optimize 2
-- State da ExodusUi: registry de Options + helpers de estado.
-- Elemento com estado tem Id unico e entra em ExodusUi.Options[Id].
-- Id duplicado da warn e ignora a criacao (nunca quebra a janela).

local State = {}

function State.createRegistry()
  local options = {}
  local registry = { Options = options }

  function registry:register(id, handle)
    if type(id) ~= "string" or id == "" then
      warn("[ExodusUi] Elemento com estado precisa de um Id (string).")
      return false
    end
    if options[id] ~= nil then
      warn("[ExodusUi] Id duplicado: " .. id)
      return false
    end
    options[id] = handle
    return true
  end

  function registry:unregister(id, handle)
    if id and options[id] == handle then options[id] = nil end
  end

  return registry
end

function State.clampNumber(value, min, max, default)
  local number = tonumber(value)
  if number == nil or number ~= number or math.abs(number) == math.huge then
    return default
  end
  if min ~= nil then
    number = math.max(min, number)
  end
  if max ~= nil then
    number = math.min(max, number)
  end
  return number
end

function State.snapStep(value, step, min)
  if not step or step <= 0 then
    return value
  end
  local base = min or 0
  return base + math.floor((value - base) / step + 0.5) * step
end

function State.choices(values)
  if type(values) ~= "table" then return nil end
  local available, seen = {}, {}
  for _, value in ipairs(values) do
    local kind = type(value)
    if kind ~= "string" and kind ~= "number" and kind ~= "boolean" then return nil end
    if kind == "number" and not (math.abs(value) < math.huge) then return nil end
    if not seen[value] then
      seen[value] = true
      available[#available + 1] = value
    end
  end
  return available
end

-- Modo de input atual ("pointer" | "touch" | "gamepad"), da base.
function State.inputMode()
  local ok, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  if not ok or not uis then
    return "pointer"
  end
  local okPreferred, preferred = pcall(function()
    return uis.PreferredInput
  end)
  local name = okPreferred and preferred and preferred.Name
  if name == "Touch" then
    return "touch"
  end
  if name == "Gamepad" or name == "MicroGamepad" then
    return "gamepad"
  end
  if name == "KeyboardAndMouse" then
    return "pointer"
  end
  if uis.KeyboardEnabled or uis.MouseEnabled then
    return "pointer"
  end
  if uis.GamepadEnabled then
    return "gamepad"
  end
  return uis.TouchEnabled and "touch" or "pointer"
end

function State.isBlocked()
  local ok, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  local okGui, guiService = pcall(function()
    return game:GetService("GuiService")
  end)
  if ok and uis and uis:GetFocusedTextBox() ~= nil then
    return true
  end
  if okGui and guiService then
    if guiService.MenuIsOpen == true or guiService.SelectedObject ~= nil then
      return true
    end
  end
  return false
end

return State
