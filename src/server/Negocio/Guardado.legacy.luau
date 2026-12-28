-- Guarda el progreso del jugador en un DataStore y lo devuelve al volver.
-- Se guarda solo cuando ya terminó el tutorial: plata (con lo que había en la
-- caja), buñuelos, total frito, ventas, cajero, nivel de la banda y cada freidora
-- (dónde estaba, girada cómo y en qué nivel, relativo a su lote).
-- Los demás scripts piden los datos con ServerStorage.CargarProgreso:Invoke(jugador):
-- espera a que carguen y devuelve la tabla, o nil si es nuevo o no se pudo leer.
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")

local VERSION = 1
local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local CADA = Balance.Guardado.Cada -- segundos entre guardados automáticos

local ok, almacen = pcall(DataStoreService.GetDataStore, DataStoreService, "Progreso_v1")
if not ok then
	warn("Guardado: sin DataStore (en Studio: Game Settings > Security > API Services)", almacen)
	almacen = nil
end

local cargados = {} -- jugador -> datos | false (nuevo o sin leer)
local sinLeer = {}  -- jugador -> true si la lectura falló: no guardar encima de lo que tenga
local esperando = {} -- jugador -> lista de hilos

local function clave(jugador)
	return "j_" .. jugador.UserId
end

local function cargar(jugador)
	local datos = false
	if almacen then
		for intento = 1, 3 do
			local listo, resultado = pcall(almacen.GetAsync, almacen, clave(jugador))
			if listo then
				if typeof(resultado) == "table" and resultado.v == VERSION then datos = resultado end
				break
			end
			if tostring(resultado):find("Studio access to APIs") then
				-- Studio sin acceso a API Services: jugar como nuevo, sin esperar
				almacen = nil
				break
			end
			warn("Guardado: no se pudo leer, intento", intento, resultado)
			if intento == 3 then sinLeer[jugador] = true end
			task.wait(intento)
		end
	end
	cargados[jugador] = datos
	if datos then
		-- estos los leen otros scripts al armar el negocio
		jugador:SetAttribute("Producidos", datos.producidos or 0)
		jugador:SetAttribute("Ventas", datos.ventas or 0)
		jugador:SetAttribute("Cajero", datos.cajero == true)
		jugador:SetAttribute("YaFrio", true)
	end
	for _, hilo in esperando[jugador] or {} do
		task.spawn(hilo)
	end
	esperando[jugador] = nil
end

local cargarProgreso = Instance.new("BindableFunction")
cargarProgreso.Name = "CargarProgreso"
cargarProgreso.OnInvoke = function(jugador)
	if cargados[jugador] == nil then
		esperando[jugador] = esperando[jugador] or {}
		table.insert(esperando[jugador], coroutine.running())
		coroutine.yield()
	end
	return cargados[jugador] or nil
end
cargarProgreso.Parent = ServerStorage

local function numero(v)
	return typeof(v) == "number" and v == v and v or 0
end

local function foto(jugador)
	if (jugador:GetAttribute("PasoInicio") or 1) ~= 0 then return nil end -- tutorial sin terminar
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local lote = negocio and negocio:FindFirstChild("Parqueadero")
	if not lote then return nil end
	local datos = {
		v = VERSION,
		plata = numero(jugador:GetAttribute("Plata")) + numero(jugador:GetAttribute("Caja")),
		bunuelos = numero(jugador:GetAttribute("Bunuelos")),
		producidos = numero(jugador:GetAttribute("Producidos")),
		ventas = numero(jugador:GetAttribute("Ventas")),
		cajero = jugador:GetAttribute("Cajero") == true,
		banda = 0,
		etapa = jugador:GetAttribute("Etapa") or 1,
		mision = jugador:GetAttribute("Mision") or 1,
		perfectos = jugador:GetAttribute("Perfectos") or 0,
		boveda = jugador:GetAttribute("Boveda") or 0,
		freidoras = {}, -- las puestas en la cocina
		guardadas = {}, -- la bodega: cuántas hay de cada nivel
	}
	for n in tostring(jugador:GetAttribute("FreidorasGuardadas") or ""):gmatch("%d+") do
		table.insert(datos.guardadas, tonumber(n))
	end
	local banda = negocio:FindFirstChild("Banda")
	if banda then datos.banda = banda:GetAttribute("Nivel") or 0 end
	local carpeta = negocio:FindFirstChild("Freidoras")
	if carpeta then
		local origen = lote:GetPivot()
		for _, f in carpeta:GetChildren() do
			local rel = origen:ToObjectSpace(f:GetPivot())
			local _, giro = rel:ToOrientation()
			table.insert(datos.freidoras, {
				x = math.floor(rel.X * 100) / 100,
				y = math.floor(rel.Y * 100) / 100,
				z = math.floor(rel.Z * 100) / 100,
				g = math.floor(giro * 1000) / 1000,
				n = f:GetAttribute("Nivel") or 1,
				p = f:GetAttribute("Puesto"),
			})
		end
	end
	return datos
end

-- la última foto buena: al salir, el negocio puede haberse borrado ya
local ultimaFoto = {}

local function tomarFoto(jugador)
	local datos = foto(jugador)
	if datos then ultimaFoto[jugador] = datos end
	return ultimaFoto[jugador]
end

local function guardar(jugador)
	if not almacen or cargados[jugador] == nil or sinLeer[jugador] then return end
	local datos = tomarFoto(jugador)
	if not datos then return end
	local listo, err = pcall(almacen.SetAsync, almacen, clave(jugador), datos, { jugador.UserId })
	if not listo then warn("Guardado: no se pudo guardar", err) end
end

-- en Studio: ServerStorage.FotoProgreso:Invoke(jugador) muestra lo que se guardaría
if RunService:IsStudio() then
	local probar = Instance.new("BindableFunction")
	probar.Name = "FotoProgreso"
	probar.OnInvoke = foto
	probar.Parent = ServerStorage
end

Players.PlayerAdded:Connect(cargar)
for _, jugador in Players:GetPlayers() do task.spawn(cargar, jugador) end

Players.PlayerRemoving:Connect(function(jugador)
	guardar(jugador)
	cargados[jugador] = nil
	ultimaFoto[jugador] = nil
	sinLeer[jugador] = nil
end)

game:BindToClose(function()
	if RunService:IsStudio() and not almacen then return end
	for _, jugador in Players:GetPlayers() do
		task.spawn(guardar, jugador)
	end
	task.wait(2)
end)

task.spawn(function()
	local vueltas = 0
	while true do
		task.wait(10)
		vueltas += 1
		for _, jugador in Players:GetPlayers() do
			if vueltas % (CADA // 10) == 0 then
				task.spawn(guardar, jugador)
			else
				tomarFoto(jugador)
			end
		end
	end
end)
