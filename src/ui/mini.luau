--!optimize 2
-- Mini UIs flutuantes da ExodusUi (fora da janela principal).
-- Toda mini comeca OCULTA e so aparece por acao do jogador.
-- Shape "circle" na v1. Tamanho independente por mini.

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
  local button = Instance.new("ImageButton")
  button.Name = "Mini_" .. tostring(id)
  button.BackgroundColor3 = theme.MiniPanel
  button.BackgroundTransparency = config.Transparency or 0
  button.BorderSizePixel = 0
  button.Size = UDim2.fromOffset(size, size)
  button.Position = UDim2.fromOffset(16, 16)
  button.Visible = false
  button.Image = ""
  button.AutoButtonColor = true
  button.Parent = gui
  ctx = Scope.attach(ctx, button)
  lifetime = ctx.lifetime
  local corner = Instance.new("UICorner")
  corner.CornerRadius = UDim.new(0.5, 0)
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
  if config.Icon then
    local holder = Instance.new("Frame")
    holder.Name = "IconHolder"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(0.5, 0.5)
    holder.Position = UDim2.fromScale(0.5, 0.5)
    holder.Size = UDim2.fromOffset(20, 20)
    holder.Parent = button
    Assets.createIcon(holder, config.Icon)
  elseif config.Title then
    local label = Instance.new("TextLabel")
    label.Name = "Title"
    label.BackgroundTransparency = 1
    label.Text = config.Title
    label.TextColor3 = theme.MiniText
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Size = UDim2.fromScale(1, 1)
    Spec.applyFont(label, ctx.font, "strong")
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

  function mini:Show()
    button.Visible = true
  end
  function mini:Hide()
    button.Visible = false
  end
  function mini:Toggle()
    button.Visible = not button.Visible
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
      button.Size = UDim2.fromOffset(sizeNumber, sizeNumber)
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
      if not moved and type(config.Callback) == "function" then
        pcall(config.Callback)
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
