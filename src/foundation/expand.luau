--!optimize 2
-- Expansão compartilhada (filho, grupo colapsável e seção): altura + fade
-- com a mesma duração e o mesmo movimento. Antes, só o filho animava a
-- altura (UISizeConstraint); grupo e seção só faziam fade e a altura
-- pulava (6.4 do rework). Agora os três usam a mesma primitiva.

local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Assets = require(script.Parent.Parent.theme.assets)

local Expand = {}

-- Mede a altura do conteúdo de um container. Usa o MAIOR entre o
-- AbsoluteContentSize do layout e a soma dos filhos visiveis (6.6): o
-- layout pode estar desatualizado quando o container esta escondido
-- (o valor fica menor que o conteudo real), e confiar so nele corta o
-- ultimo filho (print 03). O maior dos dois nunca corta; a soma usa o
-- tamanho base dos filhos, que e um piso da altura real.
local function measureHeight(container)
  local layout = container:FindFirstChildOfClass("UIListLayout")
  local layoutHeight = 0
  if layout then
    local ok, size = pcall(function() return layout.AbsoluteContentSize end)
    if ok and size then layoutHeight = size.Y or 0 end
  end
  local fallback = 0
  if layout then
    local padding = layout.Padding and layout.Padding.Offset or 0
    local total, count = 0, 0
    for _, child in ipairs(container:GetChildren()) do
      if child:IsA("GuiObject") and child.Visible ~= false and child.Size and child.Size.Y then
        total += child.Size.Y.Offset or 0
        count += 1
      end
    end
    if count > 0 then fallback = total + padding * (count - 1) end
  end
  local contentHeight = math.max(layoutHeight, fallback)
  if contentHeight <= 0 then
    -- Sem conteudo medido: o tamanho real (ja inclui o padding).
    contentHeight = container.AbsoluteSize and container.AbsoluteSize.Y or 0
    return contentHeight
  end
  -- O UIPadding do container (ex.: a margem final do corpo de filhos,
  -- 6.9) nao entra no AbsoluteContentSize nem na soma dos filhos: sem
  -- somar aqui, o MaxSize cortava o padding e o ultimo filho voltava
  -- a ficar colado na borda (print 03). Grupo e secao nao tem
  -- UIPadding, entao nao muda nada para eles.
  local pad = container:FindFirstChildOfClass("UIPadding")
  if pad then
    contentHeight += (pad.PaddingTop.Offset or 0) + (pad.PaddingBottom.Offset or 0)
  end
  return contentHeight
end

-- Abre/fecha um container expansível: a altura anima junto com o fade
-- (antes a altura pulava aberta na hora e só o fade demorava para
-- fechar). `chevron` (opcional) gira 180 quando aberto, 0 quando fechado.
function Expand.setExpanded(motion, container, show, chevron)
  show = show == true
  container.ClipsDescendants = true
  local sizeConstraint = container:FindFirstChildOfClass("UISizeConstraint")
  if not sizeConstraint then
    sizeConstraint = Instance.new("UISizeConstraint")
    sizeConstraint.Name = "ExpandSize"
    sizeConstraint.MinSize = Vector2.new(0, 0)
    sizeConstraint.MaxSize = Vector2.new(math.huge, 0)
    sizeConstraint.Parent = container
  end
  if chevron then
    motion:to(chevron, { Rotation = show and Spec.CHEVRON_ROTATION_OPEN or 0 })
  end
  local contentHeight = measureHeight(container)
  -- Crescer (entrada) usa Sine, encolher (saida) usa Quart, como o
  -- resto da UI: o Quart na abertura fazia a altura pular quase toda
  -- no primeiro frame.
  local easing = show and Enum.EasingStyle.Sine or Enum.EasingStyle.Quart
  if show then
    sizeConstraint.MaxSize = Vector2.new(math.huge, 0)
    container.Visible = true
    -- Depois da expansao, o MaxSize NAO pode ficar travado na medida
    -- antiga: conteudo adicionado depois (filho/grupo nascido
    -- expandido com o container vazio, ou filho novo num container
    -- ja expandido) seria cortado e o componente ficaria fechado E
    -- aberto ao mesmo tempo (chevron aberto, conteudo invisivel).
    -- Solta o MaxSize quando a animacao termina; o recolher trava
    -- na altura atual antes de encolher (abaixo).
    motion:to(sizeConstraint, { MaxSize = Vector2.new(math.huge, contentHeight) }, Motion.Duration.Surface, function()
      pcall(function() sizeConstraint.MaxSize = Vector2.new(math.huge, math.huge) end)
    end, easing)
  else
    -- O MaxSize pode estar solto (inf) depois da expansao: trava na
    -- altura atual antes de encolher, senao o tween parte do infinito.
    sizeConstraint.MaxSize = Vector2.new(math.huge, contentHeight)
    motion:to(sizeConstraint, { MaxSize = Vector2.new(math.huge, 0) }, Motion.Duration.Surface, nil, easing)
  end
  Motion.reveal(motion, container, show)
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
    Expand.setExpanded(opts.motion, opts.container, show, icon)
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
