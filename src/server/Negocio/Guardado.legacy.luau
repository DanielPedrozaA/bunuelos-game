-- Guarda el progreso del jugador en un DataStore y lo devuelve al volver.
-- Se guarda solo cuando ya terminó el tutorial: plata (con lo que había en la
-- caja), buñuelos, total frito, ventas, cajero, nivel de la banda, el inventario de
-- freidoras guardadas (inv = { n1..n5 }) y cada freidora puesta ({ n = nivel,
-- c = { x, y, z, yaw } }, relativa a Piso__base del negocio). Los guardados viejos
-- traían "p" (el puesto fijo): Freidoras.legacy.luau los sigue leyendo.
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
		jugador:SetAttribute("Cajero", datos.cajero == true or Balance.Caja.CajeroAutomatico) -- partida vieja sin cajero: lo trae de regalo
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

local function redondear(v)
	return math.round(v * 100) / 100
end

-- inventario de freidoras guardadas: el atributo InvFreidoras ("3,0,1,0,0") -> { 3, 0, 1, 0, 0 }
local function inventario(jugador)
	local inv = {}
	local s = jugador:GetAttribute("InvFreidoras")
	if typeof(s) == "string" then
		for v in s:gmatch("%d+") do
			table.insert(inv, math.floor(tonumber(v) or 0))
		end
	end
	-- las de prueba de Studio no se guardan
	local prueba = jugador:GetAttribute("InvPrueba")
	if typeof(prueba) == "string" then
		local i = 0
		for v in prueba:gmatch("%d+") do
			i += 1
			if inv[i] then inv[i] = math.max(0, inv[i] - tonumber(v)) end
		end
	end
	return inv
end

local function foto(jugador)
	if (jugador:GetAttribute("PasoInicio") or 1) ~= 0 then return nil end -- tutorial sin terminar
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local piso = negocio and negocio:FindFirstChild("Piso__base", true)
	if not piso or not negocio:FindFirstChild("Parqueadero") then return nil end
	local datos = {
		v = VERSION,
		plata = numero(jugador:GetAttribute("Plata")) + numero(jugador:GetAttribute("Caja")),
		bunuelos = numero(jugador:GetAttribute("Bunuelos")),
		producidos = numero(jugador:GetAttribute("Producidos")),
		ventas = numero(jugador:GetAttribute("Ventas")),
		cajero = jugador:GetAttribute("Cajero") == true,
		banda = jugador:GetAttribute("BandaGuardada") or 0, -- banda desactivada: no se pierde lo comprado
		etapa = jugador:GetAttribute("Etapa") or 1,
		mision = jugador:GetAttribute("Mision") or 1,
		perfectos = jugador:GetAttribute("Perfectos") or 0,
		boveda = jugador:GetAttribute("Boveda") or 0,
		inv = inventario(jugador),
		freidoras = {},
	}
	local banda = negocio:FindFirstChild("Banda")
	if banda then datos.banda = banda:GetAttribute("Nivel") or 0 end
	local carpeta = negocio:FindFirstChild("Freidoras")
	if carpeta then
		local origen = piso.CFrame
		for _, f in carpeta:GetChildren() do
			if f:IsA("Model") and not f:GetAttribute("DePrueba") then
				local rel = origen:ToObjectSpace(f:GetPivot())
				local _, yaw = rel:ToOrientation() -- giro alrededor de Y
				table.insert(datos.freidoras, {
					n = f:GetAttribute("Nivel") or 1,
					c = { redondear(rel.X), redondear(rel.Y), redondear(rel.Z), math.round(yaw * 1000) / 1000 },
				})
			end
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
