-- Freidoras: el jugador las coloca en su lote y las mejora del nivel 1 al 5.
-- Nivel 1 (paila de barro) solo fríe a mano: tocarla ("Freír"). Desde el nivel 2
-- la freidora fríe sola: automatizar se gana, no viene regalado.
-- Los modelos de cada nivel están en ModelosFreidora.luau.
-- El servidor arma el modelo, valida dónde se pone, cobra y decide la producción.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local F = Balance.Freidora
local MAXIMO = F.Maximo     -- freidoras por jugador
local SEGUNDOS = F.Segundos -- cada cuanto produce
local Modelos = require(script.Parent:WaitForChild("ModelosFreidora"))
-- por nivel: buñuelos que hace sola cada SEGUNDOS, y los que da cada toque a mano
local PRODUCCION = F.Produccion
local POR_TOQUE = F.PorToque -- por tanda frita a mano (x2 si sale perfecta)
-- precio para subir al nivel N+1 (índice = nivel actual)
-- curva de progreso (docs/progreso.md): ~3 min 2ª freidora, ~10 min banda, ~30 min nivel 5, ~60 min 5ª freidora
local COSTO_MEJORA = F.CostoMejora
local PRIMERA_FRITURA = F.PrimeraFritura  -- la primera vez sale una tanda grande (momento "wow")
local ESPERA_TOQUE = F.EsperaToque  -- segundos entre toques
-- Freír a mano es un juego de tiempo: el primer toque echa la masa y una barra se
-- llena en DURA segundos; el segundo toque saca la tanda. Sacarla en la zona dorada
-- da el doble. Si nadie la saca, a los DURA + QUEMA segundos se quema (sale la mitad).
-- FreirBarra.local.luau dibuja la barra con los mismos números.
local DURA = F.Dura
local QUEMA = F.Quema
local DORADA_DESDE, DORADA_HASTA = F.DoradaDesde, F.DoradaHasta
-- precio de la freidora numero N; la primera la regala el tutorial (Inicio).
-- Una freidora nueva sale en nivel 1 (a mano), así que conviene después de mejorar.
local COSTOS = F.Costos -- ver docs/progreso.md

local plantilla = Modelos.armar(1)
plantilla.Parent = ReplicatedStorage -- el cliente la usa para la vista previa

-- Catálogo para el libro (Libro.local.luau): el cliente lee de aquí el nombre, la
-- producción y el modelo de cada nivel, así los números salen de las mismas tablas.
local catalogo = Instance.new("Folder")
catalogo.Name = "CatalogoFreidoras"
catalogo:SetAttribute("Maximo", MAXIMO)
catalogo:SetAttribute("Segundos", SEGUNDOS)
catalogo:SetAttribute("Costos", table.concat(COSTOS, ",")) -- precio de la freidora 1, 2, 3...
for nivel, nombre in Modelos.NOMBRES do
	local modelo = Modelos.armar(nivel)
	modelo.Name = tostring(nivel)
	modelo:SetAttribute("Nombre", nombre)
	modelo:SetAttribute("Produccion", PRODUCCION[nivel] or 0)
	modelo:SetAttribute("PorToque", POR_TOQUE[nivel] or 0)
	modelo:SetAttribute("CostoMejora", COSTO_MEJORA[nivel] or 0) -- 0 en el nivel máximo
	modelo.Parent = catalogo
end
catalogo.Parent = ReplicatedStorage

local colocar = Instance.new("RemoteEvent")
colocar.Name = "ColocarFreidora"
colocar.Parent = ReplicatedStorage

local mejorarPedido = Instance.new("RemoteEvent")
mejorarPedido.Name = "MejorarFreidora" -- el libro pide subir de nivel la freidora de un puesto
mejorarPedido.Parent = ReplicatedStorage

-- Las freidoras van en la cocina, detrás del mostrador, en puestos fijos (todo
-- pasa dentro del local). Posiciones relativas a Piso__base: x a lo largo de la
-- cocina, z hacia la pared del fondo; el frente de la freidora mira al mostrador.
local PUESTOS = { -1, -8, 6, -15, 13 }
local Z_COCINA = 11.4
local ESCALA = 0.9 -- un poco más chicas para que quepan y quede pasillo

local function puestoCocina(negocio, i)
	local piso = negocio:FindFirstChild("Piso__base", true)
	if not piso or not PUESTOS[i] then return nil end
	return piso.CFrame * CFrame.new(PUESTOS[i], piso.Size.Y / 2, Z_COCINA)
end

local function puestoLibre(carpeta)
	local usados = {}
	for _, f in carpeta:GetChildren() do
		local p = f:GetAttribute("Puesto")
		if p then usados[p] = true end
	end
	for i = 1, #PUESTOS do
		if not usados[i] then return i end
	end
	return nil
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


-- el aceite turbo (regalo del tutorial) duplica lo que se frie mientras dure
local function multiplicador(jugador)
	local hasta = jugador:GetAttribute("TurboHasta")
	return (typeof(hasta) == "number" and hasta > os.time()) and Balance.Inicio.TurboMult or 1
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
		b.Color = Color3.fromHex("C9711F")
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

local function corto(n)
	-- números grandes estilo brainrot (docs/diseno.md): 9.999 · 12,3K · 123K · 4,56M · 7B · 1,2T · 3Qa · 9Qi
	-- La K empieza en 10.000 pero divide entre 1.000. Se corta hacia abajo para no mostrar más de lo que hay.
	-- Esta función está copiada en varios scripts: si la cambias, cámbiala en todos (busca "estilo brainrot").
	n = math.floor(tonumber(n) or 0)
	if n < 0 then return "-" .. corto(-n) end
	for _, u in { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K", 1e4 } } do
		if n >= (u[3] or u[1]) then
			local v = n / u[1]
			local s
			if v >= 100 then
				s = string.format("%.0f", math.floor(v))
			elseif v >= 10 then
				s = string.format("%.1f", math.floor(v * 10 + 1e-9) / 10)
			else
				s = string.format("%.2f", math.floor(v * 100 + 1e-9) / 100)
			end
			if s:find("%.") then
				s = s:gsub("0+$", ""):gsub("%.$", "")
			end
			return (s:gsub("%.", ",")) .. u[2]
		end
	end
	local s = string.format("%d", n):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (s:gsub("^%.", ""))
end

local ultimoToque = {}
local tandas = {} -- freidora -> { inicio, boton } mientras hay una tanda en el aceite

-- letrerito que sube encima de la freidora ("¡PERFECTO! +6")
local function letreroResultado(freidora, texto, color)
	local cuerpo = freidora:FindFirstChild("Cuerpo") or freidora.PrimaryPart
	if not cuerpo then return end
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(220, 50)
	b.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
	b.AlwaysOnTop = true -- que el personaje no lo tape
	b.LightInfluence = 0
	b.MaxDistance = 60
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color
	l.Text = texto
	local borde = Instance.new("UIStroke")
	borde.Color = Color3.fromHex("1E1512")
	borde.Thickness = 3
	borde.Parent = l
	l.Parent = b
	b.Parent = cuerpo
	TweenService:Create(b, TweenInfo.new(1.2), { StudsOffsetWorldSpace = Vector3.new(0, 8, 0) }):Play()
	Debris:AddItem(b, 1.3)
end

local function sumar(jugador, freidora, cantidad)
	local actuales = jugador:GetAttribute("Bunuelos")
	if typeof(actuales) ~= "number" then return 0 end
	cantidad = math.max(1, math.floor(cantidad * multiplicador(jugador) * (jugador:GetAttribute("MultEtapa") or 1))) -- Renacer.legacy.luau
	jugador:SetAttribute("Bunuelos", actuales + cantidad)
	saltarBunuelos(freidora, cantidad)
	return cantidad
end

-- sacar la tanda: el servidor mide el tiempo con su propio reloj
local function sacar(jugador, freidora, quemada)
	local tanda = tandas[freidora]
	if not tanda then return end
	tandas[freidora] = nil
	freidora:SetAttribute("FrieDesde", nil)
	if tanda.boton.Parent then tanda.boton.ActionText = "Freír" end
	local base = POR_TOQUE[freidora:GetAttribute("Nivel") or 1] or 1
	local avance = (os.clock() - tanda.inicio) / DURA
	if quemada then
		local n = sumar(jugador, freidora, math.ceil(base / 2))
		letreroResultado(freidora, `¡Se quemó! +{corto(n)}`, Color3.fromHex("FF8A80"))
	elseif avance >= DORADA_DESDE - 0.03 and avance <= DORADA_HASTA + 0.03 then
		-- un poco de margen por el retraso de la red
		local n = sumar(jugador, freidora, base * 2)
		letreroResultado(freidora, `¡PERFECTO! +{corto(n)}`, Color3.fromHex("FFD36B"))
		jugador:SetAttribute("Perfectos", (jugador:GetAttribute("Perfectos") or 0) + 1)
	else
		local n = sumar(jugador, freidora, base)
		letreroResultado(freidora, `+{corto(n)}`, Color3.fromHex("FFF1C9"))
	end
end

local function freirAMano(jugador, freidora, boton)
	local negocio = freidora.Parent and freidora.Parent.Parent -- Negocio_<id>/Freidoras/Freidora
	if not negocio or negocio.Name ~= "Negocio_" .. jugador.UserId then return end -- solo el dueño
	if os.clock() - (ultimoToque[jugador] or 0) < ESPERA_TOQUE then return end
	ultimoToque[jugador] = os.clock()
	if typeof(jugador:GetAttribute("Bunuelos")) ~= "number" then return end

	if not jugador:GetAttribute("YaFrio") then
		-- la primera vez sale una tanda grande de una: el "wow" antes de enseñar el tiempo
		local actuales = jugador:GetAttribute("Bunuelos")
		local cantidad = PRIMERA_FRITURA * (jugador:GetAttribute("MultEtapa") or 1)
		jugador:SetAttribute("Bunuelos", actuales + cantidad)
		jugador:SetAttribute("YaFrio", true) -- Inicio y Clientes escuchan este atributo
		saltarBunuelos(freidora, cantidad)
		return
	end

	if tandas[freidora] then
		sacar(jugador, freidora, false)
		return
	end
	local tanda = { inicio = os.clock(), boton = boton }
	tandas[freidora] = tanda
	freidora:SetAttribute("FrieDesde", workspace:GetServerTimeNow())
	boton.ActionText = "¡Sacar!"
	task.delay(DURA + QUEMA, function()
		if tandas[freidora] ~= tanda then return end
		if freidora.Parent then sacar(jugador, freidora, true) else tandas[freidora] = nil end
	end)
end

local function actualizarNivelMax(jugador, carpeta)
	local maximo = 0
	for _, f in carpeta:GetChildren() do
		maximo = math.max(maximo, f:GetAttribute("Nivel") or 1)
	end
	jugador:SetAttribute("NivelMax", maximo) -- lo escucha Inicio (paso: mejorar)
	local suma = 0
	for _, f in carpeta:GetChildren() do suma += f:GetAttribute("Nivel") or 1 end
	jugador:SetAttribute("SumaNiveles", suma) -- Clientes: más cocina, clientes con más hambre
	local barata = nil
	for _, f in carpeta:GetChildren() do
		local c = COSTO_MEJORA[f:GetAttribute("Nivel") or 1]
		if c and (not barata or c < barata) then barata = c end
	end
	jugador:SetAttribute("CostoMejora", barata) -- la meta que muestra el cliente
	-- nivel de la freidora de cada puesto ("2,1,0,0,0"; 0 = puesto vacío): lo lee el libro
	local porPuesto = table.create(MAXIMO, 0)
	for _, f in carpeta:GetChildren() do
		local puesto = f:GetAttribute("Puesto")
		if typeof(puesto) == "number" and porPuesto[puesto] then porPuesto[puesto] = f:GetAttribute("Nivel") or 1 end
	end
	jugador:SetAttribute("NivelesFreidoras", table.concat(porPuesto, ","))
end

local mejorar -- se define más abajo (usa la celebración)

-- arma una freidora en "destino" dentro de la carpeta del negocio, sin validar ni cobrar
local function ponerFreidora(jugador, carpeta, destino, nivel, puesto)
	nivel = nivel or 1
	local freidora = Modelos.armar(nivel)
	freidora:ScaleTo(ESCALA)
	freidora:PivotTo(destino)
	freidora:SetAttribute("Puesto", puesto)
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
		freirAMano(quien, freidora, boton)
	end)

	-- mejorar: botón con el precio y una flecha verde que salta cuando alcanza la plata
	local costo = COSTO_MEJORA[nivel]
	freidora:SetAttribute("CostoMejora", costo) -- Objetivos
	if costo then
		local subir = Instance.new("ProximityPrompt")
		subir.Name = "Mejorar"
		subir.ActionText = `Mejorar: {corto(costo)}`
		subir.ObjectText = `Nivel {nivel + 1}: {Modelos.NOMBRES[nivel + 1]}`
		subir.KeyboardKeyCode = Enum.KeyCode.F
		subir.GamepadKeyCode = Enum.KeyCode.ButtonY
		subir.HoldDuration = 0
		subir.MaxActivationDistance = 14
		subir.RequiresLineOfSight = false
		subir.UIOffset = Vector2.new(0, 70) -- debajo de "Freír" para que no se tapen
		subir.Parent = boton.Parent
		subir.Triggered:Connect(function(quien)
			mejorar(quien, freidora)
		end)

		local _, tam = freidora:GetBoundingBox()
		local aviso = Instance.new("BillboardGui")
		aviso.Name = "PuedeMejorar"
		aviso.Size = UDim2.fromOffset(120, 46)
		aviso.StudsOffsetWorldSpace = Vector3.new(0, tam.Y + 1.5, 0)
		aviso.LightInfluence = 0
		aviso.MaxDistance = 80
		aviso.Enabled = false
		local texto = Instance.new("TextLabel")
		texto.BackgroundTransparency = 1
		texto.Size = UDim2.fromScale(1, 1)
		texto.Font = Enum.Font.FredokaOne
		texto.TextScaled = true
		texto.TextColor3 = Color3.fromHex("7CFF6B")
		texto.Text = "¡MEJORAR!"
		local borde = Instance.new("UIStroke")
		borde.Color = Color3.fromHex("1E1512")
		borde.Thickness = 3
		borde.Parent = texto
		texto.Parent = aviso
		aviso.Parent = freidora.PrimaryPart
		local function revisar()
			aviso.Enabled = (jugador:GetAttribute("Plata") or 0) >= costo
				and (jugador:GetAttribute("PasoInicio") or 0) ~= 1 -- no distrae del primer paso: freír
		end
		local c1 = jugador:GetAttributeChangedSignal("Plata"):Connect(revisar)
		local c2 = jugador:GetAttributeChangedSignal("PasoInicio"):Connect(revisar)
		freidora.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
		revisar()
		-- la flecha salta (en el cliente se ve suave; aquí basta un tween de ida y vuelta)
		TweenService:Create(aviso, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
			{ StudsOffsetWorldSpace = Vector3.new(0, tam.Y + 2.5, 0) }):Play()
	end

	freidora.Parent = carpeta
	actualizarCosto(jugador, carpeta)
	actualizarNivelMax(jugador, carpeta)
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
	local destino = puestoCocina(negocio, 1)
	if not destino then return nil end
	local f = ponerFreidora(jugador, carpeta, destino, 1, 1)
	return f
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
	letrero(centro, titulo, Color3.fromHex("FFD36B"), 5, Vector2.new(300, 60))
	task.delay(0.35, letrero, centro, subtitulo, Color3.new(1, 1, 1), 3, Vector2.new(280, 36))

	Debris:AddItem(centro, 3.5)
end

local function queGana(nivel)
	local p = PRODUCCION[nivel] or 0
	return p > 0 and `¡Fríe sola! +{p} cada {SEGUNDOS} s` or `+{POR_TOQUE[nivel]} por toque`
end

local ultimaMejora = {}
mejorar = function(jugador, freidora)
	local negocio = freidora.Parent and freidora.Parent.Parent
	if not negocio or negocio.Name ~= "Negocio_" .. jugador.UserId then return end -- solo el dueño
	if os.clock() - (ultimaMejora[jugador] or 0) < 0.5 then return end
	ultimaMejora[jugador] = os.clock()
	local nivel = freidora:GetAttribute("Nivel") or 1
	local costo = COSTO_MEJORA[nivel]
	if not costo then return end
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo then
		local cuerpo = freidora:FindFirstChild("Cuerpo")
		if cuerpo then
			letrero(cuerpo, `Te faltan {corto(costo - (plata or 0))}`, Color3.fromHex("FF8A80"), 4, Vector2.new(220, 40))
		end
		return
	end
	jugador:SetAttribute("Plata", plata - costo)
	local carpeta = freidora.Parent
	local donde = freidora:GetPivot()
	local puesto = freidora:GetAttribute("Puesto")
	freidora:Destroy()
	local nueva = ponerFreidora(jugador, carpeta, donde, nivel + 1, puesto)
	celebrar(nueva, `¡NIVEL {nivel + 1}! {Modelos.NOMBRES[nivel + 1]}`, queGana(nivel + 1))
end

local ultimo = {}

-- comprar otra freidora: va sola al siguiente puesto libre de la cocina
colocar.OnServerEvent:Connect(function(jugador)
	if os.clock() - (ultimo[jugador] or 0) < 0.5 then return end
	ultimo[jugador] = os.clock()
	local negocio = negocioDe(jugador)
	if not negocio then return end
	local carpeta = carpetaDe(negocio)
	local n = #carpeta:GetChildren()
	if n >= MAXIMO then return end
	local costo = COSTOS[n + 1] or math.huge
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo then return end
	local puesto = puestoLibre(carpeta)
	local destino = puesto and puestoCocina(negocio, puesto)
	if not destino then return end
	jugador:SetAttribute("Plata", plata - costo)
	local freidora = ponerFreidora(jugador, carpeta, destino, 1, puesto)
	celebrar(freidora, `¡FREIDORA {n + 1}!`, queGana(1))
end)

-- mejorar desde el libro: llega el número de puesto; mejorar() valida dueño, nivel y plata
mejorarPedido.OnServerEvent:Connect(function(jugador, puesto)
	if typeof(puesto) ~= "number" or puesto % 1 ~= 0 or puesto < 1 or puesto > MAXIMO then return end
	local negocio = negocioDe(jugador)
	if not negocio then return end
	for _, f in carpetaDe(negocio):GetChildren() do
		if f:GetAttribute("Puesto") == puesto then
			mejorar(jugador, f)
			return
		end
	end
end)

-- devuelve las freidoras guardadas (Guardado.legacy.luau), en su sitio y nivel
local function restaurar(jugador)
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	if not datos or typeof(datos.freidoras) ~= "table" then return end
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	negocio:WaitForChild("Negocio", 10)
	local carpeta = carpetaDe(negocio)
	for i, f in datos.freidoras do
		if i > MAXIMO then break end
		local puesto = math.floor(tonumber(f.p) or 0)
		local ocupado = false
		for _, otra in carpeta:GetChildren() do
			if otra:GetAttribute("Puesto") == puesto then ocupado = true end
		end
		if not PUESTOS[puesto] or ocupado then puesto = puestoLibre(carpeta) end
		local destino = puesto and puestoCocina(negocio, puesto)
		if destino then
			ponerFreidora(jugador, carpeta, destino, math.clamp(math.floor(tonumber(f.n) or 1), 1, Modelos.MAXIMO), puesto)
		end
	end
end
Players.PlayerAdded:Connect(restaurar)
for _, jugador in Players:GetPlayers() do task.spawn(restaurar, jugador) end

Players.PlayerRemoving:Connect(function(jugador)
	ultimo[jugador] = nil
	ultimoToque[jugador] = nil
	ultimaMejora[jugador] = nil
end)

while true do
	task.wait(SEGUNDOS)
	for _, jugador in Players:GetPlayers() do
		local negocio = negocioDe(jugador)
		local carpeta = negocio and negocio:FindFirstChild("Freidoras")
		local actuales = jugador:GetAttribute("Bunuelos")
		if carpeta and actuales then
			local hechos = 0
			for _, f in carpeta:GetChildren() do
				local p = PRODUCCION[f:GetAttribute("Nivel") or 1] or 0
				if p > 0 then
					hechos += p
					local aceite = f:FindFirstChild("Aceite")
					local chispas = aceite and aceite:FindFirstChild("Chispas")
					if chispas then chispas:Emit(4) end -- se nota que está friendo sola
				end
			end
			-- la banda transportadora (Banda.legacy.luau) multiplica lo que fríen solas
			local banda = jugador:GetAttribute("MultBanda")
			hechos = math.floor(hechos * multiplicador(jugador) * (typeof(banda) == "number" and banda or 1)
				* (jugador:GetAttribute("MultEtapa") or 1))
			if hechos > 0 then
				jugador:SetAttribute("Bunuelos", actuales + hechos)
			end
		end
	end
end
