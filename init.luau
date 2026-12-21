--!optimize 2
-- ExodusUi v1.4.0 — entry point.
-- Uso:
--   local ExodusUi = loadstring(game:HttpGet(
--     "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
--   ))()
--   local Window = ExodusUi:CreateWindow({ Title = "Exodus" })
-- Tambem da para dar require neste arquivo quando a pasta esta no jogo.
-- Tema Exodus; animacoes curtas e opcionais.

local Env = require(script.Parent.src.core.env)
local Lifetime = require(script.Parent.src.core.lifetime)
local Profiles = require(script.Parent.src.core.profiles)
local Config = require(script.Parent.src.core.config)
local State = require(script.Parent.src.foundation.state)
local Theme = require(script.Parent.src.theme.theme)
local Assets = require(script.Parent.src.theme.assets)
local WindowModule = require(script.Parent.src.ui.window)
local Components = require(script.Parent.src.ui.components)
local Overlay = require(script.Parent.src.ui.overlay)

-- Guarda anti-dupla-execucao (padrao das UIs famosas).
-- Fluent/Rayfield resolvem o reload assim: a instancia anterior e
-- destruida limpo antes de criar a nova (scripts guardam a janela em
-- getgenv() e dao Destroy() antes de carregar de novo; o Rayfield ainda
-- destroi a interface anterior encontrada no CoreGui). Aqui a library
-- faz isso sozinha, no load: se ja existe uma instancia carregada em
-- getgenv() (executor) ou _G (fallback, ex.: Studio), ela e destruida
-- — janelas, minis, notificacoes, conexoes e Options — antes de criar
-- a nova. Depois, qualquer ScreenGui orfao chamado "ExodusUi" e removido
-- (caso de instancia antiga, sem a guarda). Executar o loadstring duas
-- vezes nunca deixa duas janelas, duas minis ou conexoes duplicadas.
local function getGlobalEnv()
  return Env.globalEnv()
end

local function destroyPreviousInstance()
  local env = getGlobalEnv()
  if type(env) == "table" then
    local previous = env.ExodusUi
    if type(previous) == "table" and type(previous.Destroy) == "function" then
      pcall(previous.Destroy, previous, true)
    end
    pcall(function()
      env.ExodusUi = nil
    end)
  end
  local okParent, parentGui = pcall(Env.parentGui)
  if okParent and parentGui and type(parentGui.GetChildren) == "function" then
    local okChildren, children = pcall(parentGui.GetChildren, parentGui)
    if okChildren and type(children) == "table" then
      for _, child in ipairs(children) do
        if (typeof(child) == "Instance" or type(child) == "table") and (child.Name == "ExodusUi" or child.Name == "ExodusUiOverlay") and type(child.Destroy) == "function" then
          pcall(child.Destroy, child)
        end
      end
    end
  end
end

destroyPreviousInstance()

local ExodusUi = {}
ExodusUi.Version = "1.4.0"
ExodusUi.Options = State.getOptions()
Profiles.attach(ExodusUi)
ExodusUi._miniDefaults = {}
function ExodusUi:SetMiniDefaults(values)
  for key, value in pairs(values) do self._miniDefaults[key] = value end
  for _, window in ipairs(self._windows) do window:SetMiniDefaults(values) end
end

ExodusUi._lifetime = Lifetime.new()
ExodusUi._windows = {}
ExodusUi._configFolder = "ExodusUi"
ExodusUi._defaultLogo = nil
ExodusUi._defaultFont = Enum.Font.Gotham
ExodusUi._destroyed = false

ExodusUi._components = table.clone(Components)
function ExodusUi:RegisterComponent(name, build)
  if type(name) ~= "string" or name == "" or type(build) ~= "function" or self._components[name] then return false end
  self._components[name] = build
  return true
end

ExodusUi._locales = {}
ExodusUi._translations = setmetatable({}, {__mode="k"})
function ExodusUi:RegisterLocale(name, translations)
  if type(name) ~= "string" or type(translations) ~= "table" then return false end
  self._locales[name] = table.clone(translations)
  return true
end
function ExodusUi:Translate(key, original)
  local strings = self._locales[self._locale]
  return strings and strings[key] or original or key
end
function ExodusUi:_localize(node, key, original)
  if not node or not key then return end
  self._translations[node] = { key, original or node.Text }
  node.Text = self:Translate(key, original or node.Text)
end
function ExodusUi:SetLocale(name)
  if not self._locales[name] then return false end
  self._locale = name
  for node, entry in pairs(self._translations) do
    if node.Parent then node.Text = self:Translate(entry[1],entry[2]) end
  end
  return true
end

function ExodusUi:CreateWindow(config)
  if ExodusUi._destroyed then
    warn("[ExodusUi] Esta instancia foi destruida (reload). Use a instancia retornada pelo loadstring mais recente.")
    return nil
  end
  return WindowModule.create(ExodusUi, config)
end

function ExodusUi:CreateTheme(name, tokens)
  return Theme.createTheme(name, tokens)
end

function ExodusUi:SetTheme(name)
  local previous = table.clone(Theme.current)
  local applied = Theme.setTheme(name)
  if not applied then
    return nil
  end
  for _, window in ipairs(ExodusUi._windows) do
    if window._applyTheme then
      window._applyTheme(previous)
    end
  end
  return applied
end

function ExodusUi:GetTheme()
  return Theme.getTheme()
end

function ExodusUi:RegisterAsset(name, image, opts)
  return Assets.register(name, image, opts)
end

function ExodusUi:SetAsset(name, image, opts)
  return Assets.set(name, image, opts)
end

function ExodusUi:PreloadAssets(names, done)
  if type(names) ~= "table" or (done and type(done) ~= "function") then return nil end
  return Assets.preload(table.clone(names),done)
end

function ExodusUi:GetAsset(name)
  return Assets.get(name)
end

-- Devolve uma cópia do catálogo sem carregar os PNGs.
function ExodusUi:GetCatalog()
  return Assets.catalog()
end

-- Temas registrados (nomes), em ordem alfabética. Inclui "Exodus" e os
-- criados com CreateTheme.
function ExodusUi:GetThemes()
  return Theme.listThemes()
end

-- Atalho de leitura para um elemento com estado: ExodusUi.Options[Id].
-- Devolve o handle ou nil quando o Id não existe.
function ExodusUi:GetOption(id)
  if type(id) ~= "string" then
    return nil
  end
  return State.get(id)
end

-- Janelas abertas nesta instância (cópia; mexer na tabela não afeta a
-- library). Cada janela tem Destroy(), Show()/Hide() e os demais métodos.
function ExodusUi:GetWindows()
  return table.clone(ExodusUi._windows)
end

function ExodusUi:SetLogo(image)
  ExodusUi._defaultLogo = image
end

function ExodusUi:SetFont(font)
  ExodusUi._defaultFont = font
end

function ExodusUi:Notify(config)
  if ExodusUi._destroyed then return nil end
  if config ~= nil and type(config) ~= "table" then
    warn("[ExodusUi] Notify precisa de uma tabela de config.")
    return nil
  end
  return Overlay.notify(ExodusUi._lifetime, config, ExodusUi._defaultFont)
end

function ExodusUi:SaveConfig(name)
  if not Profiles.valid(name) then
    warn("[ExodusUi] SaveConfig precisa de um nome (string).")
    return false
  end
  return Config.save(ExodusUi._configFolder, name, ExodusUi.Options)
end

function ExodusUi:LoadConfig(name)
  if not Profiles.valid(name) then
    warn("[ExodusUi] LoadConfig precisa de um nome (string).")
    return 0
  end
  local saved = Config.load(ExodusUi._configFolder, name)
  if not saved then
    return 0
  end
  return Config.apply(ExodusUi.Options, saved)
end

function ExodusUi:SetConfigFolder(folder)
  if type(folder) == "string" and folder ~= "" then
    ExodusUi._configFolder = folder
  end
end

function ExodusUi._finishDestroy()
  if not ExodusUi._destroyed or #ExodusUi._windows > 0 then return end
  State.clear()
  ExodusUi._lifetime:destroy()
  local env = getGlobalEnv()
  if type(env) == "table" and env.ExodusUi == ExodusUi then env.ExodusUi = nil end
end

function ExodusUi:Destroy(immediate)
  if ExodusUi._destroyed and not immediate then return end
  ExodusUi._destroyed = true
  for _, window in ipairs(self:GetWindows()) do
    if immediate then window._destroyNow() else window:Destroy() end
  end
  ExodusUi._finishDestroy()
end

-- Registra esta instancia no ambiente global: a guarda no topo deste
-- arquivo destroi ela numa proxima carga (loadstring executado de novo).
-- Sem ambiente gravavel (ex.: CLI do Luau), o registro e pulado e a
-- guarda conta so com a varredura de orfaos.
do
  local env = getGlobalEnv()
  if type(env) == "table" then
    pcall(function()
      env.ExodusUi = ExodusUi
    end)
  end
end

return ExodusUi
