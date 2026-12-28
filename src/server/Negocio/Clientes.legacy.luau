-- Clientes NPC: entran desde la acera y hacen fila frente a la caja. El primero
-- de la fila pide (globo con el número y una barra de paciencia) y el jugador lo
-- atiende a mano con el botón "Atender": entrega los buñuelos y cobra. Si lo
-- atiende rápido deja propina; si se demora mucho, el cliente se va bravo. Si no
-- hay suficientes buñuelos, el cliente espera (hay que freír más).
-- Con el cajero contratado (Caja.legacy.luau) la fila se atiende sola.
-- Algunos tienen el avatar de amigos del jugador ("¡yo conozco a ese!").
-- Casi todos llegan vestidos con algo típico colombiano (Atuendos.luau).
-- El servidor decide cuánto compran y cuánto pagan.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")
local PhysicsService = game:GetService("PhysicsService")
local ServerStorage = game:GetService("ServerStorage")
local Debris = game:GetService("Debris")
local Atuendos = require(script.Parent:WaitForChild("Atuendos"))

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local K = Balance.Clientes
local PRECIO = Balance.Economia.PrecioBunuelo -- plata por buñuelo
local COMPRA_MIN, COMPRA_MAX = K.CompraMin, K.CompraMax
local CADA = K.Cada               -- segundos entre clientes
local MAX_ACTIVOS = K.MaxActivos  -- clientes a la vez por negocio al empezar (sube con el nivel, tope K.TopeActivos)
local PROB_AMIGO = K.ProbAmigo    -- probabilidad de que el cliente sea un amigo del jugador
local PROB_ATUENDO_AMIGO = K.ProbAtuendoAmigo -- los vecinos siempre llegan con atuendo típico; los amigos, a veces
local VIDA_MAXIMA = K.VidaMaxima  -- segundos; si se enreda en el camino, desaparece
local PACIENCIA = K.Paciencia     -- segundos que espera el primero de la fila (en el tutorial, sin límite)
local PROPINA = K.Propina         -- si lo atiende antes de gastar la mitad de la paciencia
local SEPARACION = 2.8       -- studs entre clientes de la fila
local ESPERA_CAJERO = Balance.Caja.EsperaCajero -- segundos que tarda el cajero en atender

-- lo que dicen al pedir y al recibir (cortito, para que un niño lo lea de un vistazo)
local PIDEN = { "¡%d, porfa!", "¡Quiero %d!", "¡%d calientitos!", "¡Deme %d!" }
local FELICES = { "¡Deli!", "¡Mmm!", "¡Qué rico!", "¡Gracias!", "¡Los mejores!" }

local NOMBRES = {
	"Doña Rosa", "Don Jaime", "Doña Gloria", "Don Chucho", "La seño Marta",
	"El profe Ramiro", "Doña Carmen", "Don Efraín", "La vecina Luz", "Don Álvaro",
}

-- los clientes no chocan entre sí (se trababan en las puertas); sí con el local y los jugadores
local GRUPO_CLIENTES = "Clientes"
pcall(function()
	PhysicsService:RegisterCollisionGroup(GRUPO_CLIENTES)
	PhysicsService:CollisionGroupSetCollidable(GRUPO_CLIENTES, GRUPO_CLIENTES, false)
end)
local function agruparCliente(cuerpo)
	for _, parte in cuerpo:GetDescendants() do
		if parte:IsA("BasePart") then parte.CollisionGroup = GRUPO_CLIENTES end
	end
end

local pagarEnCaja = ServerStorage:WaitForChild("PagarEnCaja") -- Caja.legacy.luau
local amigosDe = {} -- jugador -> lista de { id, nombre }
local activos = {}  -- jugador -> cantidad de clientes caminando
local filas = {}    -- jugador -> lista de clientes en la fila, el primero es el que pide
local AMARILLO, VERDE, ROJO = Color3.fromHex("FFE066"), Color3.fromHex("5AD17A"), Color3.fromHex("FF6B5A")

-- busca por nombre exacto y, si no, la primera pieza cuyo nombre empiece así
local function buscar(modelo, nombre)
	local exacta = modelo:FindFirstChild(nombre, true)
	if exacta then return exacta end
	for _, parte in modelo:GetDescendants() do
		if parte:IsA("BasePart") and parte.Name:sub(1, #nombre) == nombre then
			return parte
		end
	end
	return nil
end

local function cargarAmigos(jugador)
	local lista = {}
	local ok, paginas = pcall(Players.GetFriendsAsync, Players, jugador.UserId)
	if ok and paginas then
		for _, amigo in paginas:GetCurrentPage() do
			table.insert(lista, { id = amigo.Id, nombre = amigo.DisplayName })
		end
	end
	amigosDe[jugador] = lista
end

local function crearCuerpo(jugador)
	local amigos = amigosDe[jugador] or {}
	if #amigos > 0 and math.random() < PROB_AMIGO then
		local amigo = amigos[math.random(#amigos)]
		local ok, modelo = pcall(Players.CreateHumanoidModelFromUserId, Players, amigo.id)
		if ok and modelo then
			return modelo, amigo.nombre, true
		end
	end
	local descripcion = Instance.new("HumanoidDescription")
	local tonos = { "FFCC99", "EAB88F", "C68642", "8D5524", "F1C27D" }
	local piel = Color3.fromHex(tonos[math.random(#tonos)])
	descripcion.HeadColor, descripcion.TorsoColor = piel, piel
	descripcion.LeftArmColor, descripcion.RightArmColor = piel, piel
	descripcion.LeftLegColor, descripcion.RightLegColor = piel, piel
	local ok, modelo = pcall(Players.CreateHumanoidModelFromDescription, Players, descripcion, Enum.HumanoidRigType.R15)
	if ok and modelo then
		return modelo, NOMBRES[math.random(#NOMBRES)]
	end
	return nil
end

-- camina por el camino calculado sin frenar en cada punto (llega "cerca" y sigue) y, si se
-- atasca (puerta, otro cliente), salta y recalcula el camino desde donde está
local RADIO_PUNTO = 2      -- a esta distancia de un punto ya sigue con el próximo
local MAX_REINTENTOS = 2

local function planoDist(a, b)
	return Vector3.new(a.X - b.X, 0, a.Z - b.Z).Magnitude
end

local function caminar(humano, raiz, destino, hasta)
	for _ = 0, MAX_REINTENTOS do
		local camino = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true })
		local ok = pcall(camino.ComputeAsync, camino, raiz.Position, destino)
		local puntos
		if ok and camino.Status == Enum.PathStatus.Success then
			puntos = camino:GetWaypoints()
		else
			puntos = { { Position = destino, Action = Enum.PathWaypointAction.Walk } }
		end
		local atascado = false
		for i, punto in puntos do
			if i == 1 and #puntos > 1 then continue end -- el primero es donde ya está
			if punto.Action == Enum.PathWaypointAction.Jump then humano.Jump = true end
			humano:MoveTo(punto.Position)
			local ultimo, desde = raiz.Position, os.clock()
			local sinAvance = 0
			local radio = i == #puntos and 1.2 or RADIO_PUNTO
			while humano.Parent and os.clock() <= hasta do
				if planoDist(raiz.Position, punto.Position) <= radio then break end
				task.wait(0.1)
				if os.clock() - desde >= 0.5 then
					if (raiz.Position - ultimo).Magnitude < 0.4 then
						sinAvance += os.clock() - desde
						humano.Jump = true -- a veces basta un saltico
						if sinAvance >= 1.2 then atascado = true break end
					else
						sinAvance = 0
					end
					ultimo, desde = raiz.Position, os.clock()
					humano:MoveTo(punto.Position) -- por si el MoveTo caducó (8 s)
				end
			end
			if atascado or not humano.Parent or os.clock() > hasta then break end
		end
		if not atascado then break end
		task.wait(0.2) -- se suelta de lo que lo atoraba y calcula otro camino
	end
	return humano.Parent ~= nil and (raiz.Position - destino).Magnitude < 8
end

-- "+30" que sube encima de la cabeza
local function mostrarPago(cabeza, texto, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 90
	local etiqueta = Instance.new("TextLabel")
	etiqueta.Size = UDim2.fromScale(1, 1)
	etiqueta.BackgroundTransparency = 1
	etiqueta.Font = Enum.Font.FredokaOne
	etiqueta.TextScaled = true
	etiqueta.TextColor3 = color
	etiqueta.Text = texto
	local borde = Instance.new("UIStroke")
	borde.Thickness = 2
	borde.Color = Color3.fromHex("1E1512")
	borde.Parent = etiqueta
	etiqueta.Parent = gui
	gui.Parent = cabeza
	task.spawn(function()
		for i = 1, 20 do
			gui.StudsOffset = Vector3.new(0, 2.5 + i * 0.12, 0)
			task.wait(0.05)
		end
		gui:Destroy()
	end)
end

-- globo blanco encima de la cabeza con lo que el cliente pide
local function globo(cabeza, texto, segundos)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Globo"
	gui.Size = UDim2.fromOffset(150, 44)
	gui.StudsOffset = Vector3.new(0, 3.2, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 70
	local fondo = Instance.new("TextLabel")
	fondo.Size = UDim2.fromScale(1, 1)
	fondo.BackgroundColor3 = Color3.new(1, 1, 1)
	fondo.Font = Enum.Font.FredokaOne
	fondo.TextScaled = true
	fondo.TextColor3 = Color3.fromHex("5A3A22")
	fondo.Text = texto
	local redondo = Instance.new("UICorner")
	redondo.CornerRadius = UDim.new(0.5, 0)
	redondo.Parent = fondo
	local margen = Instance.new("UIPadding")
	margen.PaddingLeft, margen.PaddingRight = UDim.new(0, 10), UDim.new(0, 10)
	margen.PaddingTop, margen.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	margen.Parent = fondo
	fondo.Parent = gui
	gui.Parent = cabeza
	if segundos then Debris:AddItem(gui, segundos) end
	return gui
end

-- el cliente salta de felicidad y suelta corazoncitos
local function celebrarCompra(humano, cabeza)
	humano.Jump = true
	local chispas = Instance.new("ParticleEmitter")
	chispas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispas.Color = ColorSequence.new(Color3.fromHex("FF7AB6"), Color3.fromHex("FFD36B"))
	chispas.Rate = 0
	chispas.Lifetime = NumberRange.new(0.6, 1)
	chispas.Speed = NumberRange.new(4, 8)
	chispas.SpreadAngle = Vector2.new(60, 60)
	chispas.Size = NumberSequence.new(0.6, 0)
	chispas.EmissionDirection = Enum.NormalId.Top
	chispas.Parent = cabeza
	chispas:Emit(18)
	Debris:AddItem(chispas, 1.2)
	globo(cabeza, FELICES[math.random(#FELICES)], 1.6)
end

-- Lugares para comer al lado de las mesas. Se buscan una vez por negocio con rayos
-- hacia abajo: un punto de piso libre que tenga una mesa a menos de 2,5 studs.
local PROB_COMER = K.ProbComer
local lugaresDe = setmetatable({}, { __mode = "k" }) -- negocio -> { {pos, mira, ocupado} }

local function lugaresParaComer(negocio)
	if lugaresDe[negocio] then return lugaresDe[negocio] end
	local lista = {}
	lugaresDe[negocio] = lista
	local mesa = buscar(negocio, "Mesa__tableros")
	local piso = buscar(negocio, "Piso__base")
	if not mesa or not piso then return lista end
	-- todo menos personas y cosas que se mueven: así las paredes también cuentan
	local fuera = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(fuera, j.Character) end
	end
	for _, nombre in { "Clientes", "Freidoras", "Montana", "MisBunuelos" } do
		local x = negocio:FindFirstChild(nombre)
		if x then table.insert(fuera, x) end
	end
	local filtro = RaycastParams.new()
	filtro.FilterType = Enum.RaycastFilterType.Exclude
	filtro.FilterDescendantsInstances = fuera
	local arriba = mesa.Position.Y + mesa.Size.Y / 2 + 6
	local largo = arriba - (piso.Position.Y - piso.Size.Y / 2) + 2
	local cf, tam = mesa.CFrame, mesa.Size
	local mesas, libres = {}, {}
	for x = -tam.X / 2 - 3, tam.X / 2 + 3, 1.5 do
		for z = -tam.Z / 2 - 3, tam.Z / 2 + 3, 1.5 do
			local p = cf:PointToWorldSpace(Vector3.new(x, 0, z))
			local r = workspace:Raycast(Vector3.new(p.X, arriba, p.Z), Vector3.new(0, -largo, 0), filtro)
			if r and r.Instance == mesa then
				table.insert(mesas, r.Position)
			elseif r and r.Instance == piso then
				table.insert(libres, r.Position)
			end
		end
	end
	for _, punto in libres do
		local cerca, d = nil, 2.5
		for _, m in mesas do
			local dist = (Vector3.new(m.X, punto.Y, m.Z) - punto).Magnitude
			if dist < d then cerca, d = m, dist end
		end
		if cerca then
			-- separados entre sí para que no se amontonen
			local lejos = true
			for _, l in lista do
				if (l.pos - punto).Magnitude < 3 then lejos = false break end
			end
			if lejos then
				table.insert(lista, { pos = punto + Vector3.new(0, 3, 0), mira = Vector3.new(cerca.X, punto.Y + 3, cerca.Z) })
			end
		end
		if #lista >= 10 then break end
	end
	return lista
end

-- el cliente se come un buñuelo al lado de una mesa: mordisco a mordisco y con corazones
local function comer(humano, raiz, cuerpo, lugar, hasta)
	lugar.ocupado = true
	local llego = caminar(humano, raiz, lugar.pos, hasta)
	if llego and cuerpo.Parent then
		raiz.CFrame = CFrame.lookAt(raiz.Position, Vector3.new(lugar.mira.X, raiz.Position.Y, lugar.mira.Z))
		local mano = cuerpo:FindFirstChild("RightHand") or cuerpo:FindFirstChild("Right Arm")
		local bocado
		if mano then
			bocado = Instance.new("Part")
			bocado.Name = "Bocado"
			bocado.Shape = Enum.PartType.Ball
			bocado.Size = Vector3.new(0.9, 0.9, 0.9)
			bocado.Color = Color3.fromHex("C9711F")
			bocado.Material = Enum.Material.SmoothPlastic
			bocado.CanCollide = false
			bocado.CanQuery = false
			bocado.CanTouch = false
			bocado.CastShadow = false
			bocado.Massless = true
			bocado.CFrame = mano.CFrame * CFrame.new(0, -0.6, -0.3)
			local soldar = Instance.new("WeldConstraint")
			soldar.Part0, soldar.Part1 = mano, bocado
			soldar.Parent = bocado
			bocado.Parent = cuerpo
		end
		local cabeza = cuerpo:FindFirstChild("Head")
		for mordisco = 1, 3 do
			task.wait(1.2)
			if not cuerpo.Parent then break end
			if bocado then bocado.Size *= 0.75 end
			if cabeza and mordisco == 3 then celebrarCompra(humano, cabeza) end
		end
		if bocado then bocado:Destroy() end
		task.wait(0.5)
	end
	lugar.ocupado = false
end

-- puesto i de la fila: frente a la caja y hacia atrás a lo largo del mostrador
local function puestoFila(negocio, i)
	local caja = negocio:FindFirstChild("Caja")
	local piso = buscar(negocio, "Piso__base")
	if not caja or not caja.PrimaryPart or not piso then return nil end
	local rel = piso.CFrame:PointToObjectSpace(caja.PrimaryPart.Position)
	local pos = piso.CFrame * Vector3.new(rel.X - (i - 1) * SEPARACION, piso.Size.Y / 2 + 3, rel.Z - 3.6)
	local mira = piso.CFrame * Vector3.new(rel.X - (i - 1) * SEPARACION, piso.Size.Y / 2 + 3, rel.Z)
	return pos, mira
end

-- globo con el pedido y la barra de paciencia
local function globoPedido(cabeza, texto)
	local gui = globo(cabeza, texto)
	gui.Size = UDim2.fromOffset(150, 60)
	gui.StudsOffset = Vector3.new(0, 3.4, 0)
	local fondo = gui:FindFirstChildOfClass("TextLabel")
	fondo.Size = UDim2.new(1, 0, 0, 44)
	local barra = Instance.new("Frame")
	barra.Position = UDim2.new(0.1, 0, 0, 48)
	barra.Size = UDim2.new(0.8, 0, 0, 10)
	barra.BackgroundColor3 = Color3.fromHex("3A2A20")
	barra.Parent = gui
	Instance.new("UICorner", barra).CornerRadius = UDim.new(1, 0)
	local relleno = Instance.new("Frame")
	relleno.Size = UDim2.fromScale(1, 1)
	relleno.BackgroundColor3 = VERDE
	relleno.Parent = barra
	Instance.new("UICorner", relleno).CornerRadius = UDim.new(1, 0)
	return gui, relleno, fondo
end

-- entregar el pedido: el servidor revisa que haya buñuelos y cobra
local function entregar(jugador, c, solo)
	if c.atendido then return end
	local hay = jugador:GetAttribute("Bunuelos")
	if typeof(hay) ~= "number" or hay < c.pide then
		if os.clock() - (c.avisoFalta or 0) > 2 and c.cabeza then
			c.avisoFalta = os.clock()
			mostrarPago(c.cabeza, "¡Faltan buñuelos!", Color3.fromHex("FF8A80"))
		end
		return
	end
	c.atendido = true
	jugador:SetAttribute("Bunuelos", hay - c.pide)
	local pago = c.pide * PRECIO
	local propina = 0
	if not solo and c.queda and c.queda > 1 - PROPINA then
		propina = math.ceil(pago * PROPINA)
	end
	pagarEnCaja:Invoke(jugador, pago + propina)
	jugador:SetAttribute("Ventas", (jugador:GetAttribute("Ventas") or 0) + 1) -- lo escucha Inicio
	if c.cabeza then
		mostrarPago(c.cabeza, propina > 0 and `+{pago + propina} ¡Propina!` or ("+" .. pago), AMARILLO)
		celebrarCompra(c.humano, c.cabeza)
	end
end

local function traerCliente(jugador)
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local acera = negocio and buscar(negocio, "Anden__acera")
	local fila = filas[jugador]
	if not acera or not fila or not puestoFila(negocio, 1) then return end

	activos[jugador] = (activos[jugador] or 0) + 1
	local cuerpo, nombre, esAmigo = crearCuerpo(jugador)
	if not cuerpo or not negocio.Parent then
		if activos[jugador] then activos[jugador] -= 1 end
		if cuerpo then cuerpo:Destroy() end
		return
	end
	local humano = cuerpo:FindFirstChildOfClass("Humanoid")
	local raiz = cuerpo:FindFirstChild("HumanoidRootPart")
	humano.DisplayName = nombre
	if not esAmigo or math.random() < PROB_ATUENDO_AMIGO then
		pcall(Atuendos.vestir, cuerpo) -- si algo falla, el cliente llega sin atuendo
	end
	humano.WalkSpeed = 12
	humano.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject

	-- entra por un extremo de la acera
	local eje = acera.Size.X >= acera.Size.Z and acera.CFrame.RightVector or acera.CFrame.LookVector
	local lado = math.random() < 0.5 and 1 or -1
	local inicio = acera.Position - eje * lado * (math.max(acera.Size.X, acera.Size.Z) / 2 - 2)
		+ Vector3.new(0, acera.Size.Y / 2 + 3, 0)
	cuerpo.Name = "Cliente"
	cuerpo:PivotTo(CFrame.new(inicio))
	local carpeta = negocio:FindFirstChild("Clientes") or Instance.new("Folder")
	carpeta.Name = "Clientes"
	carpeta.Parent = negocio
	cuerpo.Parent = carpeta
	agruparCliente(cuerpo)
	pcall(raiz.SetNetworkOwner, raiz, nil)

	-- cuánto pide: más freidoras y mejores, clientes con más hambre (ver docs/progreso.md)
	local suma = math.clamp(jugador:GetAttribute("SumaNiveles") or 1, 1, 25)
	local pide = math.random(COMPRA_MIN, COMPRA_MAX) * (1 + (suma - 1) * 2)
		* (jugador:GetAttribute("MultEtapa") or 1) -- cada etapa (renacer) vende x1000
	local c = { cuerpo = cuerpo, humano = humano, raiz = raiz, cabeza = cuerpo:FindFirstChild("Head"), pide = pide }
	table.insert(fila, c)

	local hasta = os.clock() + VIDA_MAXIMA
	-- camina hasta el final de la fila (la fila pudo avanzar mientras tanto)
	caminar(humano, raiz, (puestoFila(negocio, #fila)), hasta)

	local boton = Instance.new("ProximityPrompt")
	boton.Name = "Atender"
	boton.ActionText = "Atender"
	boton.ObjectText = `Quiere {pide}`
	boton.HoldDuration = 0
	boton.MaxActivationDistance = 10
	boton.RequiresLineOfSight = false
	boton.Enabled = false
	boton:SetAttribute("SoloDueno", jugador.UserId) -- los demás no lo ven (Avisos.local.luau)
	boton.Parent = raiz
	boton.Triggered:Connect(function(quien)
		if quien == jugador and filas[jugador] and filas[jugador][1] == c then
			entregar(jugador, c, false)
		end
	end)

	local pedido, relleno
	local empezo
	while cuerpo.Parent and jugador.Parent and not c.atendido and os.clock() < hasta do
		local puesto = table.find(fila, c)
		if not puesto then break end
		local pos, mira = puestoFila(negocio, puesto)
		if not pos then break end
		local plano = Vector3.new(pos.X - raiz.Position.X, 0, pos.Z - raiz.Position.Z)
		if plano.Magnitude > 1.2 then
			humano:MoveTo(pos)
		end
		-- el primero pide cuando llega (si otro lo empuja un poco, sigue pidiendo)
		if puesto == 1 and (empezo or plano.Magnitude <= 1.2) then
			if not empezo then
				-- llegó a la caja: mira al mostrador y pide
				empezo = os.clock()
				raiz.CFrame = CFrame.lookAt(raiz.Position, Vector3.new(mira.X, raiz.Position.Y, mira.Z))
				if c.cabeza then
					pedido, relleno = globoPedido(c.cabeza, string.format(PIDEN[math.random(#PIDEN)], pide))
				end
				boton.Enabled = true
				-- en el tutorial la guía apunta a este cliente
				if (jugador:GetAttribute("PasoInicio") or 0) == 2 then
					local guia = jugador:FindFirstChild("Objetivo")
					if guia then guia.Value = raiz end
				end
			end
			local enTutorial = (jugador:GetAttribute("PasoInicio") or 0) ~= 0
			c.queda = enTutorial and 1 or math.max(0, 1 - (os.clock() - empezo) / PACIENCIA)
			if relleno then
				relleno.Size = UDim2.fromScale(c.queda, 1)
				relleno.BackgroundColor3 = c.queda > 0.5 and VERDE or c.queda > 0.25 and AMARILLO or ROJO
			end
			if jugador:GetAttribute("Cajero") and os.clock() - empezo > ESPERA_CAJERO then
				entregar(jugador, c, true)
			end
			if c.queda <= 0 then
				if c.cabeza then
					mostrarPago(c.cabeza, "¡Qué demora! Se fue", ROJO)
				end
				break
			end
		end
		task.wait(0.25)
	end
	boton:Destroy()
	if pedido then pedido:Destroy() end
	local i = table.find(fila, c)
	if i then table.remove(fila, i) end
	if activos[jugador] then activos[jugador] -= 1 end

	if cuerpo.Parent and c.atendido then
		task.wait(0.8)
		-- a veces se queda a comer en una mesa (el local se ve vivo)
		if math.random() < PROB_COMER then
			local libres = {}
			for _, l in lugaresParaComer(negocio) do
				if not l.ocupado then table.insert(libres, l) end
			end
			if #libres > 0 then
				comer(humano, raiz, cuerpo, libres[math.random(#libres)], os.clock() + 40)
			end
		end
	end
	if cuerpo.Parent then
		humano.WalkSpeed = c.atendido and 12 or 16
		caminar(humano, raiz, inicio, os.clock() + 30)
	end
	cuerpo:Destroy()
end

local function atender(jugador)
	filas[jugador] = {}
	task.spawn(cargarAmigos, jugador)
	-- el primer cliente llega apenas el jugador frie por primera vez
	while jugador.Parent and not jugador:GetAttribute("YaFrio") do
		task.wait(0.25)
	end
	if not jugador.Parent then return end
	task.spawn(traerCliente, jugador)
	while jugador.Parent do
		task.wait(math.max(2, CADA - (jugador:GetAttribute("NivelMax") or 1)))
		local nivel = jugador:GetAttribute("NivelMax") or 1
		local enTutorial = (jugador:GetAttribute("PasoInicio") or 0) ~= 0
		-- en el tutorial, un cliente a la vez
		local tope = enTutorial and 1 or math.min(K.TopeActivos, MAX_ACTIVOS + nivel // 2)
		if (activos[jugador] or 0) < tope then
			task.spawn(traerCliente, jugador)
		end
	end
end

Players.PlayerAdded:Connect(atender)
for _, jugador in Players:GetPlayers() do
	task.spawn(atender, jugador)
end

Players.PlayerRemoving:Connect(function(jugador)
	amigosDe[jugador] = nil
	activos[jugador] = nil
	filas[jugador] = nil
end)
