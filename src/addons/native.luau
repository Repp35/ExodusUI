--!optimize 2
local Theme = require(script.Parent.Parent.theme.theme)
local Lifetime = require(script.Parent.Parent.core.lifetime)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Controls = require(script.Parent.Parent.ui.controls)

local Native = {}

function Native.createAbilityButton(parent, config)
  config = config or {}
  local theme = config.Theme or Theme.current
  local life = Lifetime.new()
  local motion = Motion.new(life, config.Animations)
  local button = Instance.new("TextButton")
  button.Name = "AbilityButton"
  button.BorderSizePixel = 0
  button.Text = ""
  button.Size = UDim2.new(1, 0, 0, Spec.HIT)
  Controls.corner(button, theme.RadiusTable.Control)
  local title = Instance.new("TextLabel")
  title.BackgroundTransparency = 1
  title.Position = UDim2.fromOffset(12, 0)
  title.Size = UDim2.new(1, -76, 1, 0)
  title.Font = Enum.Font.GothamMedium
  title.TextSize = Spec.TEXT.control
  title.Text = config.Title or "Ação"
  title.TextColor3 = theme.Text
  title.TextXAlignment = Enum.TextXAlignment.Left
  title.TextTruncate = Enum.TextTruncate.AtEnd
  title.Parent = button

  local state = Instance.new("TextLabel")
  state.Name = "State"
  state.BackgroundTransparency = 1
  state.Font = Enum.Font.GothamBold
  state.TextSize = Spec.TEXT.caption + 1
  state.AnchorPoint = Vector2.new(1, .5)
  state.Position = UDim2.new(1, -10, .5, 0)
  state.Size = UDim2.fromOffset(50, 24)
  state.TextXAlignment = Enum.TextXAlignment.Right
  state.Parent = button
  button.Parent = parent
  Motion.feedback(button, motion, theme)

  local ability = { Instance = button }
  local enabled = config.State == "on" or config.State == true
  local function refresh()
    Motion.text(motion, state, enabled and "ON" or "OFF")
    motion:to(state, { TextColor3 = enabled and theme.Success or theme.TextMuted })
    motion:to(button, { BackgroundColor3 = enabled and theme.HeaderButtonActive or theme.HeaderButton })
  end
  function ability:SetState(on)
    if life._destroyed then return end
    enabled = on == true
    refresh()
  end
  function ability:IsOn() return enabled end
  function ability:Destroy()
    life:destroy()
    button:Destroy()
  end
  life:connect(button.Destroying, function() life:destroy() end)
  life:connect(button.Activated, function()
    ability:SetState(not enabled)
    if type(config.Callback) == "function" then config.Callback(enabled) end
  end)
  ability.setState, ability.isOn, ability.destroy = ability.SetState, ability.IsOn, ability.Destroy
  refresh()
  return ability
end

function Native.createMouseLock(config)
  config = config or {}
  local uis = game:GetService("UserInputService")
  local life = Lifetime.new()
  local lock = {}
  local enabled, previous = false, nil
  local function release()
    if not enabled then return end
    enabled = false
    if uis.MouseBehavior == Enum.MouseBehavior.LockCenter then uis.MouseBehavior = previous end
    previous = nil
  end
  function lock:SetEnabled(on)
    if life._destroyed then return end
    if on and not enabled then
      previous = uis.MouseBehavior
      enabled = true
      uis.MouseBehavior = Enum.MouseBehavior.LockCenter
    elseif not on then release() end
  end
  function lock:IsEnabled() return enabled end
  function lock:Destroy() life:destroy() end
  lock.setEnabled, lock.isEnabled, lock.destroy = lock.SetEnabled, lock.IsEnabled, lock.Destroy
  life:onDestroy(release)
  life:connect(uis.WindowFocusReleased, release)
  if config.Key then
    life:connect(uis.InputBegan, function(input, processed)
      if not processed and not uis:GetFocusedTextBox() and input.KeyCode == config.Key then lock:SetEnabled(not enabled) end
    end)
  end
  lock:SetEnabled(config.Enabled == true)
  return lock
end

return Native
