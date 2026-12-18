-- Avisos grandes en el centro que manda el servidor (robos, bóveda, multas),
-- y botones que solo son para uno: el dueño no ve "Robar" en su propia vitrina,
-- y los demás no ven el botón de la bóveda ajena.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer

local gui = Instance.new("ScreenGui")
gui.Name = "Avisos"
gui.ResetOnSpawn = false
gui.Parent = jugador:WaitForChild("PlayerGui")

local etiqueta = Instance.new("TextLabel")
etiqueta.AnchorPoint = Vector2.new(0.5, 0.5)
etiqueta.Position = UDim2.fromScale(0.5, 0.3)
etiqueta.Size = UDim2.new(0.8, 0, 0, 56)
etiqueta.BackgroundTransparency = 1
etiqueta.Font = Enum.Font.FredokaOne
etiqueta.TextScaled = true
etiqueta.TextColor3 = Color3.new(1, 1, 1)
etiqueta.Visible = false
etiqueta.Parent = gui
local borde = Instance.new("UIStroke")
borde.Thickness = 4
borde.Color = Color3.fromHex("1E1512")
borde.Parent = etiqueta
local escala = Instance.new("UIScale")
escala.Parent = etiqueta

local turno = 0
ReplicatedStorage:WaitForChild("Aviso").OnClientEvent:Connect(function(texto, color)
	if typeof(texto) ~= "string" then return end
	turno += 1
	local mio = turno
	etiqueta.Text = texto
	etiqueta.TextColor3 = typeof(color) == "string" and Color3.fromHex(color) or Color3.new(1, 1, 1)
	etiqueta.Visible = true
	escala.Scale = 1.3
	TweenService:Create(escala, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(3, function()
		if turno == mio then etiqueta.Visible = false end
	end)
end)

-- esconder localmente los botones que no son para mí
local function revisar(boton)
	if not boton:IsA("ProximityPrompt") then return end
	local noPara = boton:GetAttribute("NoParaDueno")
	local solo = boton:GetAttribute("SoloDueno")
	if noPara == jugador.UserId or (solo and solo ~= jugador.UserId) then
		boton.Enabled = false
		boton:GetPropertyChangedSignal("Enabled"):Connect(function()
			if boton.Enabled then boton.Enabled = false end
		end)
	end
end
for _, d in workspace:GetDescendants() do revisar(d) end
workspace.DescendantAdded:Connect(function(d)
	if d:IsA("ProximityPrompt") then task.defer(revisar, d) end
end)
