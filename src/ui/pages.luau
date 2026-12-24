--!strict
--!optimize 2
-- [[ pages ]]

local Profiles = require(script.Parent.Parent.core.profiles)
local Scope = require(script.Parent.Parent.core.scope)
local Theme = require(script.Parent.Parent.theme.theme)
local Pages = {}

-- pages / attach
function Pages.attach(ctx)
  local window, lib, theme = ctx.window, ctx.lib, Theme.current
  function window:AddInfoTab(infoConfig)
    if type(infoConfig) ~= "table" then infoConfig = {} end
    local tab = window:AddTab({
      Title = infoConfig.Title or "Info",
      Icon = infoConfig.Icon or "exodus.information",
      Description = infoConfig.Description or "Sobre a ExodusUi",
      Header = "Info",
    })
    if not tab then return nil end
    local about = tab:AddSection(infoConfig.SectionTitle or "Sobre")
    local uiName = about:AddDisplay({ Title = "UI", Content = infoConfig.Name or "ExodusUi" })
    local version = about:AddDisplay({ Title = "Versão", Content = infoConfig.Version or lib.Version })
    local aboutText = about:AddParagraph({
      Title = infoConfig.AboutTitle or "ExodusUi",
      Content = infoConfig.About or "Biblioteca de interfaces em Luau para desktop e celular.",
    })
    tab._info = { Name = uiName, Version = version, About = aboutText }
    function tab:SetInfoName(text)
      if tab._info and tab._info.Name then tab._info.Name:SetValue(text) end
    end
    function tab:SetInfoVersion(text)
      if tab._info and tab._info.Version then tab._info.Version:SetValue(text) end
    end
    function tab:SetInfoAbout(text)
      if tab._info and tab._info.About then tab._info.About:SetValue(text) end
    end
    if type(infoConfig.Extra) == "function" then pcall(infoConfig.Extra, tab) end
    return tab
  end

  -- configuration tab
  function window:AddConfigTab(cfg)
    if type(cfg) ~= "table" then cfg = {} end
    local fileName = type(cfg.FileName) == "string" and cfg.FileName ~= "" and cfg.FileName or "default"
    local prefix = cfg.IdPrefix or "Config"
    local tab = window:AddTab({
      Title = cfg.Title or "Config",
      Icon = cfg.Icon or "exodus.settings",
      Description = cfg.Description or "Configurações e aparência",
      Header = "Config",
    })
    if not tab then return nil end
    local section = tab:AddSection(cfg.SectionTitle or "Config")
    if cfg.SaveButton ~= false then
      section:AddButton({
        Title = cfg.SaveTitle or "Salvar config",
        Description = cfg.SaveDescription or ("Salva os Values de Options em " .. fileName .. ".json."),
        Callback = function()
          local ok = lib:SaveConfig(fileName)
          if type(cfg.OnSave) == "function" then pcall(cfg.OnSave, ok) end
          lib:Notify({ Title = "Config", Content = ok and "Config salva" or "Gravação indisponível", Channel = "toast" })
        end,
      })
    end
    if cfg.LoadButton ~= false then
      section:AddButton({
        Title = cfg.LoadTitle or "Carregar config",
        Description = cfg.LoadDescription or ("Carrega " .. fileName .. ".json e aplica nos componentes."),
        Callback = function()
          local count = lib:LoadConfig(fileName)
          if type(cfg.OnLoad) == "function" then pcall(cfg.OnLoad, count) end
          lib:Notify({ Title = "Config", Content = "Opções carregadas: " .. tostring(count), Channel = "toast" })
        end,
      })
    end
    if cfg.Profiles ~= false then
      local profiles = tab:AddGroup({ Title = "Perfis", Collapsible = true, Collapsed = true })
      Profiles.build(lib, profiles, prefix)
      profiles:AddButton({
        Title = "Excluir perfil",
        Callback = function()
          local selected = lib:GetOption(prefix .. ".Profiles")
          if not selected or not selected.Value then return end
          local name = selected.Value
          window:Dialog({
            Title = "Excluir " .. name .. "?",
            Buttons = {
              { Title = "Cancelar" },
              {
                Title = "Excluir",
                Style = "danger",
                Callback = function()
                  if lib:DeleteConfig(name) then selected:SetValues(lib:ListConfigs()) end
                end,
              },
            },
          })
        end,
      })
    end
    if cfg.Minis then
      local group = tab:AddGroup({ Title = "Minis", Collapsible = true, Collapsed = true })
      group:AddLabel("Posição e visibilidade")
      for _, option in ipairs({
        { "Locked", "Travar posições", false },
        { "Invisible", "Invisíveis", false },
      }) do
        group:AddToggle(prefix .. ".Minis." .. option[1], {
          Title = option[2],
          Default = option[3],
          Callback = function(value)
            local values = { [option[1]] = value }
            window:SetMiniDefaults(values)
            window:SetMinis(values)
          end,
        })
      end
      group:AddLabel("Tamanho")
      group:AddSlider(prefix .. ".Minis.Scale", {
        Title = "Escala",
        Min = 50,
        Max = 200,
        Default = 100,
        Suffix = "%",
        Callback = function(value)
          window:SetMiniDefaults({ Scale = value / 100 })
          window:SetMinis({ Scale = value / 100 })
        end,
      })
    end
    if cfg.Appearance ~= false then
      local appearance = tab:AddSection(cfg.AppearanceTitle or "Aparência")
      appearance:AddToggle(prefix .. ".KeepOnScreen", {
        Title = "Manter interfaces na tela",
        Default = window:GetAllowOffscreen() == false,
        Callback = function(value) window:SetAllowOffscreen(not value) end,
      })
      appearance:AddDropdown(
        prefix .. ".Theme",
        { Title = "Tema", Values = lib:GetThemes(), Normalize = Theme.canonical, Default = theme.Palette, Callback = function(name) lib:SetTheme(name) end }
      )
      local accentPicker = appearance:AddColorpicker(prefix .. ".Accent", {
        Title = "Cor principal",
        IgnoreConfig = true,
        Default = theme.Accent,
        Callback = function(color) lib:SetAccent(color) end,
      })
      if accentPicker then
        function accentPicker:Reset()
          self:SetTransparency(0)
          lib:SetAccent(nil)
        end
        local pickerCtx = Scope.attach(ctx, accentPicker.Instance)
        pickerCtx.paints[1] = function()
          accentPicker.Value = theme.Accent
          accentPicker._apply(theme.Accent)
        end
        appearance:AddButton({ Title = "Restaurar cor principal", Callback = function() lib:SetAccent(nil) end })
      end
      appearance:AddColorpicker(prefix .. ".TextColor", {
        Title = "Cor dos textos",
        IgnoreConfig = true,
        Default = theme.Text,
        Callback = function(color) window:SetTextColor(color) end,
      })
    end
    if type(cfg.Extra) == "function" then pcall(cfg.Extra, tab) end
    return tab
  end
end

return Pages
