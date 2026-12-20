--!optimize 2
local Lifetime = require(script.Parent.src.core.lifetime)
local Config = require(script.Parent.src.core.config)
local State = require(script.Parent.src.foundation.state)
local Theme = require(script.Parent.src.theme.theme)
local Assets = require(script.Parent.src.theme.assets)
local WindowModule = require(script.Parent.src.ui.window)
local Overlay = require(script.Parent.src.ui.overlay)
local Native = require(script.Parent.src.addons.native)

export type StorageProvider = {
  Save: (self: StorageProvider, folder: string, name: string, json: string) -> boolean?,
  Load: (self: StorageProvider, folder: string, name: string) -> string?,
}

export type RuntimeConfig = { Animations: boolean?, ReducedMotion: boolean?, Storage: StorageProvider? }

export type AssetAnimation = {
  FrameSize: Vector2, FrameCount: number, Columns: number, FPS: number,
}

export type AssetOptions = { Recolorable: boolean?, Animation: AssetAnimation?, Fallback: string? }

export type ValueHandle<T> = {
  Id: string, Instance: GuiObject, Kind: string, Value: T,
  GetValue: (self: ValueHandle<T>) -> T,
  SetValue: (self: ValueHandle<T>, value: T) -> boolean,
  Subscribe: (self: ValueHandle<T>, callback: (T, T) -> ()) -> (() -> ()),
  SetVisible: (self: ValueHandle<T>, visible: boolean) -> (),
  SetEnabled: (self: ValueHandle<T>, enabled: boolean) -> (),
  Destroy: (self: ValueHandle<T>) -> (),
}

export type WindowConfig = {
  Title: string?, SubTitle: string?, Theme: string?, Font: any, Logo: string?,
  Size: UDim2?, MinSize: Vector2?, MaxSize: Vector2?, TabWidth: number?, NavLimit: number?, FooterLimit: number?,
  Resizable: boolean?, Animations: boolean?, ReducedMotion: boolean?, Acrylic: boolean?,
  LauncherShape: ("square" | "circle" | "pill")?, LauncherContent: ("logo" | "letter")?,
  MinimizeKey: (Enum.KeyCode | false)?, DefaultPages: (boolean | { [string]: boolean | ((any, any, any) -> ()) })?,
  TextColor: Color3?, TitleColor: Color3?, DescriptionColor: Color3?, Folder: string?,
  Build: ((window: any, library: any) -> ())?, OnRestart: ((library: any) -> ())?,
}

local Library = {}
Library.__index = Library
Library.Version = "1.3.0"
Library.Native = Native

function Library.new(options: RuntimeConfig?)
  options = type(options) == "table" and table.clone(options) or {}
  local state = State.createRegistry()
  local lifetime = Lifetime.new()
  lifetime._motionEnabled = options.Animations ~= false and options.ReducedMotion ~= true
  local theme = Theme.new()
  local assets = Assets.new(lifetime, theme.current)
  return setmetatable({
    Options = state.Options,
    _state = state,
    _lifetime = lifetime,
    _theme = theme,
    _assets = assets,
    _overlay = Overlay.new(lifetime, theme.current, assets),
    _windows = {},
    _configFolder = "ExodusUi",
    _defaultFont = "BuilderSans",
    _motionEnabled = lifetime._motionEnabled,
    _runtimeOptions = options,
    _storage = options.Storage,
    _status = "active",
  }, Library)
end

function Library:CreateWindow(config: WindowConfig?)
  if self._status ~= "active" then return nil end
  return WindowModule.create(self, config)
end

function Library:CreateTheme(name, tokens)
  return self._theme:createTheme(name, tokens)
end

function Library:SetTheme(name)
  local applied = self._theme:setTheme(name)
  if not applied then return nil end
  for _, window in ipairs(self._windows) do window._applyTheme() end
  self._assets.repaint()
  return applied
end

function Library:GetTheme() return self._theme:getTheme() end
function Library:RegisterAsset(name: string, image: string, options: AssetOptions?) return self._assets.register(name, image, options) end
function Library:SetAsset(name, image, options) return self._assets.set(name, image, options) end
function Library:GetAsset(name) return self._assets.get(name) end
function Library:GetAssetNames() return self._assets.names() end

function Library:SetLogo(image)
  if image ~= nil and type(image) ~= "string" then return false end
  self._defaultLogo = image
  return true
end

function Library:SetFont(font)
  self._defaultFont = font
end

function Library:Notify(config)
  if self._status ~= "active" then return nil end
  local properties = table.clone(config or {})
  properties.Animations = properties.Animations ~= false and self._motionEnabled
  return self._overlay.notify(self._lifetime, properties, self._defaultFont)
end

function Library:SetStorage(provider: StorageProvider?)
  if provider ~= nil and (type(provider) ~= "table" or type(provider.Save) ~= "function" or type(provider.Load) ~= "function") then
    warn("[ExodusUi] Storage requer os métodos Save e Load.")
    return false
  end
  self._storage = provider
  return true
end

function Library:SaveConfig(name)
  return Config.save(self._storage, self._configFolder, name, self.Options)
end

function Library:LoadConfig(name)
  return Config.apply(self.Options, Config.load(self._storage, self._configFolder, name))
end

function Library:SetConfigFolder(folder)
  if type(folder) ~= "string" or folder == "" then return false end
  self._configFolder = folder
  return true
end

function Library:Destroy(immediate, done)
  if self._status == "closing" and immediate then
    for _, window in ipairs(table.clone(self._windows)) do window:_exit(true) end
    self._overlay.finish()
    if done then done() end
    return true
  end
  if self._status ~= "active" then return false end
  self._status = "closing"
  local windows = table.clone(self._windows)
  local remaining = #windows + 1
  local function finish()
    remaining -= 1
    if remaining ~= 0 then return end
    self._status = "destroyed"
    self._destroyed = true
    self._lifetime:destroy()
    if done then done() end
  end
  for _, window in ipairs(windows) do window:_exit(immediate == true, finish) end
  if immediate then finish() else self._overlay.exit(finish) end
  return true
end

function Library:_canRebuild()
  if #self._windows == 0 then return false end
  for _, window in ipairs(self._windows) do
    if not window._recipe then return false end
  end
  return true
end

function Library:_refreshRestartControls()
  local canRebuild = self:_canRebuild()
  for _, window in ipairs(self._windows) do window:_refreshRestart(canRebuild) end
end

function Library:Restart(build)
  if self._status ~= "active" then return false end
  if build == nil then
    if not self:_canRebuild() then return false end
    local recipes = {}
    for index, window in ipairs(self._windows) do recipes[index] = table.clone(window._recipe) end
    build = function(replacement)
      for _, recipe in ipairs(recipes) do replacement:CreateWindow(recipe) end
    end
  elseif type(build) ~= "function" then
    return false
  end
  local options = table.clone(self._runtimeOptions)
  options.Storage = self._storage
  return self:Destroy(false, function()
    local nextLibrary = Library.new(options)
    nextLibrary._configFolder = self._configFolder
    nextLibrary._defaultFont = self._defaultFont
    nextLibrary._defaultLogo = self._defaultLogo
    local ok, message = pcall(build, nextLibrary)
    if not ok then
      nextLibrary:Destroy(true)
      warn("[ExodusUi] Falha na reinicialização: " .. tostring(message))
    end
  end)
end

local ExodusUi = Library.new()
return ExodusUi
