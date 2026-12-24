--!strict
--!optimize 2
-- [[ expand ]]

local Layout = require(script.Parent.layout)
local Pointer = require(script.Parent.Parent.core.pointer)
local Motion = require(script.Parent.Parent.core.motion)
local Spec = require(script.Parent.Parent.foundation.spec)
local Assets = require(script.Parent.Parent.theme.assets)
local Expand = {}

-- expand / set expanded
function Expand.setExpanded(motion, clip, show, chevron, initial)
  local body = clip:FindFirstChildOfClass("Frame")
  local height = initial and 0 or Layout.height(body)
  local current = clip.Visible and (clip.AutomaticSize == Enum.AutomaticSize.Y and height or clip.Size.Y.Offset) or 0
  local distance = math.abs((show and height or 0) - current)
  -- Keep short lists quick and cap the extra time for very tall branches.
  local extra = math.clamp((distance - 100) * 0.00045, 0, 0.29)
  local duration = initial and 0 or (show and Motion.Duration.Expand or Motion.Duration.Collapse) + extra
  local easing = Motion.Curve.Responsive
  if chevron then motion:to(chevron, { Rotation = show and Spec.CHEVRON_ROTATION_OPEN or 0 }, duration, nil, Motion.Curve.Spring) end
  if clip.AutomaticSize == Enum.AutomaticSize.Y then clip.Size = UDim2.new(1, 0, 0, clip.Visible and Layout.height(body) or 0) end
  clip.AutomaticSize = Enum.AutomaticSize.None
  clip.Interactable = show
  motion:fade(clip, show, duration, {
    easing = easing,
    step = function(alpha)
      local height = Layout.height(body)
      local lift = math.min(10, height * 0.12) * math.sin(math.pi * alpha) * alpha
      clip.Size = UDim2.new(1, 0, 0, math.round(height * alpha + lift + math.min(7, height * 0.09) * math.sin(math.pi * alpha ^ 6)))
    end,
    done = function()
      if show then
        clip.AutomaticSize = Enum.AutomaticSize.Y
        clip.Size = UDim2.new(1, 0, 0, 0)
      end
    end,
  })
  return duration
end

-- expand / create chevron button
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

-- expand / create controller
function Expand.createController(opts)
  local button, icon = Expand.createChevronButton(opts.parent, opts.anchor, opts.position, opts.name)
  local expanded = opts.open == true
  local controller = { button = button, icon = icon }
  function controller:SetExpanded(show, force)
    show = show == true
    if not force and expanded == show then return end
    expanded = show
    return Expand.setExpanded(opts.motion, opts.container, show, icon, force)
  end
  function controller:IsExpanded() return expanded end
  Pointer.activate(opts.lifetime, button, function() controller:SetExpanded(not expanded) end)
  controller:SetExpanded(expanded, true)
  return controller
end

return Expand
