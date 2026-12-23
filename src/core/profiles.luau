--!strict
--!optimize 2
-- [[ profiles ]]

local Env = require(script.Parent.env)
local Config = require(script.Parent.config)
local Profiles = {}
local function valid(name) return type(name) == "string" and #name <= 96 and name:match("^[%w_%-][%w_%. %-]*$") and not name:find("..", 1, true) end

-- profiles / attach
function Profiles.attach(lib)
  function lib:ListConfigs()
    local list, result = Env.get("listfiles"), {}
    if not list then return result end
    local ok, paths = pcall(list, self._configFolder)
    if ok and type(paths) == "table" then
      for _, path in ipairs(paths) do
        local name = path:match("([^/\\]+)%.json$")
        if valid(name) then table.insert(result, name) end
      end
    end
    table.sort(result)
    return result
  end
  function lib:GetAutoloadConfig()
    local name = Env.readFile(self._configFolder .. "/autoload.txt")
    return valid(name) and name or nil
  end
  function lib:SetAutoloadConfig(name)
    if name and (not valid(name) or not Config.load(self._configFolder, name)) then return false end
    Env.makeFolder(self._configFolder)
    return Env.writeFile(self._configFolder .. "/autoload.txt", name or "")
  end
  function lib:LoadAutoloadConfig()
    local name = self:GetAutoloadConfig()
    return name and self:LoadConfig(name) or 0
  end
  function lib:DeleteConfig(name)
    local remove = Env.get("delfile")
    if not valid(name) or not remove then return false end
    local ok = pcall(remove, self._configFolder .. "/" .. name .. ".json")
    if ok and self:GetAutoloadConfig() == name then self:SetAutoloadConfig(nil) end
    return ok
  end
  function lib:DuplicateConfig(name, target)
    if not valid(name) or not valid(target) then return false end
    local dest = self._configFolder .. "/" .. target .. ".json"
    if Env.readFile(dest) then return false end
    local data = Config.load(self._configFolder, name)
    if not data then return false end
    local encoded = Config.encode(data)
    return encoded ~= nil and Env.writeFile(dest, encoded)
  end
  function lib:RenameConfig(name, target)
    if not Env.get("delfile") or not self:DuplicateConfig(name, target) then return false end
    local auto = self:GetAutoloadConfig() == name
    if not self:DeleteConfig(name) then return false end
    return not auto or self:SetAutoloadConfig(target)
  end
  function lib:ExportConfig() return Config.encode(Config.snapshot(self.Options)) end
  function lib:ImportConfig(text) return Config.apply(self.Options, Config.decode(text)) end
  function lib:ResetConfig()
    for _, handle in pairs(self.Options) do
      if not handle.IgnoreConfig and handle.Reset then handle:Reset() end
    end
  end
end

-- profiles / build
function Profiles.build(lib, section, prefix)
  local input = section:AddInput(prefix .. ".ProfileName", { Title = "Nome do perfil", IgnoreConfig = true })
  local list = section:AddDropdown(prefix .. ".Profiles", {
    Title = "Perfis",
    Searchable = true,
    Values = lib:ListConfigs(),
    IgnoreConfig = true,
  })
  if not input or not list then return end
  local function action(title, callback)
    section:AddButton({
      Title = title,
      Callback = function()
        local ok = callback(list.Value, input.Value)
        list:SetValues(lib:ListConfigs())
        lib:Notify({ Channel = "bubble", Title = ok and "Concluído" or "Confira o perfil e as permissões", Duration = 2 })
      end,
    })
  end
  action("Criar perfil", function(_, name) return valid(name) and not Env.readFile(lib._configFolder .. "/" .. name .. ".json") and lib:SaveConfig(name) end)
  action("Atualizar selecionado", function(name) return name and lib:SaveConfig(name) end)
  action("Aplicar perfil", function(name) return name and lib:LoadConfig(name) > 0 end)
  action("Renomear", function(name, dest) return lib:RenameConfig(name, dest) end)
  action("Duplicar", function(name, dest) return lib:DuplicateConfig(name, dest) end)
  action("Usar ao abrir", function(name) return name and lib:SetAutoloadConfig(name) end)
  action("Desativar carregamento automático", function() return lib:SetAutoloadConfig(nil) end)
end
Profiles.valid = valid

return Profiles
