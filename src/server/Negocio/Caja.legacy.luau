-- Caja registradora: después del tutorial los clientes pagan en la caja del
-- mostrador y la plata se apila ahí. El jugador la cobra tocando la caja (o
-- pasando por encima). Cobrar a mano al principio; contratar un cajero la
-- automatiza (como las freidoras: automatizar se gana).
-- Durante el tutorial la plata va directo al jugador, para no enseñar dos cosas
-- a la vez. Clientes.legacy.luau llama a ServerStorage.PagarEnCaja.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local COSTO_CAJERO = 2000
local MAX_MONEDAS = 24 -- monedas visibles en la pila (tope para celular)
local DORADO = Color3.fromHex("FFD36B")
local CONTORNO = Color3.fromHex("1E1512")

local cajas = {} -- jugador -> { modelo, cuerpo, pila, texto, monedas = {} }

local function corto(n)
	n = math.floor(n)
	for _, u in { { 1e12, "T" }, { 1e9, "B" }, { 1e6, "M" }, { 1e4, "K" } } do
		if n >= u[1] then
			local v = n / u[1]
			local t = v >= 100 and string.format("%d", v) or v >= 10 and string.format("%.1f", v) or string.format("%.2f", v)
			return (t:gsub("%.?0+$", ""):gsub("%.", ",")) .. u[2]
		end
	end
	local t = tostring(n):reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (t:gsub("^%.", ""))
end

local function buscar(modelo, nombre)
	local exacta = modelo:FindFirstChild(nombre, true)
	if exacta then return exacta end
	for _, parte in modelo:GetDescendants() do
		if parte:IsA("BasePart") and parte.Name:sub(1, #nombre) == nombre then return parte end
	end
	return nil
end

local function pieza(padre, nombre, tam, cf, color, forma, material)
	local p = Instance.new("Part")
	p.Name = nombre
	if forma then p.Shape = forma end
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Parent = padre
	return p
end

local function letrero(adornee, alto, ancho, altoPx, color)
	local b = Instance.new("BillboardGui")
	b.Adornee = adornee
	b.Size = UDim2.fromOffset(ancho, altoPx)
	b.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	b.LightInfluence = 0
	b.MaxDistance = 120
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.FredokaOne
	l.TextScaled = true
	l.TextColor3 = color or DORADO
	l.Parent = b
	local borde = Instance.new("UIStroke")
	borde.Color = CONTORNO
	borde.Thickness = 3
	borde.Parent = l
	b.Parent = adornee
	return b, l
end

-- dónde va la caja: en el mostrador, en la punta donde paran los clientes
local function lugarCaja(negocio)
	local mostrador = buscar(negocio, "Madera__mostrador")
	local tope = buscar(negocio, "Metal__tope") or mostrador
	if not mostrador then return nil end
	local puerta = buscar(negocio, "Piedra__escfre0") or buscar(negocio, "Anden__acera")
	local cf, s = mostrador.CFrame, mostrador.Size
	local largoX = s.X >= s.Z
	local eje = largoX and cf.RightVector or cf.LookVector
	local largo = math.max(s.X, s.Z)
	local a = cf.Position + eje * (largo / 2 - 1.8)
	local b = cf.Position - eje * (largo / 2 - 1.8)
	local punto = a
	if puerta and (b - puerta.Position).Magnitude < (a - puerta.Position).Magnitude then punto = b end
	local arriba = tope.Position.Y + tope.Size.Y / 2
	return CFrame.new(Vector3.new(punto.X, arriba, punto.Z)) * cf.Rotation
end

local cobrar, contratar

local function armar(jugador, negocio)
	local base = lugarCaja(negocio)
	if not base then return end
	local modelo = Instance.new("Model")
	modelo.Name = "Caja"
	local cuerpo = pieza(modelo, "Cuerpo", Vector3.new(2.7, 1.6, 2.1), base * CFrame.new(0, 0.8, 0), Color3.fromHex("E23B3B"))
	pieza(modelo, "Pantalla", Vector3.new(1.8, 1.05, 0.2), base * CFrame.new(0, 2.15, 0.45) * CFrame.Angles(math.rad(-15), 0, 0),
		Color3.fromHex("7CFF6B"), nil, Enum.Material.Neon)
	pieza(modelo, "Teclas", Vector3.new(2.1, 0.2, 0.9), base * CFrame.new(0, 1.7, -0.45), Color3.fromHex("FFF6E5"))
	pieza(modelo, "Cajon", Vector3.new(2.9, 0.5, 2.3), base * CFrame.new(0, 0.25, 0), Color3.fromHex("2B2B2B"))
	local pila = pieza(modelo, "Pila", Vector3.new(0.2, 0.2, 0.2), base * CFrame.new(2.4, 0, 0), DORADO)
	pila.Transparency = 1
	-- zona invisible grande: tocarla o pasar por encima cobra (fácil para un niño)
	local zona = pieza(modelo, "Zona", Vector3.new(5, 6, 5), base * CFrame.new(0, 1, 0), DORADO)
	zona.Transparency = 1
	zona.CanTouch = true
	modelo.PrimaryPart = cuerpo
	modelo.Parent = negocio

	local cartel, texto = letrero(cuerpo, 4, 180, 48)
	cartel.Enabled = false

	local boton = Instance.new("ProximityPrompt")
	boton.Name = "Cobrar"
	boton.ActionText = "Cobrar"
	boton.ObjectText = "Caja"
	boton.HoldDuration = 0
	boton.MaxActivationDistance = 12
	boton.RequiresLineOfSight = false
	boton.Enabled = false
	boton.Parent = cuerpo
	boton.Triggered:Connect(function(quien) if quien == jugador then cobrar(jugador) end end)

	local cajero = Instance.new("ProximityPrompt")
	cajero.Name = "Cajero"
	cajero.ActionText = `Contratar cajero: {corto(COSTO_CAJERO)}`
	cajero.ObjectText = "Cobra solo"
	cajero.KeyboardKeyCode = Enum.KeyCode.F
	cajero.GamepadKeyCode = Enum.KeyCode.ButtonY
	cajero.HoldDuration = 0
	cajero.MaxActivationDistance = 12
	cajero.RequiresLineOfSight = false
	cajero.UIOffset = Vector2.new(0, 70)
	cajero.Enabled = false
	cajero.Parent = cuerpo
	cajero.Triggered:Connect(function(quien) if quien == jugador then contratar(jugador) end end)

	zona.Touched:Connect(function(otro)
		local p = Players:GetPlayerFromCharacter(otro.Parent)
		if p == jugador then cobrar(jugador) end
	end)

	cajas[jugador] = { modelo = modelo, cuerpo = cuerpo, pila = pila, cartel = cartel, texto = texto,
		boton = boton, cajero = cajero, monedas = {} }
end

local function refrescar(jugador)
	local c = cajas[jugador]
	if not c then return end
	local monto = jugador:GetAttribute("Caja") or 0
	local auto = jugador:GetAttribute("Cajero") == true
	c.cartel.Enabled = monto > 0
	c.texto.Text = corto(monto)
	c.boton.Enabled = monto > 0
	c.cajero.Enabled = not auto and (jugador:GetAttribute("PasoInicio") or 0) == 0
	-- pila de monedas: crece con el logaritmo del monto, con tope
	local quiero = monto <= 0 and 0 or math.min(MAX_MONEDAS, math.floor(3 + 5 * math.log10(monto)))
	for i = #c.monedas, quiero + 1, -1 do
		c.monedas[i]:Destroy()
		c.monedas[i] = nil
	end
	for i = #c.monedas + 1, quiero do
		local torre = (i - 1) % 3
		local alto = (i - 1) // 3
		local m = pieza(c.modelo, "Moneda", Vector3.new(0.18, 0.75, 0.75),
			c.pila.CFrame * CFrame.new((torre - 1) * 0.55, 0.1 + alto * 0.2, (torre == 1) and 0.35 or 0) * CFrame.Angles(0, 0, math.rad(90)),
			DORADO, Enum.PartType.Cylinder, Enum.Material.Foil)
		m.CanQuery = false
		m.CanTouch = false
		c.monedas[i] = m
	end
end

local ultimoCobro = {}
cobrar = function(jugador)
	if os.clock() - (ultimoCobro[jugador] or 0) < 0.5 then return end
	local monto = jugador:GetAttribute("Caja") or 0
	if monto <= 0 then return end
	ultimoCobro[jugador] = os.clock()
	jugador:SetAttribute("Caja", 0)
	jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + monto)
	local c = cajas[jugador]
	if not c then return end
	-- monedas que saltan de la caja y "+120" grande
	for i = 1, 10 do
		local m = pieza(workspace, "MonedaVolando", Vector3.new(0.18, 0.7, 0.7), c.cuerpo.CFrame * CFrame.new(0, 1, 0),
			DORADO, Enum.PartType.Cylinder, Enum.Material.Foil)
		m.CanQuery = false
		m.CanTouch = false
		local destino = c.cuerpo.CFrame * CFrame.new(math.random(-30, 30) / 10, 5 + math.random() * 3, math.random(-30, 30) / 10)
		TweenService:Create(m, TweenInfo.new(0.5 + i * 0.03, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{ CFrame = destino * CFrame.Angles(0, math.random() * 6, math.rad(90)), Size = Vector3.new(0.05, 0.2, 0.2) }):Play()
		Debris:AddItem(m, 0.7)
	end
	local b, l = letrero(c.cuerpo, 4.5, 220, 56, Color3.fromHex("7CFF6B"))
	l.Text = "+" .. corto(monto)
	TweenService:Create(b, TweenInfo.new(1.2), { StudsOffsetWorldSpace = Vector3.new(0, 7, 0) }):Play()
	TweenService:Create(l, TweenInfo.new(1.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1 }):Play()
	Debris:AddItem(b, 1.3)
end

contratar = function(jugador)
	if jugador:GetAttribute("Cajero") then return end
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < COSTO_CAJERO then
		local c = cajas[jugador]
		if c then
			local b, l = letrero(c.cuerpo, 4.5, 220, 40, Color3.fromHex("FF8A80"))
			l.Text = `Te faltan {corto(COSTO_CAJERO - (plata or 0))}`
			Debris:AddItem(b, 1.5)
		end
		return
	end
	jugador:SetAttribute("Plata", plata - COSTO_CAJERO)
	jugador:SetAttribute("Cajero", true)
	cobrar(jugador) -- lo que había, de una
	local c = cajas[jugador]
	if c then
		local b, l = letrero(c.cuerpo, 5.5, 300, 56)
		l.Text = "¡CAJERO CONTRATADO!"
		Debris:AddItem(b, 2.5)
		-- gorrita del cajero encima de la caja, para que se vea que ya cobra solo
		pieza(c.modelo, "Gorra", Vector3.new(0.5, 1.3, 1.3), c.cuerpo.CFrame * CFrame.new(-0.4, 2.1, 0.4) * CFrame.Angles(0, 0, math.rad(90)),
			Color3.fromHex("2F80ED"), Enum.PartType.Cylinder)
	end
	refrescar(jugador)
end

-- lo usa Clientes.legacy.luau: decide si la plata va a la caja o directo al jugador
local pagar = Instance.new("BindableFunction")
pagar.Name = "PagarEnCaja"
pagar.Parent = ServerStorage
pagar.OnInvoke = function(jugador, monto)
	if typeof(monto) ~= "number" or monto <= 0 then return end
	local enTutorial = (jugador:GetAttribute("PasoInicio") or 0) ~= 0
	if enTutorial or jugador:GetAttribute("Cajero") or not cajas[jugador] then
		jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + monto)
	else
		jugador:SetAttribute("Caja", (jugador:GetAttribute("Caja") or 0) + monto)
	end
end

local function seguir(jugador)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	jugador:SetAttribute("Caja", 0)
	armar(jugador, negocio)
	for _, a in { "Caja", "Cajero", "PasoInicio" } do
		jugador:GetAttributeChangedSignal(a):Connect(function() refrescar(jugador) end)
	end
	refrescar(jugador)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
Players.PlayerRemoving:Connect(function(jugador)
	cajas[jugador] = nil
	ultimoCobro[jugador] = nil
end)
