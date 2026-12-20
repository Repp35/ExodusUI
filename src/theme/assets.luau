--!optimize 2
local Icons = require(script.Parent.icons)
local Images = require(script.Parent.image_data)

local Assets = {}

local builtins = {}
for _, name in ipairs(Icons.names()) do
  builtins["exodus." .. name] = { Image = name, Builtin = true, Recolorable = true }
end
local aliases = { ["exodus.info"] = "exodus.information", ["exodus.assists"] = "exodus.home" }
builtins["exodus.logo"] = { Image = "ghost-logo", Pixels = "ghost-logo", Builtin = true }
builtins["exodus.activity"] = {
  Image = "activity", Pixels = "activity", Builtin = true,
  Animation = { Columns = 8, FrameCount = 64, FrameSize = Vector2.new(44, 44), FPS = 1 / .03 },
}

local function isImage(image)
  return type(image) == "string" and (image:match("^rbxassetid://%d+$") or image:match("^rbxasset://.+$"))
end

local function validateAnimation(descriptor)
  if type(descriptor) ~= "table" then return nil end
  local size, count, columns, fps = descriptor.FrameSize, descriptor.FrameCount, descriptor.Columns, descriptor.FPS
  if typeof(size) ~= "Vector2" or size.X < 1 or size.Y < 1 or size.X % 1 ~= 0 or size.Y % 1 ~= 0 then return nil end
  if type(count) ~= "number" or count < 1 or count > 512 or count % 1 ~= 0 then return nil end
  if type(columns) ~= "number" or columns < 1 or columns > count or columns % 1 ~= 0 then return nil end
  if type(fps) ~= "number" or not (fps >= 1 and fps <= 60) then return nil end
  return { FrameSize = size, FrameCount = count, Columns = columns, FPS = fps }
end

local function loadPixels(lifetime, definition)
  local size = Vector2.new(definition.Width, definition.Height)
  local asset = game:GetService("AssetService"):CreateEditableImage({ Size = size })
  if not asset then return nil end
  lifetime:add(function() asset:Destroy() end)
  local encoding = game:GetService("EncodingService")
  local compressed = encoding:Base64Decode(buffer.fromstring(definition.Data))
  local pixels = encoding:DecompressBuffer(compressed, Enum.CompressionAlgorithm.Zstd)
  asset:WritePixelsBuffer(Vector2.zero, size, pixels)
  return Content.fromObject(asset)
end

function Assets.new(lifetime, theme)
  local api = {}
  local registry = table.clone(builtins)
  local mounts = {}
  local cache = {}
  local playing = {}
  local tick
  local service = game:GetService("GuiService")

  local function step(dt)
    for image, state in pairs(playing) do
      local spec = state.Spec
      state.Elapsed += dt
      local frame = math.floor(state.Elapsed * spec.FPS) % spec.FrameCount
      if frame ~= state.Frame then
        state.Frame = frame
        image.ImageRectOffset = Vector2.new(frame % spec.Columns * spec.FrameSize.X,
          math.floor(frame / spec.Columns) * spec.FrameSize.Y)
      end
    end
  end

  local function playback(image, state)
    playing[image] = state
    if next(playing) and not tick then
      tick = lifetime:connect(game:GetService("RunService").Heartbeat, step)
    elseif not next(playing) and tick then
      tick:Disconnect()
      lifetime:remove(tick)
      tick = nil
    end
  end

  local function animate(image, spec, life)
    local state = { Spec = spec, Elapsed = 0, Frame = 0 }
    local ancestry
    local function visible()
      if service.ReducedMotionEnabled then
        playback(image, nil)
        return
      end
      local node, mounted = image, false
      while node do
        if (node:IsA("GuiObject") and not node.Visible) or (node:IsA("ScreenGui") and not node.Enabled) then
          playback(image, nil)
          return
        end
        if node:IsA("PlayerGui") then mounted = true end
        node = node.Parent
      end
      playback(image, mounted and state or nil)
    end
    local function observe()
      if ancestry then ancestry:destroy() end
      ancestry = life:child()
      local node = image
      while node do
        if node:IsA("GuiObject") then ancestry:connect(node:GetPropertyChangedSignal("Visible"), visible) end
        if node:IsA("ScreenGui") then ancestry:connect(node:GetPropertyChangedSignal("Enabled"), visible) end
        node = node.Parent
      end
      visible()
    end
    life:connect(image.AncestryChanged, observe)
    life:connect(service:GetPropertyChangedSignal("ReducedMotionEnabled"), visible)
    life:onDestroy(function() playback(image, nil) end)
    observe()
  end

  local function repaint(name)
    for _, mount in pairs(mounts) do
      if mount.Name == name then mount.Render() end
    end
  end

  local function register(name, image, options)
    if type(name) ~= "string" or name == "" or not isImage(image) or (options ~= nil and type(options) ~= "table") then
      warn("[ExodusUi] RegisterAsset requer nome e URI de imagem Roblox.")
      return nil
    end
    options = options or {}
    local animation = validateAnimation(options.Animation)
    if options.Animation ~= nil and not animation then
      warn("[ExodusUi] Descritor de atlas inválido: " .. name)
      return nil
    end
    local fallback = options.Fallback
    if fallback ~= nil and not isImage(fallback) then
      warn("[ExodusUi] URI de fallback inválido: " .. name)
      return nil
    end
    registry[name] = {
      Image = image, Recolorable = options.Recolorable == true, Animation = animation,
      Fallback = fallback,
    }
    repaint(name)
    return api.get(name)
  end

  function api.register(name, image, options)
    if type(name) == "string" and (name:sub(1, 7) == "exodus." or registry[name]) then
      warn("[ExodusUi] RegisterAsset requer um nome livre fora do catálogo nativo.")
      return nil
    end
    return register(name, image, options)
  end

  function api.set(name, image, options)
    name = aliases[name] or name
    local entry = registry[name]
    if not entry then return nil end
    if image == nil and options == nil then return api.get(name) end
    if options == nil then options = { Recolorable = entry.Recolorable } end
    if image == nil and entry.Builtin then
      local copy = table.clone(entry)
      if type(options) ~= "table" then return nil end
      if options.Recolorable ~= nil then copy.Recolorable = options.Recolorable == true end
      registry[name] = copy
      repaint(name)
      return api.get(name)
    end
    return register(name, image or entry.Image, options)
  end

  function api.get(name)
    local entry = registry[aliases[name] or name]
    if not entry then return nil end
    return {
      Image = entry.Image, Recolorable = entry.Recolorable == true,
      Animation = entry.Animation and table.clone(entry.Animation), Fallback = entry.Fallback,
    }
  end

  function api.names()
    local names = {}
    for name in pairs(registry) do names[#names + 1] = name end
    for name in pairs(aliases) do names[#names + 1] = name end
    table.sort(names)
    return names
  end

  local function preload(uri, callback)
    local request = cache[uri]
    if request then
      if request.Loaded ~= nil then callback(request.Loaded)
      else request.Callbacks[callback] = true end
      return
    end
    request = { Callbacks = { [callback] = true } }
    cache[uri] = request
    lifetime:defer(function()
      local service = game:GetService("ContentProvider")
      local loaded = false
      local ok = pcall(function()
        service:PreloadAsync({ uri }, function(_, status)
          loaded = status == Enum.AssetFetchStatus.Success
        end)
      end)
      request.Loaded = ok and loaded
      local callbacks = request.Callbacks
      request.Callbacks = nil
      for finish in pairs(callbacks) do finish(request.Loaded) end
    end)
  end

  function api.createIcon(parent, name, properties)
    if type(name) ~= "string" or name == "" then return nil end
    name = aliases[name] or name
    properties = properties or {}
    local holder = Instance.new("Frame")
    holder.Name = "Icon"
    holder.BackgroundTransparency = 1
    holder.AnchorPoint = Vector2.new(.5, .5)
    holder.Position = UDim2.fromScale(.5, .5)
    holder.Size = UDim2.fromScale(1, 1)
    holder.ZIndex = parent.ZIndex + 1
    for _, key in ipairs({ "Size", "Position", "AnchorPoint", "ZIndex", "Name" }) do
      if properties[key] ~= nil then holder[key] = properties[key] end
    end
    local visual, animationLife
    local tint = properties.ImageColor3
    local function ink() return tint or theme.Icon end
    local function render()
      if visual then
        if animationLife then
          animationLife:destroy()
          animationLife = nil
        end
        visual:Destroy()
        visual = nil
      end
      local entry = registry[name] or (isImage(name) and { Image = name }) or {}
      local bitmap
      if entry.Pixels then
        bitmap = cache[entry.Pixels]
        if bitmap == nil then
          local ok, result = pcall(function() return loadPixels(lifetime, Images[entry.Pixels]()) end)
          bitmap = ok and result or false
          cache[entry.Pixels] = bitmap
        end
      end
      if entry.Pixels and not bitmap then
        holder:SetAttribute("AssetAvailable", false)
        return
      end
      if not bitmap and (entry.Builtin or not entry.Image) then
        visual = Icons.create(holder, entry.Image or "image", ink())
        holder:SetAttribute("AssetAvailable", true)
        return
      end
      local image = Instance.new("ImageLabel")
      image.BackgroundTransparency = 1
      image.Size = UDim2.fromScale(1, 1)
      image.ScaleType = Enum.ScaleType.Fit
      image.ImageTransparency = properties.ImageTransparency or 0
      image.ImageColor3 = properties.ImageColor3 or (entry.Recolorable and (entry.Builtin and theme.Icon or theme.AccentLight))
        or Color3.new(1, 1, 1)
      if bitmap then image.ImageContent = bitmap else image.Image = entry.Image end
      image.Parent = holder
      local animation = entry.Animation
      if animation then
        image.ImageRectSize = animation.FrameSize
        if properties.Animate ~= false and lifetime._motionEnabled ~= false then
          animationLife = lifetime:child()
          animate(image, animation, animationLife)
        end
      end
      visual = image
      holder:SetAttribute("AssetAvailable", true)
      if not bitmap then
        preload(entry.Image, function(loaded)
          if loaded or visual ~= image or not image.Parent then return end
          if animationLife then
            animationLife:destroy()
            animationLife = nil
          end
          image.ImageRectSize = Vector2.zero
          image.ImageRectOffset = Vector2.zero
          if entry.Fallback and entry.Fallback ~= entry.Image then
            image.Image = entry.Fallback
            preload(entry.Fallback, function(fallbackLoaded)
              if not fallbackLoaded and visual == image and image.Parent then
                image:Destroy()
                visual = nil
                holder:SetAttribute("AssetAvailable", false)
              end
            end)
          else
            image:Destroy()
            visual = nil
            holder:SetAttribute("AssetAvailable", false)
          end
        end)
      end
    end
    mounts[holder] = {
      Name = name,
      Render = render,
      Ink = ink,
      SetTint = function(color) tint = color end,
    }
    holder.Destroying:Connect(function()
      mounts[holder] = nil
      if animationLife then
        animationLife:destroy()
        animationLife = nil
      end
      visual = nil
    end)
    holder.Parent = parent
    render()
    return holder
  end

  local function paint(holder, mount)
    local entry = registry[mount.Name]
    for _, object in ipairs(holder:GetDescendants()) do
      if object:IsA("Path2D") then
        object.Color3 = mount.Ink()
      elseif object:IsA("ImageLabel") and entry and entry.Recolorable then
        object.ImageColor3 = entry.Builtin and mount.Ink() or theme.AccentLight
      end
    end
  end

  function api.tint(holder, color)
    local mount = mounts[holder]
    if not mount then return end
    mount.SetTint(color)
    paint(holder, mount)
  end

  function api.repaint()
    for holder, mount in pairs(mounts) do paint(holder, mount) end
  end

  lifetime:onDestroy(function()
    table.clear(mounts)
    table.clear(cache)
    table.clear(playing)
  end)
  return api
end

return Assets
