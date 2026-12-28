-- Freidoras: el jugador las pone donde quiera en su negocio (colocación libre), las
-- mueve y las guarda en su inventario (la bodega del libro). Cada nivel es una máquina
-- distinta que se compra aparte en el libro: ninguna se mejora en el lugar.
-- Cada freidora PUESTA es un generador: produce sola buñuelos por segundo
-- (Balance.Freidora.ProduccionPorSegundo). Las guardadas no producen. No se fríe a mano.
-- Los modelos de cada nivel están en ModelosFreidora.luau.
-- El servidor valida dónde se pone (dueño, inventario, piso, distancia, apoyo, choques, frecuencia),
-- arma el modelo, cobra y decide la producción. El cliente solo dibuja el fantasma.
--
-- Atributos del jugador (los escribe este script):
--   InvFreidoras ("n1,n2,n3,n4,n5": guardadas por nivel), Freidoras (puestas),
--   SiguienteFreidora (nivel que sigue por conocer) y CostoFreidora (su precio),
--   NivelMax, SumaNiveles, NivelesFreidoras (las puestas), YaFrio,
--   FreidorasTotales (puestas + guardadas), NivelMaxTotal (también las guardadas),
--   VecesPuesta (Objetivos), MultProduccion (turbo y etapa; numerito del cliente),
--   InvPrueba (solo Studio: cuántas del inventario son de prueba y no se guardan)
-- Atributos de cada freidora puesta: Nivel, Puesto (id único, ya no es un lugar), PorSegundo
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local F = Balance.Freidora
local MAXIMO = F.Maximo -- freidoras puestas a la vez
local TICK = F.TickSegundos -- cada cuanto se suma la producción
local Modelos = require(script.Parent:WaitForChild("ModelosFreidora"))
local moduloColision = script.Parent:WaitForChild("ColisionFreidora")
local Colision = require(moduloColision)
moduloColision:Clone().Parent = ReplicatedStorage -- el fantasma usa la misma regla
local NIVELES = Modelos.MAXIMO
-- buñuelos por segundo de cada nivel (puede tener decimales: se acumulan)
local PRODUCCION = F.ProduccionPorSegundo
-- precio de una freidora de cada nivel; la primera la regala el tutorial (Inicio). Ver docs/progreso.md
local PRECIOS = F.Precios
local ESCALA = F.Escala
local ESPERA_PONER = F.EsperaPoner
local REDUCCION = F.ReduccionCaja
local MAX_RESTAURAR = 200 -- tope de freidoras que se leen de un guardado (por si viene dañado)
local MAX_INVENTARIO = 9999

-- Catálogo para el libro (Libro.local.luau) y para el fantasma de colocar: el cliente
-- lee de aquí el nombre, la producción y el modelo de cada nivel, y la escala.
-- "Segundos" es 1 y "Produccion" es por segundo, así produccion / Segundos da buñuelos por segundo.
local catalogo = Instance.new("Folder")
catalogo.Name = "CatalogoFreidoras"
catalogo:SetAttribute("Maximo", MAXIMO)
catalogo:SetAttribute("Segundos", 1)
catalogo:SetAttribute("Escala", ESCALA)
catalogo:SetAttribute("Reduccion", REDUCCION) -- caja de colisión del cliente
for nivel, nombre in Modelos.NOMBRES do
	local modelo = Modelos.armar(nivel)
	modelo.Name = tostring(nivel)
	modelo:SetAttribute("Nombre", nombre)
	modelo:SetAttribute("Produccion", PRODUCCION[nivel] or 0)
	modelo:SetAttribute("PorSegundo", PRODUCCION[nivel] or 0)
	modelo:SetAttribute("Precio", PRECIOS[nivel])
	modelo.Parent = catalogo
end
catalogo.Parent = ReplicatedStorage

local function crearRemoto(nombre)
	local r = Instance.new("RemoteEvent")
	r.Name = nombre
	r.Parent = ReplicatedStorage
	return r
end
local comprar = crearRemoto("ComprarFreidora") -- cliente -> servidor: (nivel); la suma al inventario
local guardarPedido = crearRemoto("GuardarFreidora") -- el libro pide guardar una puesta: (posición en NivelesFreidoras)
local poner = crearRemoto("PonerFreidora") -- cliente -> servidor: (nivel, cf)
local aviso = crearRemoto("AvisoFreidora") -- servidor -> cliente: (texto)
local iniciarMover = crearRemoto("IniciarMover") -- servidor -> cliente: (nivel)

-- Lugares del negocio viejo (puestos fijos de la cocina). Ya no mandan: solo sirven para
-- leer guardados viejos (que traen "p") y como primeros lugares donde buscar un hueco libre.
-- Posiciones relativas a Piso__base: x a lo largo de la cocina, z hacia la pared del fondo.
local PUESTOS_VIEJOS = { -1, -8, 6, -15, 13 }
local Z_COCINA = 11.4

-- estado por jugador (todo en memoria; los atributos son solo el reflejo para el cliente)
local estado = {}
local function estadoNuevo()
	return {
		inv = table.create(NIVELES, 0), -- guardadas por nivel
		prueba = table.create(NIVELES, 0), -- cuántas de esas son de prueba (solo Studio)
		vecesPuesta = 0,
		mejorPuesta = 1, -- el nivel más alto que ya puso (la primera de cada nivel se celebra)
		acum = 0, -- buñuelos fraccionarios que aún no se suman
		siguientePuesto = 1,
		ultimoPoner = 0,
		ultimaAccion = 0,
		listo = false, -- ya se restauró el guardado
	}
end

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

local function pisoDe(negocio)
	local piso = negocio:FindFirstChild("Piso__base", true)
	return piso and piso:IsA("BasePart") and piso or nil
end

-- el aceite turbo (regalo del tutorial) duplica lo que se produce mientras dure
local function multiplicador(jugador)
	local hasta = jugador:GetAttribute("TurboHasta")
	return (typeof(hasta) == "number" and hasta > os.time()) and Balance.Inicio.TurboMult or 1
end

local function sumaInventario(st)
	local t = 0
	for _, n in st.inv do t += n end
	return t
end

local function escribirInventario(jugador, st)
	jugador:SetAttribute("InvFreidoras", table.concat(st.inv, ","))
	jugador:SetAttribute("InvPrueba", table.concat(st.prueba, ","))
end

local function ordenadas(carpeta)
	-- las freidoras puestas, por id de Puesto (el orden de NivelesFreidoras)
	local lista = {}
	for _, f in carpeta:GetChildren() do
		if f:IsA("Model") then table.insert(lista, f) end
	end
	table.sort(lista, function(a, b)
		return (a:GetAttribute("Puesto") or 0) < (b:GetAttribute("Puesto") or 0)
	end)
	return lista
end

-- puestas + guardadas, sin las de prueba de Studio
local function totalCompradas(st, carpeta)
	local t = sumaInventario(st)
	for _, n in st.prueba do t -= n end
	for _, f in carpeta:GetChildren() do
		if f:IsA("Model") and not f:GetAttribute("DePrueba") then t += 1 end
	end
	return t
end

-- recalcula los atributos que leen Libro, Inicio, Objetivos y Clientes
local function actualizarContadores(jugador, carpeta)
	local st = estado[jugador]
	local lista = ordenadas(carpeta)
	local n = #lista
	jugador:SetAttribute("Freidoras", n) -- puestas
	jugador:SetAttribute("FreidorasTotales", st and totalCompradas(st, carpeta) or n) -- Sonidos
	local maximo, suma = 0, 0
	local niveles = {}
	for _, f in lista do
		local nivel = f:GetAttribute("Nivel") or 1
		maximo = math.max(maximo, nivel)
		suma += nivel
		table.insert(niveles, nivel)
	end
	jugador:SetAttribute("NivelMax", maximo) -- lo escucha Inicio (paso: comprar y poner la segunda)
	local maximoTotal = maximo -- no baja al mover o guardar: Sonidos no repite
	if st then
		for nivel, cantidad in st.inv do
			if cantidad > 0 then maximoTotal = math.max(maximoTotal, nivel) end
		end
	end
	jugador:SetAttribute("NivelMaxTotal", maximoTotal)
	jugador:SetAttribute("SumaNiveles", suma) -- Clientes: más cocina, clientes con más hambre
	-- la siguiente por conocer: una más que la mejor que tiene, puesta o guardada
	local siguiente = maximoTotal < NIVELES and maximoTotal + 1 or nil
	jugador:SetAttribute("SiguienteFreidora", siguiente)
	jugador:SetAttribute("CostoFreidora", siguiente and PRECIOS[siguiente]) -- la meta que muestra el cliente
	-- nivel de cada freidora puesta, por orden de Puesto ("2,1,0,0,0"; rellena con 0 hasta
	-- el máximo): lo lee el libro, y GuardarFreidora recibe la posición en esta lista
	while #niveles < MAXIMO do table.insert(niveles, 0) end
	jugador:SetAttribute("NivelesFreidoras", table.concat(niveles, ","))
end

-- Caja de colisión de cada nivel: el bounding box del modelo a escala ESCALA. La regla
-- de choque está en ColisionFreidora.luau (la misma que usa el cliente).
local cajas = {}
local function cajaDe(nivel)
	local c = cajas[nivel]
	if c then return c end
	local m = Modelos.armar(nivel)
	m:ScaleTo(ESCALA)
	m:PivotTo(CFrame.identity)
	c = Colision.medirCaja(m, REDUCCION)
	m:Destroy()
	cajas[nivel] = c
	return c
end

local function espacioLibre(negocio, nivel, cframe, ignorar, conPersonas)
	local piso = pisoDe(negocio)
	return piso ~= nil and not Colision.choca(negocio, piso, cajaDe(nivel), cframe, cajaDe, ignorar, conPersonas)
end

-- ¿el punto (x, z en coordenadas del piso) cae dentro del piso?
local function dentroDelPiso(piso, x, z)
	return math.abs(x) <= piso.Size.X / 2 and math.abs(z) <= piso.Size.Z / 2
end

-- pivote en (x, z) locales a "alto" studs sobre el piso, con giro "yaw" (radianes, alrededor de Y)
local function pivoteEn(piso, x, z, yaw, alto)
	return piso.CFrame * CFrame.new(x, piso.Size.Y / 2 + (alto or 0), z) * CFrame.Angles(0, yaw, 0)
end

-- busca un lugar libre para una freidora: primero los puestos viejos de la cocina y luego
-- filas hacia el fondo y el frente. Devuelve el pivote o nil.
local function buscarLibre(negocio, nivel)
	local piso = pisoDe(negocio)
	if not piso then return nil end
	local xs = { table.unpack(PUESTOS_VIEJOS) }
	for x = -22, 22, 1 do table.insert(xs, x) end
	for _, z in { Z_COCINA, 11, 10.5, 12, 7, 2.5, -2, -6.5, -11 } do
		for _, x in xs do
			if dentroDelPiso(piso, x, z) then
				local cf = pivoteEn(piso, x, z, 0)
				if espacioLibre(negocio, nivel, cf, nil, true) then return cf end
			end
		end
	end
	return nil
end

-- arma una freidora en "destino" dentro de la carpeta del negocio, sin validar ni cobrar.
-- "puesto" es el id único (si falta, se asigna el siguiente).
local function construir(jugador, carpeta, destino, nivel, puesto, dePrueba)
	nivel = math.clamp(math.floor(nivel or 1), 1, NIVELES)
	local st = estado[jugador]
	if not puesto then
		puesto = st and st.siguientePuesto or 1
	end
	if st then st.siguientePuesto = math.max(st.siguientePuesto, puesto + 1) end
	local freidora = Modelos.armar(nivel)
	freidora:ScaleTo(ESCALA)
	freidora:PivotTo(destino)
	freidora:SetAttribute("Puesto", puesto)
	freidora:SetAttribute("PorSegundo", PRODUCCION[nivel] or 0) -- el cliente lo usa para el "+X"
	freidora:SetAttribute("DePrueba", dePrueba or nil) -- solo Studio: no se guarda
	local aceite = freidora:FindFirstChild("Aceite")
	if aceite then
		-- chispas de un solo golpe: las dispara el cliente (Emit en el servidor no se replica)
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
	end

	local cuerpo = freidora:FindFirstChild("Cuerpo") or freidora.PrimaryPart

	-- mover: la guarda y el cliente entra al modo fantasma (IniciarMover)
	local mover = Instance.new("ProximityPrompt")
	mover.Name = "Mover"
	mover.ActionText = "Mover"
	mover.ObjectText = "Freidora"
	mover.KeyboardKeyCode = Enum.KeyCode.E
	mover.GamepadKeyCode = Enum.KeyCode.ButtonX
	mover.HoldDuration = 0
	mover.MaxActivationDistance = 14
	mover.RequiresLineOfSight = false
	mover.Parent = cuerpo

	-- guardar: vuelve al inventario
	local guardar = Instance.new("ProximityPrompt")
	guardar.Name = "Guardar"
	guardar.ActionText = "Guardar"
	guardar.ObjectText = "Freidora"
	guardar.KeyboardKeyCode = Enum.KeyCode.G
	guardar.GamepadKeyCode = Enum.KeyCode.ButtonB
	guardar.HoldDuration = 0
	guardar.MaxActivationDistance = 14
	guardar.RequiresLineOfSight = false
	guardar.UIOffset = Vector2.new(0, 140) -- uno debajo del otro para que no se tapen
	guardar.Parent = cuerpo

	freidora.Parent = carpeta
	actualizarContadores(jugador, carpeta)
	return freidora
end

-- la freidora gratis del tutorial: en un lugar libre de la cocina (los puestos viejos primero).
-- La usan Inicio.legacy.luau y Renacer.legacy.luau; devuelve la freidora.
local inicial = Instance.new("BindableFunction")
inicial.Name = "FreidoraInicial"
inicial.Parent = ServerStorage
inicial.OnInvoke = function(jugador)
	local negocio = negocioDe(jugador)
	if not negocio or not estado[jugador] then return nil end
	local carpeta = carpetaDe(negocio)
	local ya = ordenadas(carpeta)
	if #ya > 0 then return ya[1] end
	local destino = buscarLibre(negocio, 1)
	if not destino then
		local st = estado[jugador]
		st.inv[1] += 1 -- sin hueco: no se pierde
		escribirInventario(jugador, st)
		actualizarContadores(jugador, carpeta)
		return nil
	end
	return construir(jugador, carpeta, destino, 1)
end


-- celebración al poner la primera freidora de un nivel nuevo: que se sienta como abrir un regalo.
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

local function celebrar(freidora, titulo, subtitulo)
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
	tam.Value = 0.15 * ESCALA
	freidora:ScaleTo(tam.Value)
	tam.Changed:Connect(function(v)
		if freidora.Parent then freidora:ScaleTo(math.max(v, 0.05 * ESCALA)) end
	end)
	local crecer = TweenService:Create(tam, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Value = ESCALA })
	crecer.Completed:Connect(function() tam:Destroy() freidora:ScaleTo(ESCALA) end)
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
	letrero(centro, titulo, Color3.fromHex("FFD36B"), 5, Vector2.new(300, 60))
	task.delay(0.35, letrero, centro, subtitulo, Color3.new(1, 1, 1), 3, Vector2.new(280, 36))

	Debris:AddItem(centro, 3.5)
end


local function textoNumero(n)
	return (string.format("%g", n):gsub("%.", ","))
end

local function queGana(nivel)
	return `¡Fríe sola! +{textoNumero(PRODUCCION[nivel] or 0)} por segundo`
end

local function esDueno(jugador, freidora)
	local carpeta = freidora.Parent
	local negocio = carpeta and carpeta.Parent
	return negocio ~= nil and negocio.Name == "Negocio_" .. jugador.UserId
end

-- Mover / Guardar: la freidora se quita del negocio y suma 1 al inventario (en el mismo
-- paso, sin esperas: no se duplica ni se pierde). Con "mover" el cliente entra al fantasma.
local function guardarEnInventario(jugador, freidora, mover)
	local st = estado[jugador]
	if not st or not st.listo or not freidora.Parent or not esDueno(jugador, freidora) then return end
	-- hasta la primera venta no se toca la del tutorial (se perdería la guía)
	if (jugador:GetAttribute("PasoInicio") or 0) ~= 0 and (jugador:GetAttribute("Ventas") or 0) < 1 then
		aviso:FireClient(jugador, "Primero atiende un cliente")
		return
	end
	if os.clock() - st.ultimaAccion < 0.3 then return end
	st.ultimaAccion = os.clock()
	local nivel = freidora:GetAttribute("Nivel")
	if typeof(nivel) ~= "number" or nivel % 1 ~= 0 or nivel < 1 or nivel > NIVELES then return end
	local carpeta = freidora.Parent
	if freidora:GetAttribute("DePrueba") then st.prueba[nivel] += 1 end
	freidora:Destroy()
	st.inv[nivel] += 1
	escribirInventario(jugador, st)
	actualizarContadores(jugador, carpeta)
	if mover then iniciarMover:FireClient(jugador, nivel) end
end

-- los botones de todas las freidoras, con una sola conexión
ProximityPromptService.PromptTriggered:Connect(function(boton, quien)
	local freidora = boton.Parent and boton.Parent.Parent
	local carpeta = freidora and freidora.Parent
	if not carpeta or carpeta.Name ~= "Freidoras" or not freidora:IsA("Model") then return end
	if boton.Name == "Mover" then
		guardarEnInventario(quien, freidora, true)
	elseif boton.Name == "Guardar" then
		guardarEnInventario(quien, freidora, false)
	end
end)

-- comprar una freidora: va al inventario y el jugador la pone donde quiera. Se puede
-- comprar cualquier nivel conocido (hasta uno más que la mejor que tiene), sin tope.
comprar.OnServerEvent:Connect(function(jugador, nivel)
	local st = estado[jugador]
	if not st or not st.listo then return end
	if typeof(nivel) ~= "number" or nivel % 1 ~= 0 or nivel < 1 or nivel > NIVELES then return end
	if nivel > (jugador:GetAttribute("NivelMaxTotal") or 0) + 1 then return end
	if st.inv[nivel] >= MAX_INVENTARIO then return end
	if os.clock() - (st.ultimaCompra or 0) < 0.5 then return end
	local negocio = negocioDe(jugador)
	if not negocio then return end
	local costo = PRECIOS[nivel]
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo then return end
	st.ultimaCompra = os.clock()
	jugador:SetAttribute("Plata", plata - costo)
	st.inv[nivel] += 1
	escribirInventario(jugador, st)
	actualizarContadores(jugador, carpetaDe(negocio))
end)

-- poner una freidora del inventario. El cliente manda (nivel, cf); el servidor decide todo.
poner.OnServerEvent:Connect(function(jugador, nivel, cf)
	local st = estado[jugador]
	if not st or not st.listo then return end
	-- tipos y rangos: cualquier cosa rara se descarta sin avisar
	if typeof(nivel) ~= "number" or nivel ~= nivel or nivel % 1 ~= 0 or nivel < 1 or nivel > NIVELES then return end
	if typeof(cf) ~= "CFrame" then return end
	local pos, mira = cf.Position, cf.LookVector
	if not (math.abs(pos.X) < 1e5 and math.abs(pos.Y) < 1e5 and math.abs(pos.Z) < 1e5) then return end -- también descarta NaN
	if not (math.abs(mira.X) <= 1 and math.abs(mira.Z) <= 1) then return end
	-- frecuencia
	local ahora = os.clock()
	if ahora - st.ultimoPoner < ESPERA_PONER then return end
	st.ultimoPoner = ahora

	if st.inv[nivel] < 1 then
		aviso:FireClient(jugador, "No tienes esa freidora")
		return
	end
	local negocio = negocioDe(jugador) -- solo el negocio del propio jugador
	local piso = negocio and pisoDe(negocio)
	if not negocio or not piso then return end
	local local_ = piso.CFrame:PointToObjectSpace(pos)
	if not dentroDelPiso(piso, local_.X, local_.Z) then
		aviso:FireClient(jugador, "Ahí no se puede")
		return
	end
	-- cerca del personaje y a una altura razonable
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	local mio = piso.CFrame:PointToObjectSpace(raiz.Position)
	local distancia = Vector2.new(local_.X - mio.X, local_.Z - mio.Z).Magnitude
	if not Colision.enRango(local_.Y - piso.Size.Y / 2, distancia) then
		aviso:FireClient(jugador, "Ahí no se puede")
		return
	end
	-- solo giro alrededor de Y: se descarta la inclinación
	if math.abs(mira.X) + math.abs(mira.Z) < 1e-3 then return end
	local yaw = math.atan2(-mira.X, -mira.Z)
	-- apoyada en algo sólido: la altura la pone la superficie, no el cliente
	local apoyo = Colision.apoyo(negocio, pos)
	if not apoyo then
		aviso:FireClient(jugador, "Ponla sobre algo firme")
		return
	end
	local destino = CFrame.new(pos.X, apoyo, pos.Z) * CFrame.Angles(0, yaw, 0)
	if not espacioLibre(negocio, nivel, destino, nil, true) then
		aviso:FireClient(jugador, "Ahí no cabe")
		return
	end
	local carpeta = carpetaDe(negocio)
	if #ordenadas(carpeta) >= MAXIMO then
		aviso:FireClient(jugador, "Cocina llena: guarda una")
		return
	end
	-- cobrar del inventario y armar, sin esperas entre medio; si algo falla, se devuelve
	local dePrueba = st.inv[nivel] <= st.prueba[nivel] -- primero salen las compradas
	st.inv[nivel] -= 1
	if dePrueba then st.prueba[nivel] -= 1 end
	local ok, puesta = pcall(construir, jugador, carpeta, destino, nivel, nil, dePrueba)
	if ok then
		st.vecesPuesta += 1
		jugador:SetAttribute("VecesPuesta", st.vecesPuesta) -- Objetivos
		if nivel > st.mejorPuesta then
			st.mejorPuesta = nivel
			celebrar(puesta, `¡{Modelos.NOMBRES[nivel]}!`, queGana(nivel))
		end
	else
		st.inv[nivel] += 1
		if dePrueba then st.prueba[nivel] += 1 end
		warn("Freidoras: no se pudo armar la freidora", puesta)
	end
	escribirInventario(jugador, st)
	actualizarContadores(jugador, carpeta)
end)

-- guardar desde el libro: llega la posición de la freidora en NivelesFreidoras (orden de
-- Puesto); guardarEnInventario valida dueño, tutorial y frecuencia
guardarPedido.OnServerEvent:Connect(function(jugador, indice)
	if typeof(indice) ~= "number" or indice % 1 ~= 0 or indice < 1 or indice > MAXIMO then return end
	local negocio = negocioDe(jugador)
	if not negocio then return end
	local f = ordenadas(carpetaDe(negocio))[indice]
	if f then guardarEnInventario(jugador, f, false) end
end)

-- guardado (Guardado.legacy.luau): inv = { n1..n5 } y freidoras = { { n = nivel, c = { x, y, z, yaw } } }
-- con la posición relativa a Piso__base (y desde su centro: el piso es y = Size.Y/2;
-- sin y, va en el piso). Los guardados viejos traen "p" (el puesto).
local function numeroFinito(v)
	return typeof(v) == "number" and v == v and math.abs(v) < 1e5
end

-- la posición guardada ya fue válida: se usa tal cual y solo se busca otro hueco si
-- de verdad está ocupada; si no hay hueco, va al inventario. Si estaba sobre algo que
-- ya no está, también va al inventario
local function restaurarUna(jugador, st, negocio, carpeta, piso, nivel, f)
	local destino
	local sinApoyo = false
	local c = f.c
	if typeof(c) == "table" and numeroFinito(c[1]) and numeroFinito(c[3]) then
		if dentroDelPiso(piso, c[1], c[3]) then
			local alto = numeroFinito(c[2]) and c[2] - piso.Size.Y / 2 or 0
			if math.abs(alto) <= Colision.APOYO_TOL then alto = 0 end
			destino = pivoteEn(piso, c[1], c[3], numeroFinito(c[4]) and c[4] or 0, alto)
			sinApoyo = alto ~= 0 and not (alto <= Colision.ALTO_MAX and Colision.apoyo(negocio, destino.Position))
		end
	else
		-- guardado viejo: el puesto fijo de antes
		local puesto = math.floor(tonumber(f.p) or 0)
		if PUESTOS_VIEJOS[puesto] then
			destino = pivoteEn(piso, PUESTOS_VIEJOS[puesto], Z_COCINA, 0)
		end
	end
	if sinApoyo or #ordenadas(carpeta) >= MAXIMO then
		destino = nil -- sin apoyo o cocina llena: al inventario
	elseif not (destino and espacioLibre(negocio, nivel, destino)) then
		destino = buscarLibre(negocio, nivel)
	end
	if destino then
		construir(jugador, carpeta, destino, nivel)
	else
		st.inv[nivel] += 1
	end
end

local function restaurarFreidoras(jugador, st, datos)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if negocio then negocio:WaitForChild("Negocio", 10) end
	local carpeta = negocio and carpetaDe(negocio)
	local piso = negocio and pisoDe(negocio)
	for i, f in datos.freidoras do
		if i > MAX_RESTAURAR or not jugador.Parent then break end
		if typeof(f) == "table" then
			local nivel = math.clamp(math.floor(tonumber(f.n) or 1), 1, NIVELES)
			local antes = carpeta and #carpeta:GetChildren()
			local ok, err = false, "sin negocio o sin piso"
			if piso then ok, err = pcall(restaurarUna, jugador, st, negocio, carpeta, piso, nivel, f) end
			-- si falló sin llegar a ponerla, no se pierde: va al inventario
			if not ok then
				warn("Freidoras: no se pudo restaurar una freidora", err)
				if not carpeta or #carpeta:GetChildren() == antes then st.inv[nivel] += 1 end
			end
		end
	end
end

local function restaurar(jugador)
	local st = estado[jugador]
	if not st then return end
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	if estado[jugador] ~= st then return end -- salió mientras cargaba
	if datos and typeof(datos.inv) == "table" then
		for nivel = 1, NIVELES do
			local v = datos.inv[nivel]
			if numeroFinito(v) then st.inv[nivel] = math.clamp(math.floor(v), 0, MAX_INVENTARIO) end
		end
	end
	-- inventario de prueba: SOLO en Studio, solo si lo guardado viene vacío, y no se guarda
	if RunService:IsStudio() and sumaInventario(st) == 0 then
		for nivel, n in F.InventarioPrueba do
			if nivel <= NIVELES then
				st.inv[nivel] = n
				st.prueba[nivel] = n
			end
		end
	end
	if datos and typeof(datos.freidoras) == "table" then
		local ok, err = pcall(restaurarFreidoras, jugador, st, datos)
		if not ok then warn("Freidoras: no se pudo restaurar", err) end
	end
	if estado[jugador] ~= st then return end
	escribirInventario(jugador, st)
	local negocio = negocioDe(jugador)
	actualizarContadores(jugador, negocio and carpetaDe(negocio) or Instance.new("Folder"))
	st.mejorPuesta = math.max(1, jugador:GetAttribute("NivelMaxTotal") or 1)
	st.listo = true
end

local function alEntrar(jugador)
	if estado[jugador] then return end
	local st = estadoNuevo()
	estado[jugador] = st
	escribirInventario(jugador, st)
	jugador:SetAttribute("YaFrio", true) -- prototipo: ya no se fríe a mano, se salta el paso "Freír" del tutorial
	actualizarContadores(jugador, Instance.new("Folder"))
	restaurar(jugador)
end
Players.PlayerAdded:Connect(alEntrar)
for _, jugador in Players:GetPlayers() do task.spawn(alEntrar, jugador) end

Players.PlayerRemoving:Connect(function(jugador)
	estado[jugador] = nil
end)

-- al renacer (Renacer.legacy.luau) vuelve la paila inicial: también se vacía el inventario
task.spawn(function()
	ServerStorage:WaitForChild("Renacio").Event:Connect(function(jugador)
		local st = estado[jugador]
		if not st then return end
		for i = 1, NIVELES do st.inv[i], st.prueba[i] = 0, 0 end
		st.acum = 0
		st.mejorPuesta = 1
		escribirInventario(jugador, st)
		local negocio = negocioDe(jugador)
		if negocio then actualizarContadores(jugador, carpetaDe(negocio)) end
	end)
end)

-- Producción: UN solo bucle para todo el servidor. Cada segundo suma, por jugador, lo que
-- producen sus freidoras puestas. El acumulador guarda los decimales (0,2 por segundo = 1 cada 5 s).
local ultimoTick = os.clock()
while true do
	task.wait(TICK)
	local ahora = os.clock()
	local dt = math.min(ahora - ultimoTick, 5) -- si el servidor se atrasó, no regala de más
	ultimoTick = ahora
	for jugador, st in estado do
		local negocio = negocioDe(jugador)
		local carpeta = negocio and negocio:FindFirstChild("Freidoras")
		local actuales = jugador:GetAttribute("Bunuelos")
		if carpeta and typeof(actuales) == "number" and st.listo then
			local tasa = 0
			for _, f in carpeta:GetChildren() do
				local p = f:GetAttribute("PorSegundo")
				if typeof(p) == "number" and p > 0 then
					tasa += p
				end
			end
			-- la banda transportadora (Banda.legacy.luau) está en pausa: no se aplica
			local mult = multiplicador(jugador) * (jugador:GetAttribute("MultEtapa") or 1)
			jugador:SetAttribute("MultProduccion", mult) -- el numerito del cliente
			tasa *= mult
			local enteros
			st.acum, enteros = Colision.acumular(st.acum, tasa * dt)
			if enteros > 0 then
				jugador:SetAttribute("Bunuelos", actuales + enteros)
			end
		end
	end
end
