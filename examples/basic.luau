-- LocalScript em examples, com dist/main como ModuleScript, ou loadstring.
local function loadLibrary()
  if script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("dist") then
    return require(script.Parent.Parent.dist.main)
  end
  return loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
  ))()
end

local ExodusUi = loadLibrary().new()

local Window = ExodusUi:CreateWindow({
    Title = "Exodus",
    SubTitle = "Preferências",
    Font = "BuilderSans",
    Animations = true,
})

local Main = Window:AddTab({ Title = "Geral", Icon = "exodus.home" })
local Search = Main:AddSection("Busca")
local Controls = Main:AddSection("Preferências")

Search:AddInput("Search", {
    Title = "Filtrar",
    Placeholder = "Título do componente…",
    Callback = function(query) Controls:SetFilter(query) end,
})
Controls:AddCheckbox("Enabled", { Title = "Habilitado", Default = true })
Controls:AddStepper("Amount", { Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2 })
Controls:AddSlider("Volume", { Title = "Volume", Default = 60, Min = 0, Max = 100, Suffix = "%" })
Controls:AddDropdown("Quality", {
    Title = "Qualidade",
    Values = { "Baixa", "Média", "Alta" },
    Default = "Alta",
})

local Advanced = Main:AddGroup({ Title = "Avançado", Collapsible = true, Collapsed = true })
Advanced:AddKeybind("Shortcut", {
    Title = "Atalho",
    Default = Enum.KeyCode.F,
    Mode = "Hold",
    Callback = function(active) print("Ativo:", active) end,
})

local Settings = Window:AddTab({ Title = "Aparência", Icon = "exodus.settings" })
local Appearance = Settings:AddSection("Visual")
Appearance:AddColorpicker("Tint", { Title = "Cor", Default = Color3.fromRGB(143, 113, 247) })

local mini = Window:AddMini("Quick", {
    Title = "UI",
    Callback = function() Window:Toggle() end,
})
Appearance:AddButton({ Title = "Mostrar mini", Callback = function() mini:Show() end })

Window:AddFooterButton({
    Id = "settings",
    Title = "Aparência",
    Icon = "exodus.settings",
    Callback = function() Settings:Select() end,
})

ExodusUi.Options.Enabled:OnChanged(function(value) print("Habilitado:", value) end)
ExodusUi:Notify({ Title = "Exodus", Content = "Preferências disponíveis.", Duration = 4 })

Main:Select()
