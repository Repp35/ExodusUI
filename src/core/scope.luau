--!optimize 2
-- Ownership follows the instance tree. Destroying a container releases its
-- input listeners, paint callbacks and Options without waiting for the window.
local Scope = {}

function Scope.attach(ctx, root)
  local scoped = table.clone(ctx)
  scoped.lifetime = ctx.lifetime:child()
  local paints = ctx.paintRegistry or ctx.paints
  scoped.paintRegistry = paints
  scoped.paints = setmetatable({}, {
    __newindex = function(_, _, paint)
      -- Use callback keys, so removing one does not leave an array hole.
      paints[paint] = paint
      scoped.lifetime:onDestroy(function() paints[paint] = nil end)
    end,
  })
  scoped.lifetime:connect(root.Destroying, function()
    scoped.lifetime:destroy()
  end)
  return scoped
end

return Scope
