--!strict
--!optimize 2
-- [[ scope ]]

local Scope = {}

-- scope / attach
function Scope.attach(ctx, root)
  local scoped = table.clone(ctx)
  scoped.lifetime = ctx.lifetime:child()
  local paints = ctx.paintRegistry or ctx.paints
  scoped.paintRegistry = paints
  scoped.paints = setmetatable({}, {
    __newindex = function(_, _, paint)
      paints[paint] = paint
      scoped.lifetime:onDestroy(function() paints[paint] = nil end)
    end,
  })
  scoped.lifetime:connect(root.Destroying, function() scoped.lifetime:destroy() end)
  return scoped
end

return Scope
