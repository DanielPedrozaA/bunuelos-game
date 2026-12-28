-- Colocar freidoras (cliente). Solo dibuja y pide: el servidor valida todo
-- (nivel, inventario, piso, colisión, frecuencia) y decide el resultado.
--
-- 1. Las guardadas (atributo InvFreidoras = "n1,n2,n3,n4,n5") se ponen desde el
--    libro (pestaña Cocina); aquí no hay botón propio.
-- 2. Modo fantasma: un clon de CatalogoFreidoras[nivel] que va donde apunta la
--    CÁMARA (centro de la pantalla): mirar abajo lo acerca, mirar lejos lo aleja,
--    y se apoya sobre el piso o sobre lo sólido que haya (mostrador, vitrina).
--    Rojo si no cabe, verde si cabe: se pintan sus propias piezas (un Highlight no
--    tiñe piezas semitransparentes).
-- 3. Poner: PonerFreidora:FireServer(nivel, cf). Avisos: AvisoFreidora.
--    Mover: IniciarMover(nivel) entra directo al modo fantasma. El libro entra
--    con el BindableEvent ColocacionInputs.EntrarFantasma(nivel).
-- 4. Numerito "+N buñuelos" sobre cada freidora puesta que produce (un solo
--    bucle y un pool de 8 textos).
--
-- Rendimiento (celular barato): un solo clon y una sola conexión por frame,
-- que solo existe mientras el modo está activo; los rayos y la colisión se calculan
-- solo si la cámara, el personaje o el giro cambiaron y a lo mucho 15 veces por
-- segundo; sin física.
-- La regla de choque es la del servidor (ColisionFreidora, copiado a ReplicatedStorage).
-- Prueba de la regla (sin Studio): tools/probar_colision.luau.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local GuiService = game:GetService("GuiService")

local jugador = Players.LocalPlayer

-- ===== números ajustables =====
local NIVELES = 5
local ALTO_CABEZA = 1.5 -- studs sobre la raíz: desde aquí sale el rayo y se busca el apoyo
local ALCANCE_RAYO = 100 -- studs
local IMAN_RANGO = 1.5 -- studs: pared o máquina más cerca que esto, se pega
local PASO_AJUSTE = 0.15 -- studs: de a cuánto se separa de una pared hasta que cabe
local ALINEAR_RANGO = 3 -- studs: cuánto se corre para quedar en línea con otra máquina
local ALINEAR_VECINA = 2 -- studs: separación máxima para contar a otra máquina como vecina
local ALINEAR_GIRO = math.rad(12) -- si está casi paralela a otra máquina, queda exacta
local MAX_REVISIONES = 15 -- por segundo
local SUAVIZADO = 18 -- más alto = el fantasma sigue más rápido
local GIRO_FINO = math.rad(5) -- un toque en giro fino
local GIRO_VEL = math.rad(70) -- grados por segundo al mantener
local TOQUE_MAX = 0.15 -- menos que esto cuenta como toque, no como mantener
local FANTASMA_TRANSPARENCIA = 0.25 -- más alto y el rojo/verde casi no se ve
local ESCALA_DEFECTO = 0.9 -- si el servidor aún no publica el atributo Escala
local ESPERA = 30 -- segundos esperando lo que crea el servidor
local NUM_RADIO = 40 -- studs: numeritos de producción solo cerca
local NUM_MAX = 8 -- numeritos vivos a la vez
local NUM_CADA = 2 -- segundos entre numeritos

local COLOR_LIBRE = Color3.fromHex("8FE3B0")
local COLOR_MAL = Color3.fromHex("FF5A4F")
local CAFE = Color3.fromHex("3A2A20")
local CREMA = Color3.fromHex("FFF1C9")
local OSCURO = Color3.fromHex("1E1512")
local VERDE = Color3.fromHex("4FB477")
local GRIS = Color3.fromHex("6B5E55")
local DORADO = Color3.fromHex("FFD36B")

-- ===== lo que crea el servidor (si falta, avisa y se apaga solo esa parte) =====
local function esperar(padre, nombre)
	local hijo = padre:WaitForChild(nombre, ESPERA)
	if not hijo then
		warn(("Colocacion: no apareció %s.%s (¿el servidor ya tiene el contrato?)"):format(padre.Name, nombre))
	end
	return hijo
end

local catalogo = esperar(ReplicatedStorage, "CatalogoFreidoras")
local ponerRemoto = esperar(ReplicatedStorage, "PonerFreidora")
local avisoRemoto = esperar(ReplicatedStorage, "AvisoFreidora")
local moverRemoto = esperar(ReplicatedStorage, "IniciarMover")
local moduloColision = esperar(ReplicatedStorage, "ColisionFreidora")
if not catalogo or not ponerRemoto or not moduloColision then
	warn("Colocacion: sin catálogo, PonerFreidora o ColisionFreidora no se puede colocar; el script se detiene.")
	return
end

local Colision = require(moduloColision)
local REDUCCION = catalogo:GetAttribute("Reduccion") or 0.2
local escalaFreidora = catalogo:GetAttribute("Escala")
if typeof(escalaFreidora) ~= "number" then
	warn("Colocacion: CatalogoFreidoras no tiene el atributo Escala; uso " .. ESCALA_DEFECTO)
	escalaFreidora = ESCALA_DEFECTO
end

-- ===== el negocio y su piso =====
local piso = nil
local function obtenerPiso()
	if piso and piso.Parent then return piso end
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	piso = negocio and negocio:FindFirstChild("Piso__base", true) or nil
	return piso
end

-- se define más abajo; se declara aquí para que salir/entrar lo vean
local contextoColocar

-- ===== inventario =====
local inv = table.create(NIVELES, 0)
local function leerInv()
	local texto = jugador:GetAttribute("InvFreidoras")
	local i = 0
	for n = 1, NIVELES do inv[n] = 0 end
	if typeof(texto) == "string" then
		for numero in string.gmatch(texto, "[^,]+") do
			i += 1
			if i > NIVELES then break end
			inv[i] = math.max(0, math.floor(tonumber(numero) or 0))
		end
	end
end
leerInv()

-- ===== pantalla =====
local gui = Instance.new("ScreenGui")
gui.Name = "Colocacion"
gui.ResetOnSpawn = false
gui.DisplayOrder = 5
gui.Parent = jugador:WaitForChild("PlayerGui")

local function estilo(boton, color)
	boton.AutoButtonColor = true
	boton.BackgroundColor3 = color
	boton.Font = Enum.Font.FredokaOne
	boton.TextColor3 = Color3.new(1, 1, 1)
	boton.TextScaled = true
	boton.TextWrapped = true
	boton.Selectable = false
	Instance.new("UICorner", boton).CornerRadius = UDim.new(0, 12)
	local marco = Instance.new("UIStroke")
	marco.Color = CREMA
	marco.Thickness = 2
	marco.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	marco.Parent = boton
	local limite = Instance.new("UITextSizeConstraint")
	limite.MaxTextSize = 22
	limite.MinTextSize = 9
	limite.Parent = boton
	local margen = Instance.new("UIPadding")
	margen.PaddingLeft, margen.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	margen.PaddingTop, margen.PaddingBottom = UDim.new(0, 4), UDim.new(0, 4)
	margen.Parent = boton
end

local function nuevoBoton(texto, color, padre)
	local b = Instance.new("TextButton")
	b.Text = texto
	estilo(b, color)
	b.Parent = padre
	return b
end

-- controles del modo fantasma (abajo al centro)
local controles = Instance.new("Frame")
controles.Name = "Controles"
controles.AnchorPoint = Vector2.new(0.5, 1)
controles.Position = UDim2.new(0.5, 0, 1, -12)
controles.Size = UDim2.new(0.9, 0, 0, 148)
controles.BackgroundTransparency = 1
controles.Visible = false
controles.Parent = gui
do
	local t = Instance.new("UISizeConstraint")
	t.MaxSize = Vector2.new(400, 148)
	t.Parent = controles
end

local estadoTexto = Instance.new("TextLabel")
estadoTexto.BackgroundTransparency = 1
estadoTexto.Size = UDim2.new(1, 0, 0, 30)
estadoTexto.Font = Enum.Font.FredokaOne
estadoTexto.TextScaled = true
estadoTexto.TextColor3 = Color3.new(1, 1, 1)
estadoTexto.Parent = controles
do
	local b = Instance.new("UIStroke")
	b.Thickness = 2.5
	b.Color = OSCURO
	b.Parent = estadoTexto
end

local function fila(y, definiciones)
	local contenedor = Instance.new("Frame")
	contenedor.BackgroundTransparency = 1
	contenedor.Position = UDim2.fromOffset(0, y)
	contenedor.Size = UDim2.new(1, 0, 0, 52)
	contenedor.Parent = controles
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 6)
	l.Parent = contenedor
	local resultado = {}
	for i, d in definiciones do
		local b = nuevoBoton(d[1], d[2], contenedor)
		b.LayoutOrder = i
		local ancho = d[3] or (1 / #definiciones)
		b.Size = UDim2.new(ancho, -6 * (#definiciones - 1) * ancho, 1, 0) -- reparte el ancho y descuenta los huecos
		resultado[i] = b
	end
	return resultado
end

local fila1 = fila(34, { { "Rotar 90°", CAFE }, { "Giro izq.", CAFE }, { "Giro der.", CAFE }, { "Imán: Sí", CAFE } })
local fila2 = fila(94, { { "Cancelar", Color3.fromHex("B5483E"), 0.4 }, { "Poner", GRIS, 0.6 } })
local btnRotar, btnIzq, btnDer, btnIman = fila1[1], fila1[2], fila1[3], fila1[4]
local btnCancelar, btnPoner = fila2[1], fila2[2]

-- aviso corto (abajo en el centro, sobre los controles y la pista del tutorial)
local aviso = Instance.new("TextLabel")
aviso.AnchorPoint = Vector2.new(0.5, 1)
aviso.Position = UDim2.new(0.5, 0, 1, -212)
aviso.Size = UDim2.new(0.8, 0, 0, 36)
aviso.BackgroundTransparency = 1
aviso.Font = Enum.Font.FredokaOne
aviso.TextScaled = true
aviso.TextColor3 = Color3.new(1, 1, 1)
aviso.Visible = false
local guiAviso = Instance.new("ScreenGui")
guiAviso.Name = "ColocacionAviso"
guiAviso.ResetOnSpawn = false
guiAviso.DisplayOrder = 25
guiAviso.Parent = jugador.PlayerGui
aviso.Parent = guiAviso
do
	local b = Instance.new("UIStroke")
	b.Thickness = 3
	b.Color = OSCURO
	b.Parent = aviso
	local t = Instance.new("UITextSizeConstraint")
	t.MaxTextSize = 26
	t.MinTextSize = 10
	t.Parent = aviso
end
local turnoAviso = 0
local function mostrarAviso(texto, color)
	if typeof(texto) ~= "string" or texto == "" then return end
	turnoAviso += 1
	local mio = turnoAviso
	aviso.Text = string.sub(texto, 1, 60)
	aviso.TextColor3 = color or Color3.new(1, 1, 1)
	aviso.Visible = true
	task.delay(2.5, function()
		if turnoAviso == mio then aviso.Visible = false end
	end)
end

-- ===== estado del modo fantasma =====
local activo = false
local nivelActivo = 0
local fantasma = nil
local piezasFantasma = {} -- las piezas visibles del fantasma, las que se pintan
local conexiones = {} -- todo lo que se conecta al entrar, se desconecta al salir
local conexionPaso = nil
local contador = 0 -- cuántas veces se entró (para que un salir viejo no mate uno nuevo)

local cajaOffset = CFrame.new() -- caja de colisión relativa al pivote
local cajaTam = Vector3.one
local giro = 0 -- giro del jugador sobre el piso, en radianes
local yawBase = 0 -- yaw del piso (así 90° queda alineado con las paredes)
local imanEncendido = true
local dirBoton, dirTecla, inicioBoton = 0, 0, 0
local sucio = true
local ultimaRevision = 0
local ultimaCam, ultimaRaiz = CFrame.identity, Vector3.zero
local objetivoCF = nil -- donde debe estar (ya validado por el cálculo)
local actualCF = nil -- donde se dibuja (suavizado)
local ultimoPintado = nil
local estado = "mal" -- "libre" | "choca" | "fuera" | "flota"
local bloqueoHasta = 0 -- contra doble toque en Poner

local paramsRayo = RaycastParams.new() -- imán: solo pega a cosas sólidas
paramsRayo.FilterType = Enum.RaycastFilterType.Exclude
paramsRayo.RespectCanCollide = true

local function filtrar()
	local lista = { fantasma }
	for _, p in Players:GetPlayers() do
		if p.Character then lista[#lista + 1] = p.Character end
	end
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	local clientes = negocio and negocio:FindFirstChild("Clientes")
	if clientes then lista[#lista + 1] = clientes end
	paramsRayo.FilterDescendantsInstances = lista
end

local function textoTecla(base, tecla)
	local preferido = UserInputService.PreferredInput
	if preferido == Enum.PreferredInput.KeyboardAndMouse and tecla.teclado then
		return base .. " (" .. tecla.teclado .. ")"
	elseif preferido == Enum.PreferredInput.Gamepad and tecla.mando then
		return base .. " (" .. tecla.mando .. ")"
	end
	return base
end

-- con control, ButtonA pone la freidora: que no haga además saltar
local saltoApagado = nil -- el Humanoid al que se le apagó el salto
local function permitirSalto()
	if saltoApagado then
		saltoApagado:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		saltoApagado = nil
	end
end
local function ajustarSalto()
	local hum = activo and jugador.Character and jugador.Character:FindFirstChildOfClass("Humanoid")
	if hum and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		saltoApagado = hum
		hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	elseif activo then
		permitirSalto()
	end
end

local function refrescarTextos()
	btnRotar.Text = textoTecla("Rotar 90°", { teclado = "R", mando = "X" })
	btnIzq.Text = textoTecla("Giro izq.", { teclado = "Q", mando = "L1" })
	btnDer.Text = textoTecla("Giro der.", { teclado = "E", mando = "R1" })
	btnIman.Text = textoTecla(imanEncendido and "Imán: Sí" or "Imán: No", { teclado = "G", mando = "Y" })
	btnCancelar.Text = textoTecla("Cancelar", { teclado = "X", mando = "B" })
	btnPoner.Text = textoTecla("Poner", { mando = "A" })
	ajustarSalto()
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refrescarTextos)

local function ponerEstado(nuevo)
	if estado == nuevo then return end
	estado = nuevo
	local libre = nuevo == "libre"
	for _, p in piezasFantasma do
		p.Color = libre and COLOR_LIBRE or COLOR_MAL
	end
	estadoTexto.Text = libre and "Aquí cabe"
		or nuevo == "fuera" and "Fuera del piso"
		or nuevo == "flota" and "Busca algo firme"
		or "Mira un lugar libre"
	estadoTexto.TextColor3 = libre and COLOR_LIBRE or COLOR_MAL
	btnPoner.BackgroundColor3 = libre and VERDE or GRIS
	btnPoner.AutoButtonColor = libre
end

-- ===== cálculo de posición, imán y colisión =====
local function cfCon(pos, yaw)
	return CFrame.new(pos) * CFrame.Angles(0, yaw, 0)
end

-- alinea con la pared o máquina más cercana (dentro de IMAN_RANGO). Devuelve el giro, la
-- dirección hacia ella y cuánto hay de la caja a la superficie; nil si no hay ninguna
local function imantar(pos, yaw)
	local cf = cfCon(pos, yaw)
	local centro = (cf * cajaOffset).Position
	local mitades = { cajaTam.X / 2, cajaTam.X / 2, cajaTam.Z / 2, cajaTam.Z / 2 }
	local dirs = { cf.RightVector, -cf.RightVector, -cf.LookVector, cf.LookVector }
	local mejor, mejorGap, mejorIdx, mejorNormal = nil, math.huge, 0, nil
	for i = 1, 4 do
		local r = workspace:Raycast(centro, dirs[i] * (mitades[i] + IMAN_RANGO), paramsRayo)
		if r and math.abs(r.Normal.Y) < 0.5 then
			local gap = r.Distance - mitades[i]
			if gap < mejorGap then mejor, mejorGap, mejorIdx, mejorNormal = r, gap, i, r.Normal end
		end
	end
	if not mejor then return nil end
	-- girar para que ese lado quede paralelo a la superficie
	local u = Vector3.new(dirs[mejorIdx].X, 0, dirs[mejorIdx].Z).Unit
	local v = Vector3.new(-mejorNormal.X, 0, -mejorNormal.Z).Unit
	local theta = math.atan2(-(u.X * v.Z - u.Z * v.X), u.X * v.X + u.Z * v.Z)
	local yaw2 = yaw + theta
	local cf2 = cfCon(pos, yaw2)
	local centro2 = (cf2 * cajaOffset).Position
	local dirs2 = { cf2.RightVector, -cf2.RightVector, -cf2.LookVector, cf2.LookVector }
	local r2 = workspace:Raycast(centro2, dirs2[mejorIdx] * (mitades[mejorIdx] + IMAN_RANGO), paramsRayo)
	if not r2 then return nil end
	return yaw2, Vector3.new(dirs2[mejorIdx].X, 0, dirs2[mejorIdx].Z).Unit, r2.Distance - mitades[mejorIdx]
end

-- cajas de las freidoras puestas, por nivel: la misma medida que hace el servidor
local cajas = {}
local function cajaDe(nivel)
	local c = cajas[nivel]
	if c then return c end
	local m = catalogo:FindFirstChild(tostring(nivel)):Clone()
	m:ScaleTo(escalaFreidora)
	m:PivotTo(CFrame.identity)
	c = Colision.medirCaja(m, REDUCCION)
	m:Destroy()
	cajas[nivel] = c
	return c
end

-- imán entre máquinas: si hay otra freidora al lado, queda en línea con ella (mismo centro o
-- mismo borde) para poder hacer filas rectas. Primero iguala el giro si va casi paralela;
-- después se corre a lo largo del lado que comparten. Devuelve la posición y el giro nuevos.
local function alinearConVecinas(negocio, pos, yaw, cabe)
	local carpeta = negocio:FindFirstChild("Freidoras")
	if not carpeta then return pos, yaw end
	local vecinas = {}
	for _, f in carpeta:GetChildren() do
		local nivel = f:GetAttribute("Nivel")
		if f:IsA("Model") and nivel then
			local caja = cajaDe(nivel)
			local cf = f:GetPivot()
			table.insert(vecinas, { cf = cf, centro = (cf * caja.offset).Position, hx = caja.size.X / 2, hz = caja.size.Z / 2 })
		end
	end
	if #vecinas == 0 then return pos, yaw end

	-- 1) giro: la vecina más cercana (si va casi paralela, adopta su giro exacto)
	local c0 = (cfCon(pos, yaw) * cajaOffset).Position
	local cercana, mejorD = nil, math.huge
	for _, v in vecinas do
		local d = (Vector3.new(v.centro.X, 0, v.centro.Z) - Vector3.new(c0.X, 0, c0.Z)).Magnitude
		if d < mejorD then cercana, mejorD = v, d end
	end
	local _, yawV = cercana.cf:ToOrientation()
	local resto = (yaw - yawV + math.pi / 4) % (math.pi / 2) - math.pi / 4 -- diferencia en -45°..45°
	if math.abs(resto) <= ALINEAR_GIRO and math.abs(resto) > 1e-4 then
		local nuevoYaw = yaw - resto
		if cabe(pos, nuevoYaw) or not cabe(pos, yaw) then yaw = nuevoYaw end
	end

	-- 2) corrimiento a lo largo de cada eje
	local cf = cfCon(pos, yaw)
	local ejes = { cf.RightVector, cf.LookVector }
	local centro = (cf * cajaOffset).Position
	local mitad = { cajaTam.X / 2, cajaTam.Z / 2 }
	local mejor = { nil, nil } -- corrimiento elegido por eje
	for _, v in vecinas do
		local _, yv = v.cf:ToOrientation()
		local dif = math.abs((yaw - yv + math.pi / 4) % (math.pi / 2) - math.pi / 4)
		if dif < 0.03 then -- paralela
			local delta = v.centro - centro
			local medio, d = {}, {}
			for i = 1, 2 do
				medio[i] = v.hx * math.abs(v.cf.RightVector:Dot(ejes[i])) + v.hz * math.abs(v.cf.LookVector:Dot(ejes[i]))
				d[i] = delta:Dot(ejes[i])
			end
			for i = 1, 2 do
				local otro = 3 - i
				-- vecina "al lado" por el otro eje (casi tocándose): se alinea a lo largo de este
				if math.abs(d[otro]) <= medio[otro] + mitad[otro] + ALINEAR_VECINA then
					for _, corrimiento in { d[i], d[i] + (medio[i] - mitad[i]), d[i] - (medio[i] - mitad[i]) } do
						if math.abs(corrimiento) <= ALINEAR_RANGO
							and (mejor[i] == nil or math.abs(corrimiento) < math.abs(mejor[i])) then
							mejor[i] = corrimiento
						end
					end
				end
			end
		end
	end
	local nueva = pos
	for i = 1, 2 do
		if mejor[i] and math.abs(mejor[i]) > 1e-3 then
			local prueba = nueva + ejes[i] * mejor[i]
			if cabe(prueba, yaw) or not cabe(nueva, yaw) then nueva = prueba end
		end
	end
	return nueva, yaw
end

local function hayChoque(cf)
	local suelo = obtenerPiso()
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	return negocio == nil or Colision.choca(negocio, suelo, cajaDe(nivelActivo), cf, cajaDe, nil, true)
end

-- dónde va el pivote según la cámara: donde el rayo del centro de la pantalla toca el
-- negocio, entre lo más cerca (pegado al personaje) y el alcance máximo
local function puntoCamara(negocio, suelo, raiz, yaw)
	local cam = workspace.CurrentCamera.CFrame
	local mira = cam.LookVector
	local cabeza = raiz.Position + Vector3.new(0, ALTO_CABEZA, 0)
	-- empieza a la altura del personaje: lo que haya entre la cámara y él no cuenta
	local origen = cam.Position + mira * math.max(0, (cabeza - cam.Position):Dot(mira))
	local golpe = Colision.rayo(negocio, origen, mira * ALCANCE_RAYO)
	local punto = golpe and golpe.Position or origen + mira * ALCANCE_RAYO
	local carpeta = negocio:FindFirstChild("Freidoras")
	local encima = golpe ~= nil and golpe.Normal.Y > 0.7 and Colision.sirveDeApoyo(golpe.Instance.Name)
		and not (carpeta and golpe.Instance:IsDescendantOf(carpeta))

	local girada = cfCon(Vector3.zero, yaw)
	local centro = girada * cajaOffset.Position -- del pivote al centro de la caja
	local hx, hz = cajaTam.X / 2, cajaTam.Z / 2

	-- pared, costado u otra máquina: se queda pegado por fuera
	local pared = nil -- normal horizontal de lo que se está mirando, si es una pared
	if golpe and not encima and golpe.Normal.Y <= 0.7 then
		local n = Vector3.new(golpe.Normal.X, 0, golpe.Normal.Z)
		if n.Magnitude > 0.1 then
			n = n.Unit
			pared = n
			local medio = hx * math.abs(n:Dot(girada.RightVector)) + hz * math.abs(n:Dot(girada.LookVector))
			punto += n * (medio - centro:Dot(n) + 0.05)
		end
	end

	-- distancia al personaje, medida sobre el piso
	local yo = suelo.CFrame:PointToObjectSpace(raiz.Position)
	local p = suelo.CFrame:PointToObjectSpace(punto)
	local d = Vector2.new(p.X - yo.X, p.Z - yo.Z)
	local lejos = d.Magnitude
	local haciaDonde = d
	if lejos < 0.1 then
		local frente = suelo.CFrame:VectorToObjectSpace(mira)
		haciaDonde = Vector2.new(frente.X, frente.Z)
	end
	haciaDonde = haciaDonde.Magnitude > 1e-3 and haciaDonde.Unit or Vector2.new(0, -1)
	local rel = suelo.CFrame:ToObjectSpace(girada * cajaOffset)
	local cerca = suelo.CFrame:VectorToObjectSpace(centro)
	local pegada = Colision.distanciaPegada(haciaDonde.X, haciaDonde.Y, cerca.X, cerca.Z, hx, hz,
		math.atan2(-rel.RightVector.Z, rel.RightVector.X))
	local acotada = math.clamp(lejos, pegada, Colision.DIST_MAX)
	if math.abs(acotada - lejos) > 0.01 then
		local q = Vector2.new(yo.X, yo.Z) + haciaDonde * acotada
		punto = suelo.CFrame * Vector3.new(q.X, p.Y, q.Y)
		encima = false
		pared = nil -- ya no queda contra ella
	end

	-- apoyo: la superficie tocada o, si no, lo que haya debajo
	if not encima then
		local desde = Vector3.new(punto.X, cabeza.Y, punto.Z)
		local abajo = Colision.rayo(negocio, desde, Vector3.new(0, -60, 0), true)
		local y = abajo and abajo.Position.Y or suelo.Position.Y + suelo.Size.Y / 2
		punto = Vector3.new(punto.X, y, punto.Z)
	end
	return punto, pared
end

local function evaluar(negocio, suelo, cf)
	local p = suelo.CFrame:PointToObjectSpace(cf.Position)
	if math.abs(p.X) > suelo.Size.X / 2 or math.abs(p.Z) > suelo.Size.Z / 2 then return "fuera" end
	if p.Y - suelo.Size.Y / 2 > Colision.ALTO_MAX or not Colision.apoyo(negocio, cf.Position) then return "flota" end
	return hayChoque(cf) and "choca" or "libre"
end

local function calcular(raiz)
	local suelo = obtenerPiso()
	local negocio = workspace:FindFirstChild("Negocio_" .. jugador.UserId)
	if not suelo or not negocio then
		ponerEstado("fuera")
		return
	end
	filtrar()
	ultimaCam, ultimaRaiz = workspace.CurrentCamera.CFrame, raiz.Position
	local yaw = yawBase + giro
	local pos, pared = puntoCamara(negocio, suelo, raiz, yaw)
	local function cabe(p, y)
		return evaluar(negocio, suelo, cfCon(p, y)) == "libre"
	end
	-- mirando una pared: si algo de abajo sobresale (antepecho de ventana), se separa
	if pared and evaluar(negocio, suelo, cfCon(pos, yaw)) == "choca" then
		local d = Colision.primerLibre(0, Colision.EMPUJE_MAX, PASO_AJUSTE, function(d)
			return cabe(pos + pared * d, yaw)
		end)
		if d then pos += pared * d end
	end
	if imanEncendido then
		local yaw2, hacia, gap = imantar(pos, yaw)
		if yaw2 then
			-- pegado dejando el mismo margen que la regla le quita a la caja; si ahí no cabe,
			-- se devuelve hasta donde sí (entre pegado y libre, gana libre)
			local pegado = gap - REDUCCION
			local d = Colision.primerLibre(pegado, math.min(pegado, 0) - Colision.EMPUJE_MAX, PASO_AJUSTE, function(d)
				return cabe(pos + hacia * d, yaw2)
			end)
			if d then
				pos, yaw = pos + hacia * d, yaw2
			elseif not cabe(pos, yaw) and Colision.apoyo(negocio, pos + hacia * pegado) then
				pos, yaw = pos + hacia * pegado, yaw2 -- no cabe de ninguna forma: rojo y alineado
			end
		end
	end
	if imanEncendido then pos, yaw = alinearConVecinas(negocio, pos, yaw, cabe) end
	objetivoCF = cfCon(pos, yaw)
	if not actualCF then actualCF = objetivoCF end
	ponerEstado(evaluar(negocio, suelo, objetivoCF))
	sucio = false
	ultimaRevision = os.clock()
end

-- ===== modo fantasma =====
local function limpiarFantasma(modelo)
	table.clear(piezasFantasma)
	for _, d in modelo:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanQuery = false
			d.CanTouch = false
			d.CastShadow = false
			if d.Transparency < 1 then -- las invisibles se quedan invisibles
				d.Transparency = FANTASMA_TRANSPARENCIA
				-- que mande Color: sin material con textura ni textura propia
				d.Material = Enum.Material.SmoothPlastic
				d.MaterialVariant = ""
				if d:IsA("MeshPart") then d.TextureID = "" end
				if d:IsA("PartOperation") then d.UsePartColor = true end
				piezasFantasma[#piezasFantasma + 1] = d
			end
		elseif d:IsA("SpecialMesh") then
			d.TextureId = ""
		elseif d:IsA("Script") or d:IsA("LocalScript") or d:IsA("ProximityPrompt") or d:IsA("Sound")
			or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Beam") or d:IsA("Trail")
			or d:IsA("BillboardGui") or d:IsA("SurfaceGui") or d:IsA("Highlight")
			or d:IsA("SurfaceAppearance") or d:IsA("Decal") then
			d:Destroy()
		end
	end
end

local function salir()
	if not activo then return end
	activo = false
	nivelActivo = 0
	contador += 1
	if conexionPaso then conexionPaso:Disconnect() conexionPaso = nil end
	for _, c in conexiones do c:Disconnect() end
	table.clear(conexiones)
	if fantasma then fantasma:Destroy() end
	fantasma = nil
	table.clear(piezasFantasma)
	objetivoCF, actualCF, ultimoPintado = nil, nil, nil
	dirBoton, dirTecla = 0, 0
	controles.Visible = false
	contextoColocar.Enabled = false
	-- un poco después: la misma pulsación que canceló no debe activar un botón ni saltar
	task.delay(0.2, function()
		if activo then return end
		ProximityPromptService.Enabled = true
		permitirSalto()
	end)
end
script.Destroying:Connect(function()
	ProximityPromptService.Enabled = true
	permitirSalto()
end)

local porMover = false -- se entró por "Mover": al confirmarse se sale
local invAlEnviar = nil

local function poner()
	if not activo or os.clock() < bloqueoHasta then return end
	local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
	if not raiz then return end
	if inv[nivelActivo] <= 0 then salir() return end
	calcular(raiz) -- revisar justo ahora, no con lo de hace un rato
	if estado ~= "libre" then
		mostrarAviso(estado == "fuera" and "Fuera del piso"
			or estado == "flota" and "Ponla sobre algo firme" or "Ahí no cabe", COLOR_MAL)
		return
	end
	bloqueoHasta = os.clock() + 0.35 -- un toque = un FireServer
	invAlEnviar = inv[nivelActivo]
	ponerRemoto:FireServer(nivelActivo, objetivoCF)
	sucio = true
end

local function paso(dt)
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not raiz or not hum or hum.Health <= 0 then
		salir()
		return
	end
	-- giro fino mantenido (botón o tecla)
	local dir = 0
	if dirBoton ~= 0 and os.clock() - inicioBoton >= TOQUE_MAX then
		dir = dirBoton
	elseif dirTecla ~= 0 then
		dir = dirTecla
	end
	if dir ~= 0 then
		giro += dir * GIRO_VEL * dt
		sucio = true
	end
	if not sucio then
		local cam = workspace.CurrentCamera.CFrame
		sucio = (raiz.Position - ultimaRaiz).Magnitude > 0.05
			or (cam.Position - ultimaCam.Position).Magnitude > 0.05
			or cam.LookVector:Dot(ultimaCam.LookVector) < 0.99999
	end
	if sucio and os.clock() - ultimaRevision >= 1 / MAX_REVISIONES then calcular(raiz) end
	if not objetivoCF or not fantasma then return end
	-- suavizado
	local alfa = 1 - math.exp(-SUAVIZADO * dt)
	actualCF = actualCF:Lerp(objetivoCF, alfa)
	if (actualCF.Position - objetivoCF.Position).Magnitude < 0.005 then actualCF = objetivoCF end
	if actualCF ~= ultimoPintado then
		fantasma:PivotTo(actualCF)
		ultimoPintado = actualCF
	end
end

local function entrar(nivel, desdeMover)
	if typeof(nivel) ~= "number" then return end
	nivel = math.floor(nivel)
	if nivel < 1 or nivel > NIVELES then return end
	if activo then salir() end
	if inv[nivel] <= 0 then
		mostrarAviso("No tienes esa freidora", COLOR_MAL)
		return
	end
	-- el servidor también lo revisa: aquí se avisa antes de sacar el fantasma
	if (jugador:GetAttribute("Freidoras") or 0) >= (catalogo:GetAttribute("Maximo") or math.huge) then
		mostrarAviso("Cocina llena: guarda una", COLOR_MAL)
		return
	end
	local suelo = obtenerPiso()
	local char = jugador.Character
	local raiz = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local plantilla = catalogo:FindFirstChild(tostring(nivel))
	if not (suelo and raiz and hum and hum.Health > 0 and plantilla) then
		warn("Colocacion: falta el piso, el personaje o el modelo del nivel " .. nivel)
		return
	end

	activo = true
	porMover = desdeMover == true
	invAlEnviar = nil
	GuiService.SelectedObject = nil -- que ButtonA no active además un botón seleccionado
	nivelActivo = nivel
	contador += 1
	local mio = contador

	local clon = plantilla:Clone()
	clon.Name = "FantasmaFreidora"
	limpiarFantasma(clon)
	clon:ScaleTo(escalaFreidora)
	clon:PivotTo(CFrame.new())
	local caja = cajaDe(nivel)
	cajaOffset, cajaTam = caja.offset, caja.size
	clon.Parent = workspace.CurrentCamera
	fantasma = clon

	local _, yaw = suelo.CFrame:ToOrientation()
	yawBase = yaw
	giro = 0
	estado = "mal"
	ponerEstado("choca")
	actualCF, objetivoCF, ultimoPintado = nil, nil, nil
	sucio = true
	bloqueoHasta = os.clock() + 0.25 -- el toque que abrió el modo no pone nada
	controles.Visible = true
	contextoColocar.Enabled = true
	refrescarTextos()
	calcular(raiz)
	-- las teclas del fantasma son las mismas que las de los botones de las freidoras
	ProximityPromptService.Enabled = false
	ajustarSalto()

	-- una sola conexión por frame, solo mientras el modo está activo
	conexionPaso = RunService.RenderStepped:Connect(paso)
	table.insert(conexiones, hum.Died:Connect(function()
		if contador == mio then salir() end
	end))
	table.insert(conexiones, jugador.CharacterRemoving:Connect(function()
		if contador == mio then salir() end
	end))
end

-- ===== botones =====
local function girar90()
	if not activo then return end
	giro += math.rad(90)
	sucio = true
end

local function alternarIman()
	imanEncendido = not imanEncendido
	sucio = true
	refrescarTextos()
end

local entradaGiro = nil -- el dedo o clic que mantiene el giro
local function conectarGiro(boton, dir)
	boton.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dirBoton = dir
			entradaGiro = input
			inicioBoton = os.clock()
		end
	end)
end
-- se suelta donde sea, aunque el dedo haya salido del botón
UserInputService.InputEnded:Connect(function(input)
	if dirBoton == 0 or not entradaGiro then return end
	local tipo = input.UserInputType
	if input ~= entradaGiro and not (tipo == Enum.UserInputType.MouseButton1 and entradaGiro.UserInputType == tipo) then
		return
	end
	if os.clock() - inicioBoton < TOQUE_MAX and activo then
		giro += dirBoton * GIRO_FINO -- un toque = un pasito
		sucio = true
	end
	dirBoton, entradaGiro = 0, nil
end)
conectarGiro(btnIzq, -1)
conectarGiro(btnDer, 1)
btnRotar.Activated:Connect(girar90)
btnIman.Activated:Connect(alternarIman)
btnCancelar.Activated:Connect(salir)
btnPoner.Activated:Connect(poner)

-- ===== teclado y control (Input Action System; solo prendido en modo fantasma) =====
local carpetaInput = Instance.new("Folder")
carpetaInput.Name = "ColocacionInputs"
local entrarFantasma = Instance.new("BindableEvent") -- lo dispara el libro (comprar y "Poner")
entrarFantasma.Name = "EntrarFantasma"
entrarFantasma.Parent = carpetaInput
entrarFantasma.Event:Connect(function(nivel) entrar(nivel) end)
carpetaInput.Parent = ReplicatedStorage
contextoColocar = Instance.new("InputContext")
contextoColocar.Name = "Colocar"
contextoColocar.Priority = 3000
contextoColocar.Sink = true
contextoColocar.Enabled = false
contextoColocar.Parent = carpetaInput

local function accion(nombre, teclas)
	local a = Instance.new("InputAction")
	a.Name = nombre
	a.Type = Enum.InputActionType.Bool
	for _, k in teclas do
		local b = Instance.new("InputBinding")
		b.KeyCode = k
		b.Parent = a
	end
	a.Parent = contextoColocar
	return a
end
accion("Rotar", { Enum.KeyCode.R, Enum.KeyCode.ButtonX }).Pressed:Connect(girar90)
accion("Iman", { Enum.KeyCode.G, Enum.KeyCode.ButtonY }).Pressed:Connect(alternarIman)
accion("Poner", { Enum.KeyCode.Return, Enum.KeyCode.KeypadEnter, Enum.KeyCode.ButtonA }).Pressed:Connect(poner)
accion("Cancelar", { Enum.KeyCode.Escape, Enum.KeyCode.X, Enum.KeyCode.ButtonB }).Pressed:Connect(salir)
accion("GiroIzq", { Enum.KeyCode.Q, Enum.KeyCode.ButtonL1 }).StateChanged:Connect(function(v)
	dirTecla = v and -1 or (dirTecla == -1 and 0 or dirTecla)
end)
accion("GiroDer", { Enum.KeyCode.E, Enum.KeyCode.ButtonR1 }).StateChanged:Connect(function(v)
	dirTecla = v and 1 or (dirTecla == 1 and 0 or dirTecla)
end)
-- clic del mouse para poner (si el clic fue sobre un botón, ya viene procesado y no cuenta)
UserInputService.InputBegan:Connect(function(input, procesado)
	if procesado or not activo then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then poner() end
end)
-- celular: tocar el mundo pone (arrastrar la cámara o tocar un botón no cuenta)
UserInputService.TouchTapInWorld:Connect(function(_, procesado)
	if not procesado and activo then poner() end
end)

-- ===== inventario y avisos del servidor =====
local pendienteMover = nil -- IniciarMover puede llegar antes que el atributo
jugador:GetAttributeChangedSignal("InvFreidoras"):Connect(function()
	leerInv()
	if activo and (inv[nivelActivo] <= 0 or (porMover and invAlEnviar and inv[nivelActivo] < invAlEnviar)) then
		salir() -- ya no quedan de ese nivel, o ya quedó la que se estaba moviendo
	elseif not activo and pendienteMover and inv[pendienteMover] > 0 then
		local nivel = pendienteMover
		pendienteMover = nil
		entrar(nivel, true)
	end
end)
refrescarTextos()

if avisoRemoto then
	avisoRemoto.OnClientEvent:Connect(function(texto)
		mostrarAviso(texto, Color3.new(1, 1, 1))
	end)
end
if moverRemoto then
	moverRemoto.OnClientEvent:Connect(function(nivel)
		if typeof(nivel) ~= "number" then return end
		nivel = math.floor(nivel)
		if nivel < 1 or nivel > NIVELES then return end
		if inv[nivel] > 0 then
			entrar(nivel, true)
		else
			pendienteMover = nivel -- espera a que llegue el inventario nuevo
			task.delay(2, function()
				if pendienteMover == nivel then pendienteMover = nil end
			end)
		end
	end)
end

-- ===== numeritos de producción (un solo bucle, pool fijo) =====
local pool = {}
for i = 1, NUM_MAX do
	local g = Instance.new("BillboardGui")
	g.Name = "NumeritoProduccion"
	g.Size = UDim2.fromOffset(160, 36)
	g.LightInfluence = 0
	g.AlwaysOnTop = false
	g.Active = false
	g.ResetOnSpawn = false
	g.MaxDistance = NUM_RADIO + 10
	g.Enabled = false
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextSize = 24
	t.TextColor3 = DORADO
	t.TextStrokeColor3 = OSCURO
	t.Parent = g
	g.Parent = jugador:WaitForChild("PlayerGui")
	pool[i] = { gui = g, texto = t, token = 0 }
end
local siguiente = 1

local propias = {} -- freidoras puestas del jugador (modelo -> true)
local function vigilar(carpeta)
	local function agregar(m)
		if m:IsA("Model") then propias[m] = true end
	end
	for _, m in carpeta:GetChildren() do agregar(m) end
	carpeta.ChildAdded:Connect(agregar)
	carpeta.ChildRemoved:Connect(function(m) propias[m] = nil end)
end
task.spawn(function()
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, ESPERA * 2)
	local carpeta = negocio and negocio:WaitForChild("Freidoras", ESPERA * 2)
	if not carpeta then
		warn("Colocacion: no encontré Negocio_<id>.Freidoras; sin numeritos de producción.")
		return
	end
	vigilar(carpeta)
end)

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

local function textoBunuelos(n)
	if n == 1 then return "+1 buñuelo" end
	return `+{corto(n)} buñuelos`
end
local pendientes = setmetatable({}, { __mode = "k" }) -- freidora -> fracción que aún no se muestra

local cercanas = {}
local function lanzarNumerito(modelo, cantidad)
	local ancla = modelo.PrimaryPart or modelo:FindFirstChildWhichIsA("BasePart", true)
	if not ancla then return end
	local entrada = pool[siguiente]
	siguiente = siguiente % NUM_MAX + 1
	entrada.token += 1
	local mio = entrada.token
	local cfCaja, tam = modelo:GetBoundingBox()
	local alto = cfCaja.Position.Y + tam.Y / 2 + 1 - ancla.Position.Y
	entrada.texto.Text = textoBunuelos(cantidad)
	entrada.texto.TextTransparency = 0
	entrada.texto.TextStrokeTransparency = 0.3
	entrada.gui.Adornee = ancla
	entrada.gui.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	entrada.gui.Enabled = true
	local info = TweenInfo.new(1.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(entrada.gui, info, { StudsOffsetWorldSpace = Vector3.new(0, alto + 2.5, 0) }):Play()
	local desvanecer = TweenService:Create(entrada.texto, info, { TextTransparency = 1, TextStrokeTransparency = 1 })
	desvanecer.Completed:Once(function()
		if entrada.token == mio then entrada.gui.Enabled = false end
	end)
	desvanecer:Play()
end

task.spawn(function()
	while true do
		task.wait(NUM_CADA)
		local raiz = jugador.Character and jugador.Character:FindFirstChild("HumanoidRootPart")
		if raiz then
			table.clear(cercanas)
			local mult = jugador:GetAttribute("MultProduccion") or 1
			for modelo in propias do
				local porSegundo = modelo:GetAttribute("PorSegundo")
				if typeof(porSegundo) == "number" and porSegundo > 0 and modelo.Parent then
					local d = (modelo:GetPivot().Position - raiz.Position).Magnitude
					if d <= NUM_RADIO then
						local resto, enteros = Colision.acumular(pendientes[modelo] or 0, porSegundo * mult * NUM_CADA)
						pendientes[modelo] = resto
						-- chispas de un solo golpe: se nota que está friendo sola
						local aceite = modelo:FindFirstChild("Aceite")
						local chispas = aceite and aceite:FindFirstChild("Chispas")
						if chispas then chispas:Emit(3) end
						if enteros > 0 then cercanas[#cercanas + 1] = { modelo = modelo, d = d, n = enteros } end
					end
				end
			end
			table.sort(cercanas, function(a, b) return a.d < b.d end)
			for i = 1, math.min(#cercanas, NUM_MAX) do
				lanzarNumerito(cercanas[i].modelo, cercanas[i].n)
			end
		end
	end
end)
