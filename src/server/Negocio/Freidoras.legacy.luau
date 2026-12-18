-- Freidoras: el jugador las coloca en su lote y hacen buñuelos solas.
-- También se puede freír a mano tocando una freidora ("Freír").
-- El servidor arma el modelo, valida dónde se pone, cobra y decide la producción.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local MAXIMO = 5           -- freidoras por jugador
local SEGUNDOS = 5         -- cada cuanto produce
local POR_FREIDORA = 1     -- bunuelos por freidora en cada ciclo
local POR_TOQUE = 1        -- bunuelos al freír a mano
local PRIMERA_FRITURA = 6  -- la primera vez sale una tanda grande (momento "wow")
local ESPERA_TOQUE = 0.35  -- segundos entre frituras a mano
-- precio de la freidora numero N; la primera la regala el tutorial (Inicio)
local COSTOS = { 0, 50, 250, 1000, 5000 }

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
		p.CastShadow = tam.Magnitude > 3 -- solo las piezas grandes hacen sombra (más liviano en celular)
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

-- el aceite turbo (regalo del tutorial) duplica lo que se frie mientras dure
local function multiplicador(jugador)
	local hasta = jugador:GetAttribute("TurboHasta")
	return (typeof(hasta) == "number" and hasta > os.time()) and 2 or 1
end

local function actualizarCosto(jugador, carpeta)
	local n = #carpeta:GetChildren()
	jugador:SetAttribute("Freidoras", n)
	jugador:SetAttribute("CostoFreidora", COSTOS[n + 1]) -- nil cuando ya tiene el maximo
end

-- buñuelos que saltan de la paila al freír a mano
local function saltarBunuelos(freidora, cantidad)
	local aceite = freidora:FindFirstChild("Aceite")
	if not aceite then return end
	for _ = 1, math.min(cantidad, 6) do
		local b = Instance.new("Part")
		b.Shape = Enum.PartType.Ball
		b.Size = Vector3.new(0.7, 0.7, 0.7)
		b.Color = MASA
		b.Material = Enum.Material.SmoothPlastic
		b.CanCollide = false
		b.CanQuery = false
		b.CanTouch = false
		b.CFrame = aceite.CFrame * CFrame.new(0.4, 0, 0)
		b.Parent = freidora
		b.AssemblyLinearVelocity = Vector3.new(math.random(-6, 6), math.random(22, 30), math.random(-6, 6))
		task.delay(1.1, b.Destroy, b)
	end
	local chispas = aceite:FindFirstChild("Chispas")
	if chispas then chispas:Emit(cantidad >= PRIMERA_FRITURA and 40 or 8) end
end

local ultimoToque = {}

local function freirAMano(jugador, freidora)
	local negocio = freidora.Parent and freidora.Parent.Parent -- Negocio_<id>/Freidoras/Freidora
	if not negocio or negocio.Name ~= "Negocio_" .. jugador.UserId then return end -- solo el dueño
	if os.clock() - (ultimoToque[jugador] or 0) < ESPERA_TOQUE then return end
	ultimoToque[jugador] = os.clock()
	local actuales = jugador:GetAttribute("Bunuelos")
	if typeof(actuales) ~= "number" then return end

	local cantidad = POR_TOQUE
	if not jugador:GetAttribute("YaFrio") then
		cantidad = PRIMERA_FRITURA
	end
	cantidad *= multiplicador(jugador)
	jugador:SetAttribute("Bunuelos", actuales + cantidad)
	jugador:SetAttribute("YaFrio", true) -- Inicio y Clientes escuchan este atributo
	saltarBunuelos(freidora, cantidad)
end

-- arma una freidora en "destino" dentro de la carpeta del negocio, sin validar ni cobrar
local function ponerFreidora(jugador, carpeta, destino)
	local freidora = plantilla:Clone()
	freidora:PivotTo(destino)
	local aceite = freidora:FindFirstChild("Aceite")
	local humo = Instance.new("ParticleEmitter")
	humo.Texture = "rbxasset://textures/particles/smoke_main.dds"
	humo.Rate = 3
	humo.Lifetime = NumberRange.new(1, 2)
	humo.Speed = NumberRange.new(1, 2)
	humo.Size = NumberSequence.new(0.6, 1.2)
	humo.Transparency = NumberSequence.new(0.6, 1)
	humo.EmissionDirection = Enum.NormalId.Right -- el cilindro esta acostado
	humo.Parent = aceite
	local chispas = Instance.new("ParticleEmitter")
	chispas.Name = "Chispas"
	chispas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispas.Color = ColorSequence.new(Color3.fromHex("FFD36B"))
	chispas.Rate = 0
	chispas.Lifetime = NumberRange.new(0.4, 0.8)
	chispas.Speed = NumberRange.new(8, 14)
	chispas.SpreadAngle = Vector2.new(40, 40)
	chispas.Size = NumberSequence.new(0.5, 0)
	chispas.EmissionDirection = Enum.NormalId.Right
	chispas.Parent = aceite

	-- tocar la freidora la pone a freír (sirve igual en PC, celular y consola)
	local boton = Instance.new("ProximityPrompt")
	boton.Name = "Freir"
	boton.ActionText = "Freír"
	boton.ObjectText = "Freidora"
	boton.HoldDuration = 0
	boton.MaxActivationDistance = 14
	boton.RequiresLineOfSight = false
	boton.Parent = freidora:FindFirstChild("Cuerpo") or freidora.PrimaryPart
	boton.Triggered:Connect(function(quien)
		freirAMano(quien, freidora)
	end)

	freidora.Parent = carpeta
	actualizarCosto(jugador, carpeta)
	return freidora
end

-- la freidora gratis del tutorial, en la acera al lado de donde aparece el jugador.
-- La usa Inicio.legacy.luau; devuelve la freidora.
local inicial = Instance.new("BindableFunction")
inicial.Name = "FreidoraInicial"
inicial.Parent = ServerStorage
inicial.OnInvoke = function(jugador)
	local negocio = negocioDe(jugador)
	if not negocio then return nil end
	local carpeta = carpetaDe(negocio)
	if #carpeta:GetChildren() > 0 then return carpeta:GetChildren()[1] end
	local acera = negocio:FindFirstChild("Anden__acera", true)
	if not acera then return nil end
	-- a lo largo de la acera, a unos pasos del punto donde aparece el jugador
	local eje = acera.Size.X >= acera.Size.Z and acera.CFrame.RightVector or acera.CFrame.LookVector
	local largo = math.max(acera.Size.X, acera.Size.Z)
	local paso = math.max(3, math.min(8, largo / 2 - 3))
	local pos = acera.Position + eje * paso + Vector3.new(0, acera.Size.Y / 2, 0)
	local hacia = Vector3.new(acera.Position.X, pos.Y, acera.Position.Z) -- el frente mira al jugador
	return ponerFreidora(jugador, carpeta, CFrame.lookAt(pos, hacia))
end


-- celebración al comprar una freidora: que se sienta como abrir un regalo.
-- Aparece con rebote, explota en chispas doradas y confeti, brilla y muestra qué ganó.
-- Todo es visual (sin depender del sonido) y lo ven también los demás jugadores.
local CONFETI = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromHex("FF5A5A")),
	ColorSequenceKeypoint.new(0.25, Color3.fromHex("FFD36B")),
	ColorSequenceKeypoint.new(0.5, Color3.fromHex("5AD17A")),
	ColorSequenceKeypoint.new(0.75, Color3.fromHex("5AB4FF")),
	ColorSequenceKeypoint.new(1, Color3.fromHex("C77DFF")),
})

local function letrero(adornee, texto, color, alto, tam)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(tam.X, tam.Y)
	b.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	b.LightInfluence = 0
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = texto
	l.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Color = Color3.fromHex("1E1512")
	borde.Thickness = 3
	borde.Parent = l
	local escala = Instance.new("UIScale")
	escala.Scale = 0.2
	escala.Parent = l
	b.Parent = adornee
	TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	-- sube despacio y se desvanece
	task.delay(1.6, function()
		local info = TweenInfo.new(1.2)
		TweenService:Create(b, info, { StudsOffsetWorldSpace = Vector3.new(0, alto + 3, 0) }):Play()
		TweenService:Create(l, info, { TextTransparency = 1 }):Play()
		TweenService:Create(borde, info, { Transparency = 1 }):Play()
	end)
	Debris:AddItem(b, 3)
end

local function celebrar(freidora, numero)
	local centro = Instance.new("Part")
	centro.Name = "Celebracion"
	centro.Anchored = true
	centro.CanCollide = false
	centro.CanQuery = false
	centro.CanTouch = false
	centro.Transparency = 1
	centro.Size = Vector3.new(1, 1, 1)
	centro.CFrame = freidora:GetPivot() * CFrame.new(0, 3, 0)
	centro.Parent = workspace -- fuera de la carpeta: allí cada hijo cuenta como freidora

	-- 1. aparece chiquita y rebota hasta su tamaño
	local tam = Instance.new("NumberValue")
	tam.Value = 0.15
	freidora:ScaleTo(tam.Value)
	tam.Changed:Connect(function(v)
		if freidora.Parent then freidora:ScaleTo(math.max(v, 0.05)) end
	end)
	local crecer = TweenService:Create(tam, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = 1 })
	crecer.Completed:Connect(function() tam:Destroy() freidora:ScaleTo(1) end)
	crecer:Play()

	-- 2. chispas doradas y confeti
	local chispas = Instance.new("ParticleEmitter")
	chispas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispas.Color = ColorSequence.new(Color3.fromHex("FFD36B"))
	chispas.LightEmission = 1
	chispas.Rate = 0
	chispas.Lifetime = NumberRange.new(0.6, 1.2)
	chispas.Speed = NumberRange.new(14, 26)
	chispas.SpreadAngle = Vector2.new(180, 180)
	chispas.Size = NumberSequence.new(1.2, 0)
	chispas.Parent = centro
	local confeti = Instance.new("ParticleEmitter")
	confeti.Color = CONFETI
	confeti.Rate = 0
	confeti.Lifetime = NumberRange.new(1.5, 2.5)
	confeti.Speed = NumberRange.new(18, 28)
	confeti.SpreadAngle = Vector2.new(35, 35)
	confeti.EmissionDirection = Enum.NormalId.Top
	confeti.Acceleration = Vector3.new(0, -30, 0)
	confeti.Drag = 1.5
	confeti.Rotation = NumberRange.new(0, 360)
	confeti.RotSpeed = NumberRange.new(-300, 300)
	confeti.Size = NumberSequence.new(0.45)
	confeti.Shape = Enum.ParticleEmitterShape.Box
	confeti.Parent = centro
	chispas:Emit(60)
	confeti:Emit(80)

	-- 3. destello de luz y brillo que se apaga
	local luz = Instance.new("PointLight")
	luz.Color = Color3.fromHex("FFD36B")
	luz.Range = 18
	luz.Brightness = 6
	luz.Parent = centro
	TweenService:Create(luz, TweenInfo.new(1.5), { Brightness = 0 }):Play()
	local brillo = Instance.new("Highlight")
	brillo.FillColor = Color3.fromHex("FFD36B")
	brillo.FillTransparency = 0.2
	brillo.OutlineColor = Color3.new(1, 1, 1)
	brillo.Parent = freidora
	TweenService:Create(brillo, TweenInfo.new(1.8), { FillTransparency = 1, OutlineTransparency = 1 }):Play()
	Debris:AddItem(brillo, 2)

	-- 4. qué ganó, en grande y corto
	letrero(centro, `¡FREIDORA {numero}!`, Color3.fromHex("FFD36B"), 5, Vector2.new(260, 60))
	task.delay(0.35, letrero, centro, `+{POR_FREIDORA} buñuelo cada {SEGUNDOS} s`, Color3.new(1, 1, 1), 3, Vector2.new(240, 36))

	Debris:AddItem(centro, 3.5)
end

local ultimo = {}

colocar.OnServerEvent:Connect(function(jugador, posicion, giro)
	if typeof(posicion) ~= "Vector3" or typeof(giro) ~= "number" then return end
	if posicion ~= posicion or giro ~= giro or math.abs(giro) > 360 then return end
	if os.clock() - (ultimo[jugador] or 0) < 0.5 then return end
	ultimo[jugador] = os.clock()

	local negocio = negocioDe(jugador)
	if not negocio or not dentroDelLote(negocio, posicion) then return end
	local carpeta = carpetaDe(negocio)
	local n = #carpeta:GetChildren()
	if n >= MAXIMO then return end
	local costo = COSTOS[n + 1] or math.huge
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo then return end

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

	jugador:SetAttribute("Plata", plata - costo)
	local freidora = ponerFreidora(jugador, carpeta, destino)
	celebrar(freidora, n + 1)
end)

Players.PlayerRemoving:Connect(function(jugador)
	ultimo[jugador] = nil
	ultimoToque[jugador] = nil
end)

while true do
	task.wait(SEGUNDOS)
	for _, jugador in Players:GetPlayers() do
		local negocio = negocioDe(jugador)
		local carpeta = negocio and negocio:FindFirstChild("Freidoras")
		local actuales = jugador:GetAttribute("Bunuelos")
		if carpeta and actuales and #carpeta:GetChildren() > 0 then
			local hechos = #carpeta:GetChildren() * POR_FREIDORA * multiplicador(jugador)
			jugador:SetAttribute("Bunuelos", actuales + hechos)
		end
	end
end
