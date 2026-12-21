--!optimize 2
local Layout = require(script.Parent.layout)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Assets = require(script.Parent.Parent.theme.assets)

local Expand = {}

-- A expansão só controla o recorte. O corpo recebe sua altura do layout.
function Expand.setExpanded(motion, clip, show, chevron, initial)
  local duration = initial and 0 or Motion.Duration.Expand
  local easing, direction = Enum.EasingStyle.Sine, Enum.EasingDirection.InOut
  if chevron then
    motion:to(chevron, {Rotation = show and Spec.CHEVRON_ROTATION_OPEN or 0}, duration, nil, easing, direction)
  end
  local wasAuto = clip.AutomaticSize == Enum.AutomaticSize.Y
  local visible = clip.Visible
  local current = 0
  if visible and not initial then
    current = wasAuto and Layout.height(clip) or clip.Size.Y.Offset
  end
  clip.AutomaticSize = Enum.AutomaticSize.None
  clip.Size = UDim2.new(1, 0, 0, current)
  clip.Interactable = show
  local body = clip:FindFirstChildOfClass("Frame")
  local goal = {}
  if clip:IsA("CanvasGroup") then
    if not visible then clip.GroupTransparency = 1 end
    goal.GroupTransparency = show and 0 or 1
  end
  if show then clip.Visible = true end
  goal.Size = UDim2.new(1, 0, 0, show and not initial and Layout.height(body) or 0)
  motion:to(clip, goal, duration, function()
    if show then
      clip.AutomaticSize = Enum.AutomaticSize.Y
      clip.Size = UDim2.new(1, 0, 0, 0)
    else
      clip.Visible = false
    end
  end, easing, direction)
end

-- Botão do chevron com a hitbox padrão (EXPAND_HITBOX x EXPAND_HITBOX):
-- o ícone (CHEVRON_SIZE) fica centrado no botão; o botão é invisível
-- (sem contorno — o contorno ficaria uma caixa em volta do chevron).
-- `name` é só o nome do botão ("Expand" no filho, "Collapse" no
-- Group); o tamanho, o ícone e o comportamento são os mesmos nos dois.
-- Devolve button, icon.
function Expand.createChevronButton(parent, anchor, position, name)
  local button = Instance.new("TextButton")
  button.Name = name or "Expand"
  button.Text = ""
  button.BackgroundTransparency = 1
  button.Size = UDim2.fromOffset(Spec.EXPAND_HITBOX, Spec.EXPAND_HITBOX)
  button.AnchorPoint = anchor or Vector2.new(0, 0)
  button.Position = position or UDim2.fromOffset(0, 0)
  button:SetAttribute("FeedbackSurface", "None")
  button.Parent = parent
  local icon = Instance.new("Frame")
  icon.Name = "Chevron"
  icon.BackgroundTransparency = 1
  icon.AnchorPoint = Vector2.new(0.5, 0.5)
  icon.Position = UDim2.fromScale(0.5, 0.5)
  icon.Size = UDim2.fromOffset(Spec.CHEVRON_SIZE, Spec.CHEVRON_SIZE)
  icon.Parent = button
  Assets.createIcon(icon, "exodus.chevron")
  return button, icon
end

-- Controlador de expansão compartilhado pelo filho e pelo Group: dono
-- do estado aberto/fechado, do botão do chevron e da animação
-- (Expand.setExpanded). O chamador só posiciona o botão e decide o
-- estado inicial; o comportamento é o MESMO nos dois, porque é o
-- MESMO código — não uma cópia.
-- opts: lifetime, motion, container, parent, anchor, position, name,
--   open (estado inicial; padrão fechado).
-- Devolve { button, icon, SetExpanded(show, force), IsExpanded() }.
-- `force` ignora o guarda de mesmo-estado: o Group colapsado precisa
-- aplicar o estado inicial na criação (o container dele nasce visível).
function Expand.createController(opts)
  local button, icon = Expand.createChevronButton(opts.parent, opts.anchor, opts.position, opts.name)
  local expanded = opts.open == true
  local controller = { button = button, icon = icon }
  function controller:SetExpanded(show, force)
    show = show == true
    if not force and expanded == show then return end
    expanded = show
    Expand.setExpanded(opts.motion, opts.container, show, icon, force)
  end
  function controller:IsExpanded() return expanded end
  opts.lifetime:connect(button.Activated, function() controller:SetExpanded(not expanded) end)
  -- Estado inicial, sem o guarda: o chevron já nasce girado e, se
  -- fechado, o container é escondido na criação. O filho já nasce
  -- escondido, então aplicar de novo não muda nada para ele.
  controller:SetExpanded(expanded, true)
  return controller
end

return Expand
