--!optimize 2
-- Save/Load de config da ExodusUi (B5).
-- Salva os Values de ExodusUi.Options em <Folder>/<name>.json.
-- Sem writefile (Studio, por exemplo), vira no-op silencioso.
-- Pasta padrao: "ExodusUi" (nunca a pasta antiga do hub).

local Env = require(script.Parent.env)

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
    if type(handle) == "table" and not handle.IgnoreConfig and handle.Value ~= nil then
      local ok, value = pcall(function()
        return handle.Value
      end)
      if ok then
        if typeof(value) == "Color3" then
          value = { __exodusType = "Color3", R = value.R, G = value.G, B = value.B, Transparency = handle.GetTransparency and handle:GetTransparency() or 0 }
        elseif typeof(value) == "EnumItem" then
          value = { __exodusType = value.EnumType == Enum.UserInputType and "Mouse" or "KeyCode", Name = value.Name }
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

function Config.save(folder, name, options)
  folder = folder or Config.DefaultFolder
  name = name or "default"
  local data = Config.snapshot(options)
  local encoded = jsonEncode(data)
  if not encoded then
    return false
  end
  Env.makeFolder(folder)
  local ok = Env.writeFile(folder .. "/" .. name .. ".json", encoded)
  return ok == true
end

-- Devolve a tabela salva, ou nil quando nao ha arquivo / nao ha suporte.
function Config.load(folder, name)
  folder = folder or Config.DefaultFolder
  name = name or "default"
  local text = Env.readFile(folder .. "/" .. name .. ".json")
  if not text then
    return nil
  end
  return jsonDecode(text)
end

-- Aplica valores salvos nos handles de Options (sem quebrar se um Id sumiu).
function Config.apply(options, saved)
  if type(saved) ~= "table" then
    return 0
  end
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
