--!optimize 2
-- Addon opcional da ExodusUi: ability button + mouse lock.
-- Fora do nucleo: so carrega se o usuario pedir
-- (require do addon). Nada aqui e carregado pelo init.luau.

local Theme = require(script.Parent.Parent.theme.theme)
local Spec = require(script.Parent.Parent.foundation.spec)

local Native = {}

-- Botao de ability com indicador de estado (da base native/ability.luau).
-- config: { Title, State ("on"/"off"), Callback }
function Native.createAbilityButton(parent, config)
  config = config or {}
  local theme = Theme.current
  local button = Instance.new("TextButton")
  button.Name = "AbilityButton"
  button.BackgroundColor3 = theme.HeaderButton
  button.BorderSizePixel = 0
  button.Text = config.Title or "Ability"
  button.TextColor3 = theme.Text
  button.Font = Enum.Font.GothamMedium
  button.TextSize = Spec.TEXT.body
  button.Size = UDim2.new(1, 0, 0, Spec.NATIVE_BUTTON_H)
  button.Parent = parent
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0, theme.RadiusTable.Control or Spec.RADIUS.control)
  corner.Parent = button
  local stateLabel = Instance.new("TextLabel")
  stateLabel.Name = "State"
  stateLabel.BackgroundTransparency = 1
  stateLabel.Text = ""
  stateLabel.TextColor3 = theme.Text
  stateLabel.Font = Enum.Font.GothamBold
  stateLabel.TextSize = Spec.TEXT.body
  stateLabel.AnchorPoint = Vector2.new(1, 0.5)
  stateLabel.Position = UDim2.new(1, -Spec.NATIVE_STATE_X, 0.5, 0)
  stateLabel.Size = UDim2.fromOffset(Spec.NATIVE_STATE_W, Spec.NATIVE_STATE_H)
  stateLabel.TextXAlignment = Enum.TextXAlignment.Right
  stateLabel.Parent = button
  local ability = {}
  ability.Instance = button
  ability._state = config.State == "on"
  local function refresh()
    if ability._state then
      stateLabel.Text = "ON"
      stateLabel.TextColor3 = theme.Success
      button.BackgroundColor3 = theme.HeaderButtonActive
    else
      stateLabel.Text = "OFF"
      stateLabel.TextColor3 = theme.Error
      button.BackgroundColor3 = theme.HeaderButton
    end
  end
  function ability:setState(on)
    ability._state = on == true
    refresh()
  end
  function ability:isOn()
    return ability._state
  end
  function ability:destroy()
    pcall(function()
      button:Destroy()
    end)
  end
  refresh()
  button.MouseButton1Click:Connect(function()
    ability:setState(not ability._state)
    if type(config.Callback) == "function" then
      pcall(config.Callback, ability._state)
    end
  end)
  return ability
end

-- Mouse lock: trava o mouse no centro enquanto ativo (base native/mouse_lock.luau).
-- config: { Enabled = false, Key = Enum.KeyCode.F } — a tecla alterna o lock.
function Native.createMouseLock(config)
  config = config or {}
  local okUis, uis = pcall(function()
    return game:GetService("UserInputService")
  end)
  local lock = {}
  lock._enabled = config.Enabled == true
  lock._connection = nil
  local function apply()
    if okUis and uis then
      pcall(function()
        uis.MouseBehavior = lock._enabled and Enum.MouseBehavior.LockCenter or Enum.MouseBehavior.Default
      end)
    end
  end
  function lock:setEnabled(enabled)
    lock._enabled = enabled == true
    apply()
  end
  function lock:isEnabled()
    return lock._enabled
  end
  function lock:destroy()
    lock:setEnabled(false)
    if lock._connection then
      pcall(function()
        lock._connection:Disconnect()
      end)
      lock._connection = nil
    end
  end
  if okUis and uis and config.Key then
    lock._connection = uis.InputBegan:Connect(function(input, gameProcessed)
      if gameProcessed or uis:GetFocusedTextBox() then
        return
      end
      if input.KeyCode == config.Key then
        lock:setEnabled(not lock._enabled)
      end
    end)
  end
  apply()
  return lock
end

return Native
