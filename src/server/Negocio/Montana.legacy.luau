-- Montaña de buñuelos y metas de producción: la hiperproducción se ve en el mundo.
--
-- Montaña: en el lote, frente al negocio, hay una pila de buñuelos que crece con
-- los que el jugador tiene guardados (atributo "Bunuelos"). Al principio es un
-- buñuelo por buñuelo; con números grandes los buñuelos se hacen más grandes y la
-- pila más alta, así que nunca deja de crecer (con un tope de piezas para que vaya
-- bien en un Android barato).
--
-- Metas: cada vez que el total frito ("Producidos") pasa 100, 1.000, 10.000...
-- cae del cielo un buñuelo gigante sobre la montaña, llueven buñuelos, sale un
-- letrero grande y el jugador recibe un premio en plata.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local MAX_PIEZAS = 220            -- tope de buñuelos visibles en la montaña
local UNO_A_UNO = 60              -- hasta aquí, un buñuelo visible por buñuelo guardado
local LUGAR = Vector3.new(28, 0, -30) -- desde la acera: en el parqueadero, a la vista al aparecer
local PREMIO_POR_META = 1         -- plata del premio por cada buñuelo de la meta (100 -> 100)
local CAIDAS_POR_CAMBIO = 4       -- buñuelos que caen animados en cada aumento

local MASAS = {
	Color3.fromHex("C9711F"), Color3.fromHex("D9822B"), Color3.fromHex("B8641A"), Color3.fromHex("E39A3B"),
}

local DORADO = Color3.fromHex("FFD36B")
local CONTORNO = Color3.fromHex("1E1512")

-- 1234567 -> "1,23M"; 12345 -> "12,3K"; 999 -> "999"
local UNIDADES = { { 1e18, "Qi" }, { 1e15, "Qa" }, { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e3, "K" } }
local function corto(n)
	n = math.floor(n)
	for _, u in UNIDADES do
		if n >= u[1] then
			local v = n / u[1]
			local s = v >= 100 and string.format("%d", v) or v >= 10 and string.format("%.1f", v) or string.format("%.2f", v)
			s = s:gsub("%.?0+$", ""):gsub("%.", ",")
			return s .. u[2]
		end
	end
	return tostring(n)
end

-- cuántos buñuelos se ven y de qué tamaño, según cuántos tiene guardados
local function forma(cantidad)
	cantidad = math.max(0, math.floor(cantidad))
	local visibles
	if cantidad <= UNO_A_UNO then
		visibles = cantidad
	else
		-- crece con el logaritmo: 600 -> ~110, 6.000 -> ~160, 60.000 -> ~210
		visibles = math.min(MAX_PIEZAS, math.floor(UNO_A_UNO + 50 * math.log10(cantidad / UNO_A_UNO)))
	end
	-- desde 1.000 los buñuelos crecen: la montaña sigue subiendo aunque no haya más piezas
	local tam = 1.1 * (1 + 0.35 * math.max(0, math.log10(math.max(cantidad, 1)) - 3))
	tam = math.min(tam, 2.6) -- más grande tapa el lote; desde ahí crece solo el número
	return visibles, math.floor(tam * 4 + 0.5) / 4
end

-- puestos de la pila (en unidades de un buñuelo): capas de girasol, cada una más chica
local PUESTOS = {}
do
	local angulo = math.pi * (3 - math.sqrt(5))
	local capa = 0
	while #PUESTOS < MAX_PIEZAS do
		local radio = math.max(0, 6.5 - capa * 0.85)
		local cupo = math.max(1, math.floor(radio * radio * 0.9))
		for i = 0, cupo - 1 do
			if #PUESTOS >= MAX_PIEZAS then break end
			local r = radio * math.sqrt((i + 0.5) / cupo)
			local a = i * angulo + capa * 1.7
			table.insert(PUESTOS, Vector3.new(r * math.cos(a), 0.5 + capa * 0.78, r * math.sin(a)))
		end
		capa += 1
	end
	-- ordenar como un cono que crece: primero el centro y la punta, después los bordes,
	-- así hasta 10 buñuelos ya se ven como una pilita y no regados
	local function clave(v)
		return Vector2.new(v.X, v.Z).Magnitude + (v.Y - 0.5) / 0.78 * 0.85
	end
	table.sort(PUESTOS, function(a, b) return clave(a) < clave(b) end)
end

local function letrero(adornee, alto, ancho, altoPx)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(ancho, altoPx)
	b.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	b.LightInfluence = 0
	b.MaxDistance = 250
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = DORADO
	l.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Color = CONTORNO
	borde.Thickness = 3
	borde.Parent = l
	b.Parent = adornee
	return b, l
end

local function bola(tam, color)
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(tam, tam, tam)
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CastShadow = false
	return p
end

local function montar(jugador, negocio)
	local acera = negocio:FindFirstChild("Anden__acera", true)
	local lote = negocio:FindFirstChild("Parqueadero")
	if not acera or not lote then return end
	local giro = lote:GetPivot().Rotation
	local base = CFrame.new(acera.Position + giro:VectorToWorldSpace(LUGAR)) * giro
	base = base - Vector3.new(0, acera.Size.Y / 2, 0)

	local montana = Instance.new("Model")
	montana.Name = "Montana"
	local centro = Instance.new("Part")
	centro.Name = "Centro"
	centro.Anchored = true
	centro.CanCollide = false
	centro.CanQuery = true -- así el lote no deja poner una freidora encima de la montaña
	centro.Transparency = 1
	centro.Size = Vector3.new(14, 1, 14)
	centro.CFrame = base * CFrame.new(0, 0.5, 0)
	centro.Parent = montana
	montana.PrimaryPart = centro
	montana.Parent = negocio

	local cartel, texto = letrero(centro, 4, 220, 54)

	local piezas = {}
	local tamActual = 0
	local mostrado = 0

	local function puesto(i, tam)
		local p = PUESTOS[i]
		return base * CFrame.new(p * tam)
	end

	local function actualizar()
		local cantidad = jugador:GetAttribute("Bunuelos") or 0
		local visibles, tam = forma(cantidad)
		if tam ~= tamActual then
			-- cambió el tamaño: se rearma completa
			for _, p in piezas do p:Destroy() end
			table.clear(piezas)
			tamActual = tam
		end
		local antes = #piezas
		-- quitar las de arriba si se vendieron
		for i = antes, visibles + 1, -1 do
			piezas[i]:Destroy()
			piezas[i] = nil
		end
		-- agregar: las últimas caen desde arriba
		for i = antes + 1, visibles do
			local b = bola(tam * (0.9 + 0.2 * ((i * 7919) % 10) / 10), MASAS[(i % #MASAS) + 1])
			local destino = puesto(i, tam)
			if visibles - i < CAIDAS_POR_CAMBIO and cantidad > mostrado then
				b.CFrame = destino + Vector3.new(0, 14 + tam * 4, 0)
				b.Parent = montana
				TweenService:Create(b, TweenInfo.new(0.55 + (i % 3) * 0.08, Enum.EasingStyle.Bounce), { CFrame = destino }):Play()
			else
				b.CFrame = destino
				b.Parent = montana
			end
			piezas[i] = b
		end
		mostrado = cantidad
		-- el letrero va encima de la cima
		local cima = visibles > 0 and PUESTOS[visibles].Y * tam or 0
		cartel.StudsOffsetWorldSpace = Vector3.new(0, cima + tam + 2.5, 0)
		cartel.Enabled = cantidad > 0
		texto.Text = corto(cantidad)
	end

	jugador:GetAttributeChangedSignal("Bunuelos"):Connect(actualizar)
	actualizar()
	return montana, centro
end

-- metas: buñuelo gigante del cielo + lluvia de buñuelos + premio
local function celebrarMeta(jugador, negocio, meta)
	local montana = negocio:FindFirstChild("Montana")
	local centro = montana and montana:FindFirstChild("Centro")
	if not centro then return end
	local arriba = centro.Position + Vector3.new(0, 70, 0)

	-- 1. el buñuelo gigante cae y rebota
	local gigante = bola(9, Color3.fromHex("D9822B"))
	gigante.Name = "BunueloGigante"
	gigante.Material = Enum.Material.SmoothPlastic
	gigante.CFrame = CFrame.new(arriba)
	local brillo = Instance.new("Highlight")
	brillo.FillColor = DORADO
	brillo.FillTransparency = 0.85
	brillo.OutlineColor = Color3.new(1, 1, 1)
	brillo.Parent = gigante
	local luz = Instance.new("PointLight")
	luz.Color = DORADO
	luz.Range = 30
	luz.Brightness = 1.5
	luz.Parent = gigante
	gigante.Parent = workspace
	local suelo = centro.Position + Vector3.new(0, 9, 0)
	local caer = TweenService:Create(gigante, TweenInfo.new(1.1, Enum.EasingStyle.Bounce), { CFrame = CFrame.new(suelo) })
	caer:Play()

	-- 2. lluvia de buñuelos alrededor
	for i = 1, 30 do
		task.delay(i * 0.05, function()
			-- anclados y sin choque: caen rebotando hasta el suelo sin empujar a nadie
			local b = bola(1.1, MASAS[(i % #MASAS) + 1])
			b.CanQuery = false
			local x, z = math.random(-16, 16), math.random(-16, 16)
			local abajo = centro.Position + Vector3.new(x, 0.1, z)
			b.CFrame = CFrame.new(abajo + Vector3.new(0, 45 + math.random(0, 15), 0))
			b.Parent = workspace
			TweenService:Create(b, TweenInfo.new(1 + math.random() * 0.4, Enum.EasingStyle.Bounce), { CFrame = CFrame.new(abajo) }):Play()
			task.delay(3, function()
				TweenService:Create(b, TweenInfo.new(0.4), { Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
			end)
			Debris:AddItem(b, 3.5)
		end)
	end

	-- 3. confeti y letrero grande cuando aterriza
	task.delay(0.6, function()
		local confeti = Instance.new("ParticleEmitter")
		confeti.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("FF5A5A")),
			ColorSequenceKeypoint.new(0.33, DORADO),
			ColorSequenceKeypoint.new(0.66, Color3.fromHex("5AD17A")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("5AB4FF")),
		})
		confeti.Rate = 0
		confeti.Lifetime = NumberRange.new(1.5, 2.5)
		confeti.Speed = NumberRange.new(25, 40)
		confeti.SpreadAngle = Vector2.new(60, 60)
		confeti.EmissionDirection = Enum.NormalId.Top
		confeti.Acceleration = Vector3.new(0, -35, 0)
		confeti.Drag = 1.2
		confeti.Rotation = NumberRange.new(0, 360)
		confeti.RotSpeed = NumberRange.new(-300, 300)
		confeti.Size = NumberSequence.new(0.6)
		confeti.Parent = gigante
		confeti:Emit(120)
		local cartel, texto = letrero(gigante, 7, 420, 90)
		texto.Text = `¡{corto(meta)} BUÑUELOS FRITOS!`
		local escala = Instance.new("UIScale")
		escala.Scale = 0.2
		escala.Parent = texto
		TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		local premio = meta * PREMIO_POR_META
		jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + premio)
		local _, texto2 = letrero(gigante, 5.5, 260, 44)
		texto2.TextColor3 = Color3.new(1, 1, 1)
		texto2.Text = `+{corto(premio)} de plata`
	end)

	-- 4. el gigante se encoge y se va
	task.delay(4.5, function()
		TweenService:Create(gigante, TweenInfo.new(0.6, Enum.EasingStyle.Back, Enum.EasingDirection.In), { Size = Vector3.new(0.1, 0.1, 0.1) }):Play()
	end)
	Debris:AddItem(gigante, 5.2)
end

local function seguir(jugador)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	while jugador.Parent and jugador:GetAttribute("Bunuelos") == nil do task.wait(0.2) end
	if not jugador.Parent then return end
	montar(jugador, negocio)

	-- "Producidos": todo lo que ha frito (sube cuando suben los buñuelos; vender no lo baja)
	jugador:SetAttribute("Producidos", jugador:GetAttribute("Producidos") or 0)
	local anterior = jugador:GetAttribute("Bunuelos") or 0
	local siguiente = 100
	while siguiente <= (jugador:GetAttribute("Producidos") or 0) do siguiente *= 10 end
	jugador:GetAttributeChangedSignal("Bunuelos"):Connect(function()
		local ahora = jugador:GetAttribute("Bunuelos") or 0
		if ahora > anterior then
			local total = (jugador:GetAttribute("Producidos") or 0) + (ahora - anterior)
			jugador:SetAttribute("Producidos", total)
			while total >= siguiente do
				celebrarMeta(jugador, negocio, siguiente)
				siguiente *= 10
			end
		end
		anterior = ahora
	end)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do
	task.spawn(seguir, jugador)
end
