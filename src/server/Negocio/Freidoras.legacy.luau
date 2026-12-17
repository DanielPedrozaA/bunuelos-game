-- Freidoras: el jugador las coloca en su lote y hacen buñuelos solas.
-- El servidor arma el modelo, valida dónde se pone y decide la producción.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAXIMO = 5           -- freidoras por jugador
local SEGUNDOS = 5         -- cada cuanto produce
local POR_FREIDORA = 1     -- bunuelos por freidora en cada ciclo

local ROJO = Color3.fromHex("A8432A")
local PIEDRA = Color3.fromHex("B9B2AA")
local ACERO = Color3.fromHex("C9CDD1")
local ALUMINIO = Color3.fromHex("9EA4AA")
local ACEITE = Color3.fromHex("E0A32E")
local MASA = Color3.fromHex("C9711F")
local NEGRO = Color3.fromHex("222222")

-- modelo low poly; el origen es el centro de la base y el frente mira a -Z
local function armarPlantilla()
	local modelo = Instance.new("Model")
	modelo.Name = "Freidora"

	local function pieza(nombre, tam, cf, color, forma, choca)
		local p = Instance.new("Part")
		p.Name = nombre
		if forma then p.Shape = forma end
		p.Size = tam
		p.CFrame = cf
		p.Color = color
		p.Material = Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = choca == true
		p.Parent = modelo
		return p
	end
	local V = Vector3.new
	local function en(x, y, z) return CFrame.new(x, y, z) end
	local ACOSTADO = CFrame.Angles(0, 0, math.rad(90)) -- cilindro parado

	local origen = pieza("Origen", V(0.2, 0.2, 0.2), en(0, 0, 0), ROJO)
	origen.Transparency = 1
	origen.CanQuery = false
	modelo.PrimaryPart = origen

	for _, x in { -1.6, 1.6 } do
		for _, z in { -1.3, 1.3 } do
			pieza("Pata", V(0.4, 0.5, 0.4), en(x, 0.25, z), ROJO)
		end
	end
	pieza("Cuerpo", V(3.8, 2.3, 3.2), en(0, 1.65, 0), ROJO, nil, true)
	-- vetas de piedra del frente
	for _, v in { { -0.9, 1.8, 35 }, { 0.3, 1.4, -25 }, { 1.2, 2.0, 55 } } do
		pieza("Veta", V(0.1, 1.3, 0.05),
			en(v[1], v[2], -1.62) * CFrame.Angles(0, 0, math.rad(v[3])), PIEDRA)
	end
	pieza("Franja", V(3.4, 0.2, 0.1), en(0, 1.25, -1.63), ACERO)
	pieza("Perilla", V(0.4, 0.6, 0.6), en(0, 0.9, -1.75) * CFrame.Angles(0, math.rad(90), 0),
		NEGRO, Enum.PartType.Cylinder)
	pieza("Tapa_mesa", V(4, 0.25, 3.4), en(0, 2.9, 0), ACERO, nil, true)

	pieza("Paila", V(0.4, 2.9, 2.9), en(0.35, 3.2, 0) * ACOSTADO, ALUMINIO, Enum.PartType.Cylinder)
	pieza("Aceite", V(0.1, 2.5, 2.5), en(0.35, 3.42, 0) * ACOSTADO, ACEITE, Enum.PartType.Cylinder)
	for _, v in { { -0.2, -0.4 }, { 0.85, -0.2 }, { 0.25, 0.6 } } do
		pieza("Bunuelo_frito", V(0.65, 0.65, 0.65), en(v[1], 3.5, v[2]), MASA, Enum.PartType.Ball)
	end

	-- bandeja alta a la izquierda, con sus soportes
	for _, z in { -0.9, 0.9 } do
		pieza("Soporte", V(0.25, 2, 0.25), en(-1.85, 3.9, z), ROJO)
	end
	pieza("Bandeja", V(1.8, 0.15, 2.4), en(-1.9, 4.9, 0), ACERO)
	for _, z in { -1.2, 1.2 } do
		pieza("Borde", V(1.8, 0.4, 0.12), en(-1.9, 5.1, z), ROJO)
	end
	for _, x in { -2.8, -1.0 } do
		pieza("Borde", V(0.12, 0.4, 2.4), en(x, 5.1, 0), ROJO)
	end
	for _, v in { { -2.3, -0.6 }, { -1.55, 0 }, { -2.2, 0.65 } } do
		pieza("Bunuelo_listo", V(0.7, 0.7, 0.7), en(v[1], 5.3, v[2]), MASA, Enum.PartType.Ball)
	end

	-- tapa recostada al lado derecho
	local tapa = en(2.2, 1.6, 0) * CFrame.Angles(0, 0, math.rad(8))
	pieza("Tapa", V(0.15, 2.8, 2.8), tapa, ACERO, Enum.PartType.Cylinder)
	pieza("Pomo", V(0.3, 0.4, 0.4), tapa * en(0.2, 0, 0), NEGRO, Enum.PartType.Cylinder)

	return modelo
end

local plantilla = armarPlantilla()
plantilla.Parent = ReplicatedStorage -- el cliente la usa para la vista previa

local colocar = Instance.new("RemoteEvent")
colocar.Name = "ColocarFreidora"
colocar.Parent = ReplicatedStorage

local function negocioDe(jugador)
	return workspace:FindFirstChild("Negocio_" .. jugador.UserId)
end

local function carpetaDe(negocio)
	local carpeta = negocio:FindFirstChild("Freidoras")
	if not carpeta then
		carpeta = Instance.new("Folder")
		carpeta.Name = "Freidoras"
		carpeta.Parent = negocio
	end
	return carpeta
end

-- el lote es el area que cubre el parqueadero del jugador
local function dentroDelLote(negocio, posicion)
	local lote = negocio:FindFirstChild("Parqueadero")
	if not lote then return false end
	local p = lote:GetPivot():PointToObjectSpace(posicion)
	return math.abs(p.X) <= lote.Size.X / 2 - 2 and math.abs(p.Z) <= lote.Size.Z / 2 - 2
end

-- superficies donde se puede apoyar una freidora: asfalto, piso del local y acera
local function suelos(negocio)
	local lista = {}
	for _, parte in negocio:GetDescendants() do
		if parte:IsA("BasePart") and (parte.Name:find("^Asfalto__") or parte.Name == "Piso__base"
			or parte.Name:find("^Anden__")) then
			table.insert(lista, parte)
		end
	end
	return lista
end

-- caja (fuera del workspace) con el espacio que ocupa una freidora
local espacio = Instance.new("Part")
espacio.Anchored = true
espacio.Size = Vector3.new(5, 5, 3.6)

local ultimo = {}

colocar.OnServerEvent:Connect(function(jugador, posicion, giro)
	if typeof(posicion) ~= "Vector3" or typeof(giro) ~= "number" then return end
	if posicion ~= posicion or giro ~= giro or math.abs(giro) > 360 then return end
	if os.clock() - (ultimo[jugador] or 0) < 0.5 then return end
	ultimo[jugador] = os.clock()

	local negocio = negocioDe(jugador)
	if not negocio or not dentroDelLote(negocio, posicion) then return end
	local carpeta = carpetaDe(negocio)
	if #carpeta:GetChildren() >= MAXIMO then return end

	local ignorar = {}
	for _, otro in Players:GetPlayers() do
		if otro.Character then table.insert(ignorar, otro.Character) end
	end
	-- solo cuenta el suelo permitido (asi no queda en el techo ni encima de una mesa)
	local rayo = RaycastParams.new()
	rayo.FilterType = Enum.RaycastFilterType.Include
	rayo.FilterDescendantsInstances = suelos(negocio)
	local suelo = workspace:Raycast(posicion + Vector3.new(0, 1, 0), Vector3.new(0, -4, 0), rayo)
	if not suelo or suelo.Normal.Y < 0.9 then return end

	local destino = CFrame.new(suelo.Position) * CFrame.Angles(0, math.rad(giro), 0)
	-- no encima de paredes, muebles, islas ni otra freidora; las lineas pintadas no estorban.
	-- GetPartsInPart usa la forma real: con cajas envolventes, mallas grandes como
	-- Oscuro__marcos (todos los marcos de ventana en una pieza) tapan el local entero
	local choques = OverlapParams.new()
	choques.FilterType = Enum.RaycastFilterType.Exclude
	choques.FilterDescendantsInstances = ignorar
	espacio.CFrame = destino * CFrame.new(0, 2.8, 0)
	for _, parte in workspace:GetPartsInPart(espacio, choques) do
		if parte.CanCollide or (parte:IsDescendantOf(negocio) and not parte.Name:find("^Linea__")) then
			return
		end
	end

	local freidora = plantilla:Clone()
	freidora:PivotTo(destino)
	local humo = Instance.new("ParticleEmitter")
	humo.Texture = "rbxasset://textures/particles/smoke_main.dds"
	humo.Rate = 3
	humo.Lifetime = NumberRange.new(1, 2)
	humo.Speed = NumberRange.new(1, 2)
	humo.Size = NumberSequence.new(0.6, 1.2)
	humo.Transparency = NumberSequence.new(0.6, 1)
	humo.EmissionDirection = Enum.NormalId.Right -- el cilindro esta acostado
	humo.Parent = freidora:FindFirstChild("Aceite")
	freidora.Parent = carpeta
	jugador:SetAttribute("Freidoras", #carpeta:GetChildren())
end)

Players.PlayerRemoving:Connect(function(jugador)
	ultimo[jugador] = nil
end)

while true do
	task.wait(SEGUNDOS)
	for _, jugador in Players:GetPlayers() do
		local negocio = negocioDe(jugador)
		local carpeta = negocio and negocio:FindFirstChild("Freidoras")
		local actuales = jugador:GetAttribute("Bunuelos")
		if carpeta and actuales and #carpeta:GetChildren() > 0 then
			jugador:SetAttribute("Bunuelos", actuales + #carpeta:GetChildren() * POR_FREIDORA)
		end
	end
end
