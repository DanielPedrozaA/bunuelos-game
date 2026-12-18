-- Guía del objetivo: una línea dorada desde el jugador hasta lo que tiene que
-- tocar ahora, y un "¡AQUÍ!" que rebota encima. El servidor decide el objetivo
-- con el ObjectValue "Objetivo" del jugador (Inicio.legacy.luau, Clientes.legacy.luau).
-- Cerca del objetivo la línea se esconde para no estorbar.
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

objetivo.Changed:Connect(armar)
jugador.CharacterAdded:Connect(function(personaje)
	personaje:WaitForChild("HumanoidRootPart", 10)
	armar()
end)
armar()

RunService.RenderStepped:Connect(function()
	if not cartel or not cartel.Adornee or not cartel.Adornee.Parent then return end
	local t = os.clock()
	cartel.StudsOffsetWorldSpace = Vector3.new(0, 4.5 + math.abs(math.sin(t * 4)) * 1.2, 0)
	if beam and a0 and a0.Parent then
		local lejos = (a0.WorldPosition - cartel.Adornee.Position).Magnitude
		beam.Enabled = lejos > CERCA
	end
end)
