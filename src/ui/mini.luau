--!optimize 2
-- Mini UIs flutuantes da ExodusUi (fora da janela principal).
-- Toda mini comeca OCULTA e so aparece por acao do jogador.
local Motion = require(script.Parent.Parent.core.motion)

local Theme = require(script.Parent.Parent.theme.theme)
local Assets = require(script.Parent.Parent.theme.assets)

local Scope = require(script.Parent.Parent.core.scope)
local Spec = require(script.Parent.Parent.foundation.spec)

local Mini = {}

-- ctx: { lib, window, lifetime, gui } — gui e o ScreenGui da janela.
function Mini.create(ctx, id, config)
  config = config or {}
  local theme = Theme.current
  local lifetime = ctx.lifetime
  local gui = ctx.gui
  if not gui then
    warn("[ExodusUi] AddMini precisa de uma janela criada.")
    return nil
  end
  local size = config.Size or 48
  local panel = config.Shape == "panel"
  local stateful = panel or config.Shape == "pill" or config.Bind ~= nil
  local bound = ctx.lib.Options[config.Bind]
  if bound and type(bound.Value) ~= "boolean" then bound = nil end
  local function dimensions(n)
    if panel then return UDim2.fromOffset(n*3.5,n*2) end
    return UDim2.fromOffset(stateful and n*3 or n,n)
  end
  local button = Instance.new("ImageButton")
  button.Name = "Mini_" .. tostring(id)
  button.BackgroundColor3 = theme.MiniPanel
  button.BackgroundTransparency = config.Transparency or 0
  button.BorderSizePixel = 0
  button.Size = dimensions(size)
  button.Position = UDim2.fromOffset(16, 16)
  button.Visible = false
  button.Image = ""
  button.AutoButtonColor = true
  button.Parent = gui
  ctx = Scope.attach(ctx, button)
  lifetime = ctx.lifetime
  local corner = Instance.new("UICorner")
  corner.CornerRadius = panel and UDim.new(0,14) or UDim.new(0.5,0)
  corner.Parent = button
  local stroke = Instance.new("UIStroke")
  stroke.Color = Theme.borderColor(theme.MiniPanel)
  stroke.Thickness = 1
  stroke.Parent = button
  local accent = Instance.new("Frame")
  accent.Name = "AccentLine"
  accent.BackgroundColor3 = theme.MiniAccentLine
  accent.BorderSizePixel = 0
  accent.AnchorPoint = Vector2.new(0.5, 1)
  accent.Position = UDim2.new(0.5, 0, 1, -4)
  accent.Size = UDim2.new(0.5, 0, 0, 2)
  accent.Parent = button
  local accentCorner = Instance.new("UICorner")
  accentCorner.CornerRadius = UDim.new(0, 1)
  accentCorner.Parent = accent
  if config.Icon and not stateful then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.Position = UDim2.fromScale(0.5, 0.5)
    holder.Size = UDim2.fromOffset(20, 20)
    holder.Parent = button
    Assets.createIcon(holder, config.Icon)
  elseif config.Title or stateful then
    local label = Instance.new("TextLabel")
    label.Name = "Title"
    label.BackgroundTransparency = 1
    label.Text = config.Title or tostring(id)
    label.TextColor3 = theme.MiniText
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Size = UDim2.fromScale(1, 1)
    if stateful then
      label.Size = panel and UDim2.new(1,0,.36,0) or UDim2.new(.64,0,1,0)
      label.TextTruncate = Enum.TextTruncate.AtEnd
    end
    label.Parent = button
  end

  ctx.paints[1] = function()
    button.BackgroundColor3 = Theme.current.MiniPanel
    stroke.Color = Theme.borderColor(Theme.current.MiniPanel)
    accent.BackgroundColor3 = Theme.current.MiniAccentLine
  end
  local moved = false
  local mini = {}
  mini.Id = id
  mini.Instance = button
  local locked = config.Locked == true
  local movable = config.Movable ~= false
  local destroyed = false

  local motion = Motion.new(lifetime,ctx.animations)
  local state = config.Default == true
  local status
  if stateful then
    Theme.blur(button,lifetime)
    status = Instance.new("TextLabel")
    status.Name = "State"
    status.Font = Enum.Font.GothamBold
    status.TextSize = panel and 19 or 13
    status.BorderSizePixel = 0
    status.BackgroundTransparency = panel and .78 or 1
    status.Size = panel and UDim2.new(1,-16,.52,0) or UDim2.new(.36,-6,1,0)
    status.Position = panel and UDim2.new(0,8,.36,0) or UDim2.fromScale(.64,0)
    status.Parent = button
    local radius = Instance.new("UICorner")
    radius.Parent = status
  end
  function mini:GetState() return state end
  local function paint(value)
    state = value == true
    if status then
      status.Text = state and "ON" or "OFF"
      local color = state and theme.MiniButtonOn or theme.MiniButtonOff
      motion:to(status,{TextColor3=color,BackgroundColor3=color})
    end
  end
  function mini:SetState(value)
    if bound then bound:SetValue(value == true) else paint(value) end
  end
  if bound then
    paint(bound.Value)
    lifetime:add(bound:Subscribe(paint))
  else paint(state) end
  ctx.paints[2] = function() paint(state) end
  local visibility = ctx.lib.Options[config.VisibleWhen]
  if visibility then
    lifetime:add(visibility:Subscribe(function(show)
      if show then mini:Show() else mini:Hide() end
    end))
  end
  function mini:Show()
    Motion.reveal(motion,button,true)
  end
  function mini:Hide()
    Motion.reveal(motion,button,false)
  end
  function mini:Toggle()
    if button.Visible then mini:Hide() else mini:Show() end
  end
  function mini:SetPosition(udim2)
    local isUdim2 = typeof(udim2) == "UDim2"
      or (type(udim2) == "table" and type(udim2.X) == "table" and type(udim2.Y) == "table")
    if isUdim2 then
      button.Position = udim2
    end
  end
  function mini:SetSize(n)
    local sizeNumber = tonumber(n)
    if sizeNumber and sizeNumber > 0 then
      button.Size = dimensions(sizeNumber)
    end
  end
  function mini:SetTransparency(n)
    local number = tonumber(n)
    if number then
      button.BackgroundTransparency = math.clamp(number, 0, 1)
    end
  end
  function mini:SetLocked(value)
    locked = value == true
  end
  function mini:IsLocked()
    return locked
  end
  function mini:Destroy()
    if destroyed then
      return
    end
    destroyed = true
    pcall(function()
      lifetime:destroy()
      button:Destroy()
    end)
  end

  -- Clique: callback do usuario.
  if lifetime then
    lifetime:connect(button.Activated, function()
      if moved then moved = false return end
      if stateful then mini:SetState(not state) end
      if type(config.Callback) == "function" then
        pcall(config.Callback,state)
      end
    end)
    -- Arrastar: segurar e mover (quando Movable e nao Locked).
    local dragging = false
    local dragStart, startPosition
    local okUis, uis = pcall(function()
      return game:GetService("UserInputService")
    end)
    if okUis and uis then
      lifetime:connect(button.InputBegan, function(input)
        moved = false
        if locked or not movable then
          return
        end
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
          moved = false
          dragging = true
          dragStart = input.Position
          startPosition = button.Position
        end
      end)
      lifetime:connect(uis.InputChanged, function(input)
        if not dragging then
          return
        end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
          local delta = input.Position - dragStart
          if delta.Magnitude > 6 then moved = true end
          button.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
          )
        end
      end)
      lifetime:connect(uis.InputEnded, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
          dragging = false
        end
      end)
    end
    lifetime:onDestroy(function()
      mini:Destroy()
    end)
  end

  return mini
end

return Mini
