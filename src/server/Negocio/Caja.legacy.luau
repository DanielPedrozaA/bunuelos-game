-- Caja registradora en la punta del mostrador. Ahí se para la fila de clientes
-- (Clientes.legacy.luau): la plata entra de una, con monedas que saltan de la caja.
-- Con Balance.Caja.CajeroAutomatico (hoy true) el cajero atiende solo desde el primer
-- cliente; con false vuelve la compra del cajero. Clientes llama a ServerStorage.PagarEnCaja.
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local COSTO_CAJERO = Balance.Caja.CostoCajero -- ver docs/progreso.md (solo si CajeroAutomatico es false)
local AUTOMATICO = Balance.Caja.CajeroAutomatico
local DORADO = Color3.fromHex("FFD36B")
local CONTORNO = Color3.fromHex("1E1512")

local cajas = {} -- jugador -> { modelo, cuerpo, cajero }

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

local contratar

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
	modelo.PrimaryPart = cuerpo
	modelo.Parent = negocio

	local cajero = Instance.new("ProximityPrompt")
	cajero.Name = "Cajero"
	cajero.ActionText = `Contratar cajero: {corto(COSTO_CAJERO)}`
	cajero.ObjectText = "Atiende a los clientes solo"
	cajero.KeyboardKeyCode = Enum.KeyCode.F
	cajero.GamepadKeyCode = Enum.KeyCode.ButtonY
	cajero.HoldDuration = 0
	cajero.MaxActivationDistance = 12
	cajero.RequiresLineOfSight = false
	cajero.UIOffset = Vector2.new(0, 70)
	cajero.Enabled = false
	cajero.Parent = cuerpo -- con AUTOMATICO nunca se prende
	cajero.Triggered:Connect(function(quien) if quien == jugador then contratar(jugador) end end)

	cajas[jugador] = { modelo = modelo, cuerpo = cuerpo, cajero = cajero }
end

-- gorrita del cajero encima de la caja, para que se vea que cobra solo
local function ponerGorra(c)
	if c.modelo:FindFirstChild("Gorra") then return end
	pieza(c.modelo, "Gorra", Vector3.new(0.5, 1.3, 1.3), c.cuerpo.CFrame * CFrame.new(-0.4, 2.1, 0.4) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromHex("2F80ED"), Enum.PartType.Cylinder)
end

local function refrescar(jugador)
	local c = cajas[jugador]
	if not c then return end
	local auto = jugador:GetAttribute("Cajero") == true
	c.cajero.Enabled = not auto and not AUTOMATICO and (jugador:GetAttribute("PasoInicio") or 0) == 0
	jugador:SetAttribute("CostoCajero", not auto and COSTO_CAJERO or nil) -- Objetivos
	if auto then ponerGorra(c) end
end

-- monedas que saltan de la caja y "+120" grande
local function cobrar(jugador, monto)
	local c = cajas[jugador]
	if not c then return end
	for i = 1, 6 do
		local m = pieza(workspace, "MonedaVolando", Vector3.new(0.18, 0.7, 0.7), c.cuerpo.CFrame * CFrame.new(0, 1, 0),
			DORADO, Enum.PartType.Cylinder, Enum.Material.Foil)
		m.CanQuery = false
		m.CanTouch = false
		local destino = c.cuerpo.CFrame * CFrame.new(math.random(-20, 20) / 10, 4 + math.random() * 2, math.random(-20, 20) / 10)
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
	local c = cajas[jugador]
	if c then
		local b, l = letrero(c.cuerpo, 5.5, 300, 56)
		l.Text = "¡CAJERO CONTRATADO!"
		Debris:AddItem(b, 2.5)
	end
	refrescar(jugador)
end

-- lo usa Clientes.legacy.luau cuando se atiende a un cliente
local pagar = Instance.new("BindableFunction")
pagar.Name = "PagarEnCaja"
pagar.Parent = ServerStorage
pagar.OnInvoke = function(jugador, monto)
	if typeof(monto) ~= "number" or monto <= 0 then return end
	jugador:SetAttribute("Plata", (jugador:GetAttribute("Plata") or 0) + monto)
	cobrar(jugador, monto)
end

local function seguir(jugador)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	jugador:SetAttribute("Caja", 0)
	if AUTOMATICO then jugador:SetAttribute("Cajero", true) end -- partida nueva o vieja: cobra solo
	armar(jugador, negocio)
	for _, a in { "Cajero", "PasoInicio" } do
		jugador:GetAttributeChangedSignal(a):Connect(function() refrescar(jugador) end)
	end
	refrescar(jugador)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
Players.PlayerRemoving:Connect(function(jugador)
	cajas[jugador] = nil
end)
