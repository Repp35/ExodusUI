-- LocalScript em examples, com dist/main como ModuleScript, ou loadstring.
local ExodusUi
if script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("dist") then
  ExodusUi = require(script.Parent.Parent.dist.main)
else
  ExodusUi = loadstring(game:HttpGet(
    "https://raw.githubusercontent.com/Repp35/ExodusUi/main/dist/main.luau"
  ))()
end

ExodusUi:RegisterAsset("catalog", "rbxassetid://6031265976", { Recolorable = true })

local Window = ExodusUi:CreateWindow({
	Title = "Exodus",
	SubTitle = "Teste de componentes",
	Logo = "exodus.emblem",
	Animations = true,
	AutoScale = true,
})

local function log(id)
	return function(value) print("[ExodusUi]", id, "=", value) end
end

--------------------------------------------------------------------------------
-- Teste: todos os componentes
--------------------------------------------------------------------------------
local Teste = Window:AddTab({ Title = "Teste", Description = "Controles, seleções e ações", Icon = "exodus.home" })

local Controles -- declarado antes: o filtro da busca aponta para ele
local Busca = Teste:AddSection("Busca")
Busca:AddInput("Search", {
	Title = "Filtrar",
	Placeholder = "Digite para filtrar os componentes…",
	Callback = function(query) Controles:SetFilter(query) end,
})

Controles = Teste:AddSection("Controles com estado")
local parent = Controles:AddToggle("AutoFarm", {
	Title = "Auto Farm",
	Description = "Liga e desliga o farm automático.",
	Default = false,
	Callback = log("AutoFarm"),
})
local children = parent:AddChildren()
children:AddToggle("Nested", { Title = "Legit" })
children:AddNumber("Interval", { Title = "Intervalo", Min = 0, Max = 30 })
Controles:AddCheckbox("Enabled", { Title = "Habilitado", Default = true, Callback = log("Enabled") })
Controles:AddStepper("Amount", {
	Title = "Quantidade", Default = 4, Min = 0, Max = 20, Step = 2, Callback = log("Amount"),
})
Controles:AddSlider("WalkSpeed", {
	Title = "WalkSpeed", Default = 16, Min = 0, Max = 100, Step = 1,
	Suffix = " studs/s", Callback = log("WalkSpeed"),
})
Controles:AddInput("PlayerName", {
	Title = "Nome do jogador", Default = "", Placeholder = "Digite um nome…",
	Callback = log("PlayerName"),
})
Controles:AddNumber("Delay", {
	Title = "Delay", Default = 0.5, Min = 0, Max = 5, Step = 0.1, Callback = log("Delay"),
})
Controles:AddDropdown("Target", {
	Title = "Alvo", Values = { "Perto", "Longe", "Boss" }, Default = "Perto",
	Callback = log("Target"),
})
Controles:AddDropdown("Modes", {
	Title = "Modos (multi)", Values = { "Farm", "Grind", "Boss", "Evento" },
	Default = { "Farm" }, Multi = true, Callback = log("Modes"),
})
Controles:AddSegmented("Team", {
	Title = "Time", Values = { "Azul", "Vermelho", "Neutro" }, Default = "Neutro",
	Callback = log("Team"),
})
Controles:AddRate("Rating", { Title = "Avaliação", Default = 4, Max = 5, Callback = log("Rating") })
Controles:AddColorpicker("Tint", {
	Title = "Cor", Default = Color3.fromRGB(143, 113, 247), Transparency = 0,
	Callback = log("Tint"),
})
Controles:AddKeybind("Shortcut", {
	Title = "Atalho", Default = Enum.KeyCode.F, Mode = "Toggle",
	Callback = function(active) ExodusUi.Options.Status:SetValue(active and "ON" or "OFF") end,
})
Controles:AddReadout("Status", { Title = "Status", Default = "Pronto" })
Controles:AddProgressBar("Progress", { Title = "Progresso", Default = 70, Min = 0, Max = 100 })

local Visual = Teste:AddSection("Texto e informação")
Visual:AddLabel({ Text = "Isto é um Label — texto simples, sem estado." })
Visual:AddParagraph({
	Title = "Parágrafo",
	Content = "Isto é um Paragraph — título com um texto maior embaixo, para explicar alguma coisa.",
})
Visual:AddDisplay({ Title = "Versão", Content = ExodusUi.Version, Icon = "exodus.information" })
Visual:AddAlert({ Title = "Info", Content = "Isto é um Alert do tipo info.", Type = "info" })
Visual:AddAlert({ Title = "Aviso", Content = "Isto é um Alert do tipo warn.", Type = "warn" })
Visual:AddAlert({ Title = "Erro", Content = "Isto é um Alert do tipo error.", Type = "error" })
Visual:AddDivider()
Visual:AddButton({
	Title = "Mostrar Dialog",
	Description = "Abre um Dialog de exemplo.",
	Callback = function()
		Window:Dialog({
			Title = "Exodus",
			Content = "Isto é um Dialog. Os botões abaixo têm callback próprio.",
			Buttons = {
				{ Title = "OK", Callback = function() print("[ExodusUi] Dialog: OK") end },
				{ Title = "Cancelar", Callback = function() print("[ExodusUi] Dialog: Cancelar") end },
			},
		})
	end,
})
Visual:AddButton({
	Title = "Notificar",
	Description = "Dispara um Notify de exemplo.",
	Callback = function()
		ExodusUi:Notify({ Title = "Exodus", Content = "Isto é uma notificação.", Duration = 4 })
	end,
})

-- Linha lado a lado + grupo recolhível
local Linha = Teste:AddSection("Linha e grupo")
local row = Linha:AddRow()
row:AddToggle("RowA", { Title = "A", Default = true, Callback = log("RowA") })
row:AddToggle("RowB", { Title = "B", Default = false, Callback = log("RowB") })
local grupo = Teste:AddGroup({ Title = "Avançado (clique para recolher)", Collapsible = true, Collapsed = true })
grupo:AddSlider("Precision", { Title = "Precisão", Default = 50, Min = 0, Max = 100, Callback = log("Precision") })
grupo:AddParagraph({ Title = "Estado", Content = "Tudo que tem Id vive em ExodusUi.Options." })

-- Minis e ações do script
Linha:AddToggle("ShowMini", { Title = "Mostrar painel" })
Window:AddMini("Quick", {
  Title = "Habilitado", Shape = "panel", Bind = "Enabled", VisibleWhen = "ShowMini",
})
local pill = Window:AddMini("Pill", { Title = "Modo", Shape = "pill", Bind = "AutoFarm" })
pill:SetPosition(UDim2.fromOffset(16,130))
Linha:AddButton({Title = "Alternar pílula", Callback = function() pill:Toggle() end})
Window:AddFooterButton({
  Id = "defaults", Title = "Restaurar",
  Callback = function()
    Window:Dialog({
      Title = "Restaurar preferências",
      Content = "Restaurar a quantidade e a velocidade de teste?",
      Buttons = {
        { Title = "Restaurar", Callback = function()
          ExodusUi.Options.Amount:SetValue(4)
          ExodusUi.Options.WalkSpeed:SetValue(32)
          ExodusUi:Notify({ Channel = "toast", Content = "Preferências restauradas" })
        end },
        { Title = "Cancelar" },
      },
    })
  end,
})
Window:AddFooterButton({
	Id = "close", Title = "Fechar",
	Callback = function() Window:Destroy() end,
})

-- Acesso por Options (teste de leitura/escrita por script)
ExodusUi.Options.AutoFarm:OnChanged(function(value) print("[ExodusUi] Options.AutoFarm:", value) end)
ExodusUi.Options.WalkSpeed:SetValue(32)
print("[ExodusUi] WalkSpeed agora:", ExodusUi.Options.WalkSpeed:GetValue())

--------------------------------------------------------------------------------
-- Universal: página padrão do jogo
--------------------------------------------------------------------------------
local Universal = Window:AddTab({ Title = "Universal", Description = "Preferências gerais", Icon = "exodus.globe" })
local Uni = Universal:AddSection("Universal")
Uni:AddToggle("Fly", { Title = "Fly", Default = false, Callback = log("Fly") })
Uni:AddSlider("FlySpeed", { Title = "Fly Speed", Default = 50, Min = 0, Max = 200, Callback = log("FlySpeed") })
Uni:AddKeybind("FlyKey", { Title = "Tecla do Fly", Default = Enum.KeyCode.E, Mode = "Toggle" })
Uni:AddButton({
  Title = "Restaurar valores",
  Callback = function()
    ExodusUi.Options.Fly:SetValue(false)
    ExodusUi.Options.FlySpeed:SetValue(50)
    ExodusUi:Notify({ Channel = "toast", Content = "Valores restaurados" })
  end,
})

--------------------------------------------------------------------------------
-- Config: salvar e carregar
--------------------------------------------------------------------------------
local ConfigTab = Window:AddTab({ Title = "Config", Description = "Configurações e aparência", Icon = "exodus.settings" })
local Cfg = ConfigTab:AddSection("Config")
Cfg:AddButton({
	Title = "Salvar config",
	Description = "Salva os Values de Options em ExodusUi/teste.json.",
	Callback = function()
		ExodusUi:Notify({ Channel = "toast", Content = ExodusUi:SaveConfig("teste") and "Config salva" or "Gravação indisponível" })
	end,
})
Cfg:AddButton({
	Title = "Carregar config",
	Description = "Carrega ExodusUi/teste.json e aplica nos componentes.",
	Callback = function()
		ExodusUi:Notify({ Channel = "toast", Content = "Opções carregadas: " .. ExodusUi:LoadConfig("teste") })
	end,
})
Cfg:AddButton({
	Title = "Trocar tema",
	Description = "Cria e aplica um tema de exemplo (só visual).",
	Callback = function()
		ExodusUi:CreateTheme("Roxo", { Accent = Color3.fromRGB(180, 120, 255) })
		ExodusUi:SetTheme("Roxo")
		ExodusUi:Notify({Channel = "toast", Content = "Tema Roxo"})
	end,
})
Cfg:AddButton({
	Title = "Voltar ao tema Exodus",
	Callback = function() ExodusUi:SetTheme("Exodus") ExodusUi:Notify({Channel = "toast", Content = "Tema Exodus"}) end,
})

--------------------------------------------------------------------------------
-- Info: sobre a UI
--------------------------------------------------------------------------------
local Info = Window:AddTab({ Title = "Info", Description = "Sobre a ExodusUi", Icon = "exodus.information" })
local Sobre = Info:AddSection("Sobre")
Sobre:AddDisplay({ Title = "Catálogo", Content = "ExodusUi", Icon = "catalog" })
Sobre:AddDisplay({ Title = "Versão", Content = ExodusUi.Version, Icon = "exodus.information" })
Sobre:AddParagraph({
	Title = "ExodusUi",
	Content = "UI open source para Roblox. Um tema, poucos componentes, um jeito só de fazer cada coisa.",
})
Sobre:AddDivider()
Sobre:AddLabel({ Text = "Minimize (botão ou LeftControl) esconde a janela e mostra o botão de reabrir." })
Sobre:AddLabel({ Text = "A UI nunca roda duas vezes: executar o loadstring de novo destrói a instância anterior." })

ExodusUi:Notify({ Title = "Exodus", Content = "Script de teste carregado.", Duration = 4 })
