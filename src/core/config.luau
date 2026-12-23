--!strict
--!optimize 2
-- [[ config ]]

local Env = require(script.Parent.env)

-- config
local Config = {
  DefaultFolder = "ExodusUi",
}

-- json encode
local function jsonEncode(value)
  local http = game:GetService("HttpService")
  local ok, encoded = pcall(function() return http:JSONEncode(value) end)
  if ok then return encoded end
  return nil
end

-- json decode
local function jsonDecode(text)
  local http = game:GetService("HttpService")
  local ok, decoded = pcall(function() return http:JSONDecode(text) end)
  if ok and type(decoded) == "table" then return decoded end
  return nil
end

-- config / snapshot
function Config.snapshot(options)
  local out = {}
  for id, handle in pairs(options or {}) do
    if type(handle) == "table" and not handle.IgnoreConfig and handle.Value ~= nil then
      local ok, value = pcall(function() return handle.Value end)
      if ok then
        if typeof(value) == "Color3" then
          value = { __exodusType = "Color3", R = value.R, G = value.G, B = value.B, Transparency = handle.GetTransparency and handle:GetTransparency() or 0 }
        elseif typeof(value) == "EnumItem" then
          value = { __exodusType = value.EnumType == Enum.UserInputType and "Mouse" or "KeyCode", Name = value.Name }
        end
        if handle.SetExpanded then value = { __exodusType = "Branch", Value = value, Expanded = handle:IsExpanded() } end
        out[id] = value
      end
    end
  end
  return out
end

-- config / save
function Config.save(folder, name, options)
  folder = folder or Config.DefaultFolder
  name = name or "default"
  local data = Config.snapshot(options)
  local encoded = jsonEncode(data)
  if not encoded then return false end
  Env.makeFolder(folder)
  local ok = Env.writeFile(folder .. "/" .. name .. ".json", encoded)
  return ok == true
end

-- config / load
function Config.load(folder, name)
  folder = folder or Config.DefaultFolder
  name = name or "default"
  local text = Env.readFile(folder .. "/" .. name .. ".json")
  if not text then return nil end
  return jsonDecode(text)
end

-- config / apply
function Config.apply(options, saved)
  if type(saved) ~= "table" then return 0 end
  local applied = 0
  for id, value in pairs(saved) do
    local handle = options and options[id]
    if type(handle) == "table" and not handle.IgnoreConfig and type(handle.SetValue) == "function" then
      if type(value) == "table" and value.__exodusType == "Branch" then
        if handle.SetExpanded then handle:SetExpanded(value.Expanded) end
        value = value.Value
      end
      if type(value) == "table" and value.__exodusType == "Color3" then
        if type(value.R) == "number" and type(value.G) == "number" and type(value.B) == "number" then
          if handle.SetTransparency then handle:SetTransparency(value.Transparency) end
          value = Color3.new(value.R, value.G, value.B)
        end
      elseif type(value) == "table" and value.__exodusType == "Mouse" then
        if type(value.Name) ~= "string" or not value.Name:match("^MouseButton[123]$") then continue end
        value = Enum.UserInputType[value.Name]
      elseif type(value) == "table" and value.__exodusType == "KeyCode" then
        local ok, key = pcall(function() return Enum.KeyCode[value.Name] end)
        value = ok and key or Enum.KeyCode.Unknown
      end
      local ok, accepted = pcall(handle.SetValue, handle, value)
      if ok and accepted ~= false then
        applied += 1
      end
    end
  end
  return applied
end
Config.encode = jsonEncode
Config.decode = jsonDecode

return Config
