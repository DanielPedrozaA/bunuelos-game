-- Objetivos: después del tutorial, siempre hay UNA cosa que hacer, escrita arriba
-- en grande con su barra de avance. Cuando ya se puede hacer (o si es de contar),
-- la guía dorada (Guia.local.luau) señala dónde. Al cumplirlo hay premio y fanfarria.
-- La lista sigue la curva de progreso de docs/progreso.md (minuto 1, 3, 5, 10, 30,
-- 60 y 120). El servidor decide todo; el cliente (Objetivos.local.luau) solo dibuja.
--
-- Atributos del jugador que lee el cliente:
--   Mision (número), MisionTexto, MisionValor, MisionMeta, MisionPremio
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local aviso = ReplicatedStorage:WaitForChild("Aviso") -- Robos.legacy.luau lo crea
local VOLVER_A = 3 -- al renacer se sigue desde "Ten 2 pailas de gas"

local function negocioDe(jugador)
	return workspace:FindFirstChild("Negocio_" .. jugador.UserId)
end

local function attr(jugador, nombre)
	local v = jugador:GetAttribute(nombre)
	return typeof(v) == "number" and v or 0
end

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local PRECIOS = Balance.Freidora.Precios

-- cuántas máquinas de ese nivel o mejores tiene, puestas ("2,1,0,0,0") y guardadas en la bodega
local function cuantasTiene(jugador, nivel)
	local n = 0
	for v in tostring(jugador:GetAttribute("NivelesFreidoras") or ""):gmatch("%d+") do
		if tonumber(v) >= nivel then n += 1 end
	end
	local i = 0
	for v in tostring(jugador:GetAttribute("InvFreidoras") or ""):gmatch("%d+") do
		i += 1
		if i >= nivel then n += tonumber(v) end
	end
	return n
end

local function caja(jugador)
	local negocio = negocioDe(jugador)
	local c = negocio and negocio:FindFirstChild("Caja")
	return c and c.PrimaryPart
end

local function banda(jugador)
	local negocio = negocioDe(jugador)
	local b = negocio and negocio:FindFirstChild("Banda")
	return b and b:FindFirstChild("Cartel", true)
end

local function boveda(jugador)
	local negocio = negocioDe(jugador)
	local b = negocio and negocio:FindFirstChild("Boveda")
	return b and (b.PrimaryPart or b:FindFirstChildWhichIsA("BasePart"))
end

-- contar: avanza con un atributo que sube (desde que empezó el objetivo)
local function contar(texto, atributo, cuantos, premio, donde)
	return { tipo = "contar", texto = texto, atributo = atributo, cuantos = cuantos, premio = premio, donde = donde }
end

-- comprar: listo cuando se cumple; la barra es la plata contra lo que cuesta
local function comprar(texto, listo, costo, donde)
	return { tipo = "comprar", texto = texto, listo = listo, costo = costo, donde = donde }
end

-- comprar una máquina de un nivel: se compra en el libro, así que la guía no señala nada
local function maquina(texto, nivel, cuantas)
	return comprar(texto, function(j) return cuantasTiene(j, nivel) >= cuantas end, function() return PRECIOS[nivel] end)
end

local function costoAttr(nombre)
	return function(j) return j:GetAttribute(nombre) end
end

-- las de la banda se saltan mientras esté desactivada (el índice guardado no cambia)
local function deBanda(mision)
	mision.quitada = not Balance.Banda.Activa
	return mision
end

-- con el cajero automático no hay nada que contratar: se salta (sin quitarla de la lista, para no
-- mover el número de misión de las partidas guardadas)
local function deCajero(mision)
	mision.quitada = Balance.Caja.CajeroAutomatico
	return mision
end

-- la que puso en el tutorial también cuenta
local ponerUna = contar("Pon una freidora", "VecesPuesta", 1, 60)
ponerUna.desdeCero = true

local MISIONES = {
	ponerUna,
	contar("Atiende 5 clientes", "Ventas", 5, 100, caja),
	maquina("Ten 2 pailas de gas", 2, 2),
	maquina("Compra la freidora doble", 3, 1),
	deCajero(comprar("Contrata un cajero", function(j) return j:GetAttribute("Cajero") == true end, costoAttr("CostoCajero"), caja)),
	maquina("Ten 2 freidoras dobles", 3, 2),
	deBanda(comprar("Compra la banda", function(j) return attr(j, "NivelBanda") >= 1 end, costoAttr("CostoBanda"), banda)),
	maquina("Compra la freidora industrial", 4, 1),
	comprar("Protege tus buñuelos: la bóveda", function(j) return attr(j, "Boveda") >= 1 end, costoAttr("CostoBoveda"), boveda),
	maquina("Ten 2 freidoras industriales", 4, 2),
	maquina("¡Compra la mega freidora dorada!", 5, 1),
	deBanda(comprar("Banda nivel 2", function(j) return attr(j, "NivelBanda") >= 2 end, costoAttr("CostoBanda"), banda)),
	maquina("Ten 2 mega freidoras doradas", 5, 2),
	deBanda(comprar("Banda nivel 3", function(j) return attr(j, "NivelBanda") >= 3 end, costoAttr("CostoBanda"), banda)),
	maquina("¡Cocina de oro! 5 mega freidoras", 5, 5),
	comprar("¡Renace! Empieza más grande", function(j) return attr(j, "Etapa") > (j:GetAttribute("MisionBase") or 1) end,
		costoAttr("CostoRenacer")),
}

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

local estado = {} -- jugador -> { premio, costo }

local function empezarMision(jugador, i)
	while MISIONES[i] and MISIONES[i].quitada do i += 1 end
	if i > #MISIONES then i = VOLVER_A end
	local m = MISIONES[i]
	jugador:SetAttribute("Mision", i)
	if m.tipo == "contar" then
		jugador:SetAttribute("MisionBase", m.desdeCero and 0 or attr(jugador, m.atributo))
	elseif m.texto:find("Renace") then
		jugador:SetAttribute("MisionBase", math.max(1, attr(jugador, "Etapa")))
	end
	jugador:SetAttribute("MisionTexto", m.texto)
	estado[jugador] = {}
end

local function cumplir(jugador, m)
	local e = estado[jugador] or {}
	-- premio: lo de contar es fijo; lo de comprar devuelve un 20% de lo que costó
	local premio = m.premio or math.max(50, math.floor((e.costo or 0) * 0.2 / 10) * 10)
	premio *= m.premio and (jugador:GetAttribute("MultEtapa") or 1) or 1
	jugador:SetAttribute("Plata", attr(jugador, "Plata") + premio)
	aviso:FireClient(jugador, `¡Objetivo cumplido! +{corto(premio)}`, "FFD36B")
	empezarMision(jugador, (jugador:GetAttribute("Mision") or 1) + 1)
end

local function revisar(jugador)
	if (jugador:GetAttribute("PasoInicio") or 1) ~= 0 then return end
	local i = jugador:GetAttribute("Mision")
	if typeof(i) ~= "number" or not MISIONES[i] then
		empezarMision(jugador, 1)
		i = 1
	end
	local m = MISIONES[i]
	local guia = jugador:FindFirstChild("Objetivo")
	local senalar = false
	if m.tipo == "contar" then
		local hecho = attr(jugador, m.atributo) - (jugador:GetAttribute("MisionBase") or 0)
		jugador:SetAttribute("MisionValor", math.clamp(hecho, 0, m.cuantos))
		jugador:SetAttribute("MisionMeta", m.cuantos)
		if hecho >= m.cuantos then return cumplir(jugador, m) end
		senalar = true
	else
		if m.listo(jugador) then return cumplir(jugador, m) end
		local costo = m.costo(jugador)
		if typeof(costo) == "number" then
			estado[jugador] = estado[jugador] or {}
			estado[jugador].costo = costo
			jugador:SetAttribute("MisionValor", math.min(attr(jugador, "Plata"), costo))
			jugador:SetAttribute("MisionMeta", costo)
			-- la guía solo aparece cuando ya alcanza: así no estorba mientras junta
			senalar = attr(jugador, "Plata") >= costo
		end
	end
	if guia then
		local donde = senalar and m.donde and m.donde(jugador) or nil
		if guia.Value ~= donde then guia.Value = donde end
	end
end

local function seguir(jugador)
	local datos = ServerStorage:WaitForChild("CargarProgreso"):Invoke(jugador)
	if datos then
		jugador:SetAttribute("Perfectos", tonumber(datos.perfectos) or 0)
		local i = math.floor(tonumber(datos.mision) or 1)
		if MISIONES[i] then empezarMision(jugador, i) end
	end
	while jugador.Parent do
		revisar(jugador)
		task.wait(0.5)
	end
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
Players.PlayerRemoving:Connect(function(jugador) estado[jugador] = nil end)
