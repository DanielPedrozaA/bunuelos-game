-- Clientes NPC: caminan desde la acera hasta el mostrador, compran buñuelos y se van.
-- Algunos tienen el avatar de amigos del jugador ("¡yo conozco a ese!").
-- El servidor decide cuánto compran y cuánto pagan.
local Players = game:GetService("Players")
local PathfindingService = game:GetService("PathfindingService")

local PRECIO = 10            -- plata por buñuelo
local COMPRA_MIN, COMPRA_MAX = 1, 3
local CADA = 6               -- segundos entre clientes
local MAX_ACTIVOS = 2        -- clientes a la vez por negocio
local PROB_AMIGO = 0.6       -- probabilidad de que el cliente sea un amigo del jugador
local VIDA_MAXIMA = 45       -- segundos; si se enreda en el camino, desaparece

local NOMBRES = {
	"Doña Rosa", "Don Jaime", "Doña Gloria", "Don Chucho", "La seño Marta",
	"El profe Ramiro", "Doña Carmen", "Don Efraín", "La vecina Luz", "Don Álvaro",
}

local amigosDe = {} -- jugador -> lista de { id, nombre }
local activos = {}  -- jugador -> cantidad de clientes caminando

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
			return modelo, amigo.nombre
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

-- punto del lado de los clientes del mostrador (el más cercano a la puerta)
local function puntoMostrador(negocio)
	local mostrador = buscar(negocio, "Madera__mostrador")
	if not mostrador then return nil end
	local puerta = buscar(negocio, "Piedra__escfre0") or buscar(negocio, "Anden__acera")
	local cf, s = mostrador.CFrame, mostrador.Size
	local eje = s.X < s.Z and cf.RightVector or cf.LookVector -- el lado corto del mostrador
	local fondo = (s.X < s.Z and s.X or s.Z) / 2 + 2.5
	local a = cf.Position + eje * fondo
	local b = cf.Position - eje * fondo
	local destino = a
	if puerta and (b - puerta.Position).Magnitude < (a - puerta.Position).Magnitude then
		destino = b
	end
	return Vector3.new(destino.X, cf.Position.Y - s.Y / 2 + 3, destino.Z), cf.Position
end

local function caminar(humano, raiz, destino, hasta)
	local camino = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = true })
	local ok = pcall(camino.ComputeAsync, camino, raiz.Position, destino)
	local puntos
	if ok and camino.Status == Enum.PathStatus.Success then
		puntos = camino:GetWaypoints()
	else
		puntos = { { Position = destino, Action = Enum.PathWaypointAction.Walk } }
	end
	for _, punto in puntos do
		if os.clock() > hasta or not humano.Parent then return false end
		if punto.Action == Enum.PathWaypointAction.Jump then humano.Jump = true end
		humano:MoveTo(punto.Position)
		local llego = false
		local conexion = humano.MoveToFinished:Connect(function() llego = true end)
		local inicio = os.clock()
		while not llego and os.clock() - inicio < 4 and os.clock() <= hasta do
			task.wait(0.1)
		end
		conexion:Disconnect()
	end
	return (raiz.Position - destino).Magnitude < 8
end

-- "+30" que sube encima de la cabeza
local function mostrarPago(cabeza, texto, color)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(160, 50)
	gui.StudsOffset = Vector3.new(0, 2.5, 0)
	gui.AlwaysOnTop = true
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

local function traerCliente(jugador)
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local acera = negocio and buscar(negocio, "Anden__acera")
	if not acera then return end
	local mostrador, centroMostrador = puntoMostrador(negocio)
	if not mostrador then return end

	activos[jugador] = (activos[jugador] or 0) + 1
	local cuerpo, nombre = crearCuerpo(jugador)
	if not cuerpo or not negocio.Parent then
		if activos[jugador] then activos[jugador] -= 1 end
		if cuerpo then cuerpo:Destroy() end
		return
	end
	local humano = cuerpo:FindFirstChildOfClass("Humanoid")
	local raiz = cuerpo:FindFirstChild("HumanoidRootPart")
	humano.DisplayName = nombre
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
	pcall(raiz.SetNetworkOwner, raiz, nil)

	local hasta = os.clock() + VIDA_MAXIMA
	caminar(humano, raiz, mostrador, hasta)
	if cuerpo.Parent then
		raiz.CFrame = CFrame.lookAt(raiz.Position, Vector3.new(centroMostrador.X, raiz.Position.Y, centroMostrador.Z))
		task.wait(0.6)
		-- espera un poco si no hay buñuelos
		local espera = os.clock() + 4
		while (jugador:GetAttribute("Bunuelos") or 0) < 1 and os.clock() < espera and jugador.Parent do
			task.wait(0.25)
		end
		local cabeza = cuerpo:FindFirstChild("Head")
		local hay = jugador:GetAttribute("Bunuelos")
		if jugador.Parent and typeof(hay) == "number" and hay >= 1 then
			local cantidad = math.min(hay, math.random(COMPRA_MIN, COMPRA_MAX))
			local pago = cantidad * PRECIO
			jugador:SetAttribute("Bunuelos", hay - cantidad)
			jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + pago)
			jugador:SetAttribute("Ventas", (jugador:GetAttribute("Ventas") or 0) + 1) -- lo escucha Inicio
			if cabeza then mostrarPago(cabeza, "+" .. pago, Color3.fromHex("FFE066")) end
		elseif cabeza then
			mostrarPago(cabeza, "¡No hay buñuelos!", Color3.fromHex("FF8A80"))
		end
		task.wait(0.8)
		caminar(humano, raiz, inicio, hasta)
	end
	cuerpo:Destroy()
	if activos[jugador] then activos[jugador] -= 1 end
end

local function atender(jugador)
	task.spawn(cargarAmigos, jugador)
	-- el primer cliente llega apenas el jugador frie por primera vez
	while jugador.Parent and not jugador:GetAttribute("YaFrio") do
		task.wait(0.25)
	end
	if not jugador.Parent then return end
	task.spawn(traerCliente, jugador)
	while jugador.Parent do
		task.wait(CADA)
		if (activos[jugador] or 0) < MAX_ACTIVOS and (jugador:GetAttribute("Bunuelos") or 0) > 0 then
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
end)
