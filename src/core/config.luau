--!optimize 2
local Config = {}

Config.DefaultFolder = "ExodusUi"

local function jsonEncode(value)
  local http = game:GetService("HttpService")
  local ok, encoded = pcall(function()
    return http:JSONEncode(value)
  end)
  if ok then
    return encoded
  end
  return nil
end

local function jsonDecode(text)
  local http = game:GetService("HttpService")
  local ok, decoded = pcall(function()
    return http:JSONDecode(text)
  end)
  if ok and type(decoded) == "table" then
    return decoded
  end
  return nil
end

-- Extrai { [Id] = Value } de Options (tabela de handles).
function Config.snapshot(options)
  local out = {}
  for id, handle in pairs(options or {}) do
    if type(handle) == "table" and handle.Value ~= nil then
      local ok, value = pcall(function()
        return handle.Value
      end)
      if ok then
        if typeof(value) == "Color3" then
          value = { __exodusType = "Color3", R = value.R, G = value.G, B = value.B, Transparency = handle:GetTransparency() }
        elseif typeof(value) == "EnumItem" then
          value = { __exodusType = "KeyCode", Name = value.Name }
        end
        if handle.SetExpanded then
          value = { __exodusType = "Branch", Value = value, Expanded = handle:IsExpanded() }
        end
        out[id] = value
      end
    end
  end
  return out
end

function Config.save(provider, folder, name, options)
  if type(provider) ~= "table" or type(provider.Save) ~= "function" then return false end
  local encoded = jsonEncode(Config.snapshot(options))
  if not encoded then return false end
  local ok, saved = pcall(provider.Save, provider, folder, name or "default", encoded)
  return ok and saved ~= false
end

function Config.load(provider, folder, name)
  if type(provider) ~= "table" or type(provider.Load) ~= "function" then return nil end
  local ok, encoded = pcall(provider.Load, provider, folder, name or "default")
  if not ok or type(encoded) ~= "string" then return nil end
  return jsonDecode(encoded)
end

-- Aplica valores salvos nos handles de Options (sem quebrar se um Id sumiu).
function Config.apply(options, saved)
  if type(saved) ~= "table" then
    return 0
  end
  local applied = 0
  for id, value in pairs(saved) do
    local handle = options and options[id]
    if type(handle) == "table" and type(handle.SetValue) == "function" then
      local expanded
      if type(value) == "table" and value.__exodusType == "Branch" then
        expanded = value.Expanded
        value = value.Value
      end
      local transparency
      if type(value) == "table" and value.__exodusType == "Color3" then
        if type(value.R) ~= "number" or type(value.G) ~= "number" or type(value.B) ~= "number" then continue end
        transparency = value.Transparency
        value = Color3.new(value.R, value.G, value.B)
      elseif type(value) == "table" and value.__exodusType == "KeyCode" then
        local ok, key = pcall(function() return Enum.KeyCode[value.Name] end)
        value = ok and key or Enum.KeyCode.Unknown
      end
      local ok, accepted = pcall(handle.SetValue, handle, value, transparency)
      if ok and accepted ~= false then
        if handle.SetExpanded and type(expanded) == "boolean" then handle:SetExpanded(expanded) end
        applied += 1
      end
    end
  end
  return applied
end

return Config
