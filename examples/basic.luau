local ExodusUi = loadstring(game:HttpGet(
	"https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
))()

-- Asset branco que pode receber a cor do tema
ExodusUi:RegisterAsset("logo", "rbxassetid://123456789", { Recolorable = true })

local Window = ExodusUi:CreateWindow({
	Title = "Exodus",
	Logo = "logo",
	Font = Enum.Font.Gotham,
	Theme = "Exodus",
	NavLimit = 8,
})

local Main = Window:AddTab({ Title = "Main", Icon = "exodus.home" })
local Combat = Main:AddSection("Combat")

Combat:AddToggle("AutoFarm", {
	Title = "Auto Farm",
	Default = false,
	Callback = function(on) print("AutoFarm:", on) end,
})

Combat:AddSlider("WalkSpeed", {
	Title = "WalkSpeed",
	Default = 16, Min = 16, Max = 100,
	Callback = function(v) print("Speed:", v) end,
})

Combat:AddDropdown("Target", {
	Title = "Target",
	Values = { "Nearest", "Lowest HP", "Random" },
	Default = "Nearest",
})

Combat:AddButton({
	Title = "Reset",
	Callback = function() print("Reset") end,
})

Window:AddFooterButton({
	Title = "Settings",
	Icon = "exodus.settings",
	Callback = function() Window:SelectTab(2) end,
})

ExodusUi:Notify({ Title = "ExodusUi", Content = "Carregado." })
