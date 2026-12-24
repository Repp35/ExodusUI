--!strict
--!optimize 2
-- [[ showcase ]]

local UI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"))()

-- label helper
UI:RegisterComponent("Caption", function(api)
  local label = Instance.new("TextLabel")
  label.BackgroundTransparency = 1
  label.Size = UDim2.fromScale(1, 1)
  label.Parent = api.Body
  return function(value, theme)
    label.Text = value
    label.TextColor3 = theme.Accent
  end
end)

-- showcase window
local window = UI:CreateWindow({
    Logo = true,
  Title = "Exodus",
  SubTitle = "Painel de áudio",
  Theme = "Ghost Inc",
  Autoload = true,
  Build = function(win)
    local tab = win:AddTab({ Title = "Som", Icon = "exodus.catalog.sound" })
    local section = tab:AddSection("Reprodução")

    -- audio controls
    local enabled = section:AddToggle("Audio", { Title = "Ativar áudio", Default = true })
    local settings = enabled:AddChildren()
    settings:AddDropdown("Output", {
      Title = "Saída",
      Values = { "Fones", "Monitor", "Caixas" },
      Searchable = true,
    })

    -- history chart
    local chart = section:AddChart("History", {
      Title = "Histórico do volume",
      Height = 68,
      Samples = 16,
      Default = { 40, 60, 45, 72 },
    })
    section:AddSlider("Volume", {
      Title = "Volume",
      Aliases = { "som", "nível" },
      EnabledWhen = "Audio",
      Min = 0,
      Max = 100,
      Default = 72,
      Suffix = "%",
      Callback = function(value) chart:Push(value) end,
    })

    -- paired controls
    local pair = section:AddPair()
    pair.Left:AddCheckbox("Mono", { Title = "Mono" })
    pair.Right:AddStepper("Balance", { Title = "Balanço", Min = -10, Max = 10 })
    section:AddRadio("Preset", { Title = "Perfil de som", Values = { "Música", "Voz", "Cinema" } })
    section:AddCustom("Caption", { Title = "Atalho", Type = "Caption", Height = 30, Default = "F abre a busca" })
    win:BindAction("Search", Enum.KeyCode.F, function() win:OpenSearch() end)
    win:AddMini("Quick", {
      Title = "Som",
      Bind = "Audio",
      Shape = "pill",
      Config = section,
      BuildSettings = function(children, mini)
        children:AddButton({ Title = "Centralizar", Callback = function() mini:SetPosition(UDim2.fromScale(0.4, 0.45)) end })
      end,
    })
    win:AddConfigTab({ Minis = true })
  end,
})
UI:Notify({ Title = "Painel de áudio pronto", Channel = "bubble", Duration = 2 })
