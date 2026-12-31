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
function Profiles.build(lib, section, prefix, window)
  local list = section:AddDropdown(prefix .. ".Profiles", {
    Title = "Perfil selecionado",
    Searchable = true,
    Values = lib:ListConfigs(),
    IgnoreConfig = true,
  })
  local input = section:AddInput(prefix .. ".ProfileName", { Title = "Novo perfil", Placeholder = "Nome do perfil", IgnoreConfig = true })
  if not input or not list then return end
  local selected = list:AddChildren({ Expanded = true })
  local create = input:AddChildren()
  local function action(container, title, callback)
    container:AddButton({
      Title = title,
      Callback = function()
        local ok = callback(list.Value, input.Value)
        list:SetValues(lib:ListConfigs())
        lib:Notify({ Channel = "bubble", Title = ok and "Concluído" or "Confira o perfil e as permissões", Duration = 2 })
      end,
    })
  end
  action(
    create,
    "Criar perfil",
    function(_, name) return valid(name) and not Env.readFile(lib._configFolder .. "/" .. name .. ".json") and lib:SaveConfig(name) end
  )
  local use = selected:AddPair()
  action(use.Left, "Aplicar perfil", function(name) return name and lib:LoadConfig(name) > 0 end)
  action(use.Right, "Atualizar selecionado", function(name) return name and lib:SaveConfig(name) end)
  local startup = selected:AddGroup({ Title = "Ao abrir", Collapsible = true, Collapsed = true })
  action(startup, "Usar ao abrir", function(name) return name and lib:SetAutoloadConfig(name) end)
  action(startup, "Desativar carregamento automático", function() return lib:SetAutoloadConfig(nil) end)
  local manage = selected:AddGroup({ Title = "Gerenciar perfil", Collapsible = true, Collapsed = true })
  local destination = manage:AddInput(prefix .. ".ProfileDestination", { Title = "Novo nome", IgnoreConfig = true })
  local rename = destination:AddChildren()
  local operations = rename:AddPair()
  action(operations.Left, "Renomear", function(name) return name and lib:RenameConfig(name, destination.Value) end)
  action(operations.Right, "Duplicar", function(name) return name and lib:DuplicateConfig(name, destination.Value) end)
  manage:AddButton({
    Title = "Excluir perfil",
    Callback = function()
      local name = list.Value
      if not name or not window then return end
      window:Dialog({
        Title = "Excluir " .. name .. "?",
        Buttons = {
          { Title = "Cancelar" },
          {
            Title = "Excluir",
            Style = "danger",
            Callback = function()
              if lib:DeleteConfig(name) then list:SetValues(lib:ListConfigs()) end
            end,
          },
        },
      })
    end,
  })
end
Profiles.valid = valid

return Profiles
