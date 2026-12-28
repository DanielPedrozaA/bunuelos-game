-- Guía del objetivo: una línea dorada desde el jugador hasta lo que tiene que
-- tocar ahora, y un "¡AQUÍ!" que rebota encima. El servidor decide el objetivo
-- con el ObjectValue "Objetivo" del jugador (Inicio.legacy.luau, Clientes.legacy.luau).
-- Cerca del objetivo la línea se esconde para no estorbar. Si el objetivo no se ve en la
-- pantalla, una flecha grande en el borde dice hacia qué lado girar.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local DORADO = Color3.fromHex("FFD36B")
local CERCA = 7 -- studs: desde aquí solo queda el "¡AQUÍ!"

local jugador = Players.LocalPlayer
local objetivo = jugador:WaitForChild("Objetivo", 60)
if not objetivo then return end

local actual = {} -- piezas de la guía que hay que limpiar

local function limpiar()
	for _, x in actual do x:Destroy() end
	table.clear(actual)
end

local function parteDe(valor)
	if not valor then return nil end
	if valor:IsA("BasePart") then return valor end
	if valor:IsA("Model") then
		return valor.PrimaryPart or valor:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local beam, cartel, a0
local function armar()
	limpiar()
	beam, cartel, a0 = nil, nil, nil
	local parte = parteDe(objetivo.Value)
	local personaje = jugador.Character
	local raiz = personaje and personaje:FindFirstChild("HumanoidRootPart")
	if not parte or not raiz then return end

	a0 = Instance.new("Attachment")
	a0.Name = "GuiaDesde"
	a0.Position = Vector3.new(0, -2.4, 0)
	a0.Parent = raiz
	table.insert(actual, a0)
	local a1 = Instance.new("Attachment")
	a1.Name = "GuiaHasta"
	a1.Parent = parte
	table.insert(actual, a1)

	beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Color = ColorSequence.new(DORADO)
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Transparency = NumberSequence.new(0.15, 0.45)
	beam.Width0, beam.Width1 = 0.7, 0.4
	beam.FaceCamera = true
	beam.Segments = 1
	beam.Parent = a0
	table.insert(actual, beam)

	cartel = Instance.new("BillboardGui")
	cartel.Name = "GuiaAqui"
	cartel.Adornee = parte
	cartel.Size = UDim2.fromOffset(130, 48)
	cartel.StudsOffsetWorldSpace = Vector3.new(0, 4.5, 0)
	cartel.AlwaysOnTop = true
	cartel.LightInfluence = 0
	local texto = Instance.new("TextLabel")
	texto.BackgroundTransparency = 1
	texto.Size = UDim2.fromScale(1, 1)
	texto.Font = Enum.Font.FredokaOne
	texto.TextScaled = true
	texto.TextColor3 = DORADO
	texto.Text = "¡AQUÍ!"
	local borde = Instance.new("UIStroke")
	borde.Color = Color3.fromHex("1E1512")
	borde.Thickness = 3
	borde.Parent = texto
	texto.Parent = cartel
	cartel.Parent = jugador:WaitForChild("PlayerGui")
	table.insert(actual, cartel)
end

-- flecha del borde: una sola, se reutiliza y solo cambia de lado
local flechaGui = Instance.new("ScreenGui")
flechaGui.Name = "GuiaFlecha"
flechaGui.ResetOnSpawn = false
flechaGui.Enabled = false
flechaGui.Parent = jugador:WaitForChild("PlayerGui")
local flecha = Instance.new("Frame")
flecha.AnchorPoint = Vector2.new(0.5, 0.5)
flecha.Size = UDim2.fromOffset(72, 72)
flecha.BackgroundColor3 = DORADO
flecha.Parent = flechaGui
local redonda = Instance.new("UICorner")
redonda.CornerRadius = UDim.new(1, 0)
redonda.Parent = flecha
local contorno = Instance.new("UIStroke")
contorno.Color = Color3.fromHex("1E1512")
contorno.Thickness = 4
contorno.Parent = flecha
for _, signo in { -1, 1 } do -- las dos rayas de la punta (mira a la derecha)
	local raya = Instance.new("Frame")
	raya.AnchorPoint = Vector2.new(0.5, 0.5)
	raya.Position = UDim2.new(0.5, 4, 0.5, signo * 9)
	raya.Size = UDim2.fromOffset(32, 11)
	raya.Rotation = -signo * 45
	raya.BackgroundColor3 = Color3.fromHex("3A2210")
	raya.BorderSizePixel = 0
	raya.Parent = flecha
	local punta = Instance.new("UICorner")
	punta.CornerRadius = UDim.new(1, 0)
	punta.Parent = raya
end

-- pantalla baja (celular): la flecha va más adentro y más abajo, para no tapar el turbo
-- ni el libro, ni meterse en el joystick o el salto
local function pantallaBaja()
	return workspace.CurrentCamera.ViewportSize.Y < 500
end

-- en celular los botones de colocar llegan hasta donde va la flecha: se esconde
local function colocando()
	local colocacion = flechaGui.Parent:FindFirstChild("Colocacion")
	local controles = colocacion and colocacion:FindFirstChild("Controles")
	return pantallaBaja() and controles ~= nil and controles.Visible
end

local function libroAbierto()
	local libro = flechaGui.Parent:FindFirstChild("Libro")
	local fondo = libro and libro:FindFirstChild("Fondo")
	return fondo ~= nil and fondo.Visible
end

-- nil si el objetivo se ve; si no, -1 = girar a la izquierda, 1 = a la derecha
local function ladoDe(posicion)
	local camara = workspace.CurrentCamera
	local _, seVe = camara:WorldToViewportPoint(posicion)
	if seVe then return nil end
	return camara.CFrame:PointToObjectSpace(posicion).X < 0 and -1 or 1
end

local lado = nil
local proximaRevision = 0

objetivo.Changed:Connect(armar)
jugador.CharacterAdded:Connect(function(personaje)
	personaje:WaitForChild("HumanoidRootPart", 10)
	armar()
end)
armar()

RunService.RenderStepped:Connect(function()
	if not cartel or not cartel.Adornee or not cartel.Adornee.Parent then
		flechaGui.Enabled = false
		return
	end
	local t = os.clock()
	if t >= proximaRevision then -- 10 veces por segundo alcanza
		proximaRevision = t + 0.1
		lado = not libroAbierto() and not colocando() and ladoDe(cartel.Adornee.Position) or nil
		flechaGui.Enabled = lado ~= nil
		if lado then flecha.Rotation = lado < 0 and 180 or 0 end
	end
	if lado then
		local salto = GuiService.ReducedMotionEnabled and 0 or math.abs(math.sin(t * 4)) * 12
		-- a media altura: lejos del pulgar que camina y del botón de saltar
		local margen, alto = 62, 0.42
		if pantallaBaja() then
			margen, alto = lado < 0 and 150 or 216, 0.6 -- pasa el libro (izq.) o el turbo (der.)
		end
		flecha.Position = UDim2.new(lado < 0 and 0 or 1, -lado * (margen - salto), alto, 0)
	end
	cartel.StudsOffsetWorldSpace = Vector3.new(0, 4.5 + math.abs(math.sin(t * 4)) * 1.2, 0)
	if beam and a0 and a0.Parent then
		local lejos = (a0.WorldPosition - cartel.Adornee.Position).Magnitude
		beam.Enabled = lejos > CERCA
	end
end)
