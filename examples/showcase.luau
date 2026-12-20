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
local window = ExodusUi:CreateWindow({
  Title = "Exodus",
  SubTitle = "Catálogo de componentes",
  Font = "BuilderSans",
  Animations = true,
})
local tab = window:AddTab({ Title = "Overview", Icon = "exodus.home" })
local search = tab:AddSection("Search")
local controls = tab:AddSection("Preferences")
search:AddInput("Search", {
  Title = "Filter",
  Placeholder = "Component title…",
  Callback = function(query) controls:SetFilter(query) end,
})
controls:AddCheckbox("Enabled", { Title = "Enabled", Default = true })
controls:AddStepper("Amount", { Title = "Amount", Default = 4, Min = 0, Max = 20, Step = 2 })
controls:AddSlider("Volume", { Title = "Volume", Default = 60, Min = 0, Max = 100, Suffix = "%" })
controls:AddDropdown("Quality", { Title = "Quality", Values = { "Low", "Medium", "High" }, Default = "High" })
controls:AddColorpicker("Tint", { Title = "Tint", Default = Color3.fromRGB(143, 113, 247) })
controls:AddProgressBar("Progress", { Title = "Progress", Default = 70 })
local group = tab:AddGroup({ Title = "Advanced · click to expand", Collapsible = true, Collapsed = true })
group:AddKeybind("Shortcut", { Title = "Shortcut", Default = Enum.KeyCode.F, Mode = "Hold" })
group:AddParagraph({ Title = "State", Content = "All state is available through ExodusUi.Options." })
local mini = window:AddMini("Quick", { Title = "UI", Callback = function() window:Toggle() end })
controls:AddButton({ Title = "Show mini", Callback = function() mini:Show() end })
window:AddFooterButton({
  Id = "dialog", Title = "Dialog",
  Callback = function()
    window:Dialog({ Title = "Exodus", Content = "Theme, font and state remain independent." })
  end,
})
ExodusUi:Notify({ Title = "ExodusUi", Content = "Ready to review.", Duration = 4 })

tab:Select()
