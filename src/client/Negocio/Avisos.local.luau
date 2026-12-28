-- Avisos grandes en el centro que manda el servidor (robos, bóveda, multas),
-- y botones que solo son para uno: el dueño no ve "Robar" en su propia vitrina,
-- y los demás no ven el botón de la bóveda ajena.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local jugador = Players.LocalPlayer

local URGENTE = "FF5A5A" -- te roban o te atraparon: sale de una, aunque haya otro aviso
local MAXIMO_COLA = 3

local gui = Instance.new("ScreenGui")
gui.Name = "Avisos"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30 -- encima del libro: un robo se tiene que ver siempre
gui.Parent = jugador:WaitForChild("PlayerGui")

-- tarjeta crema justo debajo de la barra de freír (FreirBarra), para no taparla
local etiqueta = Instance.new("TextLabel")
etiqueta.AnchorPoint = Vector2.new(0.5, 0)
etiqueta.Position = UDim2.new(0.5, 0, 0.32, 50)
etiqueta.BackgroundColor3 = Color3.fromHex("FFF6E0")
etiqueta.Font = Enum.Font.FredokaOne
etiqueta.TextScaled = true
etiqueta.TextColor3 = Color3.fromHex("3A2210")
etiqueta.Visible = false
etiqueta.Parent = gui
local esquina = Instance.new("UICorner")
esquina.CornerRadius = UDim.new(0, 18)
esquina.Parent = etiqueta
local margen = Instance.new("UIPadding")
margen.PaddingLeft, margen.PaddingRight = UDim.new(0, 18), UDim.new(0, 18)
margen.PaddingTop, margen.PaddingBottom = UDim.new(0, 10), UDim.new(0, 10)
margen.Parent = etiqueta
local borde = Instance.new("UIStroke") -- el color dice qué pasó: rojo malo, verde bueno, dorado premio
borde.Thickness = 5
borde.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
borde.Parent = etiqueta
local escala = Instance.new("UIScale")
escala.Parent = etiqueta

-- los avisos hacen fila en vez de borrarse unos a otros
local cola = {}
local mostrando = false
local cortar = false
local actual = nil -- el que se ve ahora

local function libroAbierto()
	local libro = gui.Parent:FindFirstChild("Libro")
	local fondo = libro and libro:FindFirstChild("Fondo")
	return fondo ~= nil and fondo.Visible
end

local function mostrar(a)
	actual = a
	local letras = utf8.len(a.texto) or #a.texto
	local ancho = math.min(gui.AbsoluteSize.X * 0.84, 60 + letras * 14)
	etiqueta.Size = UDim2.fromOffset(ancho, 54)
	etiqueta.Text = a.texto
	borde.Color = Color3.fromHex(a.color)
	etiqueta.Visible = true
	escala.Scale = 1
	if not GuiService.ReducedMotionEnabled then
		escala.Scale = 0.7
		TweenService:Create(escala, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
	local _, palabras = a.texto:gsub("%S+", "")
	local hasta = os.clock() + math.clamp(1 + palabras * 0.3, 2, 4)
	while os.clock() < hasta and not cortar do task.wait(0.05) end
	-- si un robo lo cortó, vuelve a salir después del robo
	if cortar and not a.urgente then table.insert(cola, math.min(2, #cola + 1), a) end
	cortar = false
	actual = nil
end

local function avanzar()
	if mostrando then return end
	mostrando = true
	while #cola > 0 do
		if cola[1].urgente or not libroAbierto() then
			mostrar(table.remove(cola, 1))
		else
			etiqueta.Visible = false -- con el libro abierto, lo que no es urgente espera
			task.wait(0.2)
		end
	end
	etiqueta.Visible = false
	mostrando = false
end

ReplicatedStorage:WaitForChild("Aviso").OnClientEvent:Connect(function(texto, color)
	if typeof(texto) ~= "string" then return end
	color = typeof(color) == "string" and color or "FFD36B"
	if actual and actual.texto == texto then return end
	for _, a in cola do
		if a.texto == texto then return end
	end
	local urgente = color == URGENTE
	table.insert(cola, urgente and 1 or #cola + 1, { texto = texto, color = color, urgente = urgente })
	if #cola > MAXIMO_COLA then table.remove(cola) end
	if urgente and mostrando and etiqueta.Visible then cortar = true end
	task.spawn(avanzar)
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
