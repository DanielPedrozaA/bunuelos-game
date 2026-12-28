-- Banda transportadora (primera máquina de la etapa 2): lleva los buñuelos de las
-- freidoras a la montaña y multiplica lo que fríen solas. Se compra y se mejora
-- en 3 niveles; cada nivel cambia el color, agrega carriles y sube el multiplicador.
-- El servidor cobra y pone el atributo "MultBanda" (lo usa Freidoras.legacy.luau).
-- Los buñuelos que viajan por la banda los anima el cliente (BandaVisual.local.luau).
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Balance = require(script.Parent:WaitForChild("Balance")) -- todos los números: Balance.luau
local COSTOS = Balance.Banda.Costos -- ver docs/progreso.md
local MULT = Balance.Banda.Mult
local NOMBRES = Balance.Banda.Nombres
-- dentro del local: colgada del techo sobre los hornos de la cocina, de izquierda
-- a derecha (relativo a Piso__base), y termina sobre la primera freidora
local LUGAR = Vector3.new(-9, 0, 14.6)
local LARGO = 14
local ALTO = 7.6 -- sobre el piso: por encima de hornos y cabezas
local PASO_LIBRE = 0 -- PasoInicio cuando el tutorial ya terminó

local COLOR_BANDA = { Color3.fromHex("2B2B2B"), Color3.fromHex("1F3B73"), Color3.fromHex("3B2414") }
local COLOR_BORDE = { Color3.fromHex("FFC93C"), Color3.fromHex("2EC4B6"), Color3.fromHex("FFC83D") }

local function veces(m) return "x" .. tostring(m):gsub("%.", ",") end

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

local function pieza(padre, nombre, tam, cf, color, opciones)
	opciones = opciones or {}
	local p = Instance.new("Part")
	p.Name = nombre
	if opciones.forma then p.Shape = opciones.forma end
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = opciones.material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = true
	p.CanCollide = opciones.choca == true
	p.CanQuery = opciones.consulta == true -- la banda la consulta el lote: no deja poner freidoras encima
	p.CanTouch = false
	p.CastShadow = tam.Magnitude > 4
	if opciones.transparencia then p.Transparency = opciones.transparencia end
	p.Parent = padre
	return p
end

local function letrero(adornee, texto, color, alto, ancho, altoPx)
	local b = Instance.new("BillboardGui")
	b.Size = UDim2.fromOffset(ancho or 260, altoPx or 50)
	b.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	b.LightInfluence = 0
	b.MaxDistance = 120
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
	b.Parent = adornee
	return b, l
end

local function baseDe(negocio)
	local piso = negocio:WaitForChild("Negocio", 10) and negocio:FindFirstChild("Piso__base", true)
	if not piso then return nil end
	return piso.CFrame * CFrame.new(LUGAR.X, piso.Size.Y / 2, LUGAR.Z)
end

-- arma la banda del nivel dado (0 = solo el cartel para comprarla)
local function armar(modelo, base, nivel)
	modelo:ClearAllChildren()
	modelo:SetAttribute("Nivel", nivel)
	modelo:SetAttribute("Largo", LARGO)
	local carriles = nivel >= 2 and 2 or 1
	local alto = ALTO
	if nivel == 0 then
		-- silueta transparente: "aquí va algo"
		pieza(modelo, "Silueta", Vector3.new(LARGO, 0.4, 2.4), base * CFrame.new(0, alto, 0), Color3.fromHex("7CFF6B"),
			{ transparencia = 0.6, material = Enum.Material.ForceField, consulta = true })
	else
		for c = 1, carriles do
			local z = carriles == 1 and 0 or (c == 1 and 0 or -2.6)
			local banda = pieza(modelo, "Cinta", Vector3.new(LARGO, 0.3, 2.2), base * CFrame.new(0, alto, z), COLOR_BANDA[nivel],
				{ material = Enum.Material.Fabric, consulta = true })
			banda:SetAttribute("Carril", c)
			for _, lado in { -1.2, 1.2 } do
				pieza(modelo, "Baranda", Vector3.new(LARGO, 0.4, 0.15), base * CFrame.new(0, alto + 0.3, z + lado), COLOR_BORDE[nivel],
					{ material = nivel == 3 and Enum.Material.Foil or Enum.Material.SmoothPlastic })
			end
			for _, x in { -LARGO / 2, LARGO / 2 } do
				pieza(modelo, "Rodillo", Vector3.new(2.3, 0.7, 0.7), base * CFrame.new(x, alto, z) * CFrame.Angles(0, math.rad(90), 0),
					Color3.fromHex("BFC5CC"), { forma = Enum.PartType.Cylinder, material = Enum.Material.Metal })
			end
			for x = -LARGO / 2 + 1, LARGO / 2 - 1, LARGO / 3 do
				-- cuelga del techo
				pieza(modelo, "Colgante", Vector3.new(0.2, 3.5, 0.2), base * CFrame.new(x, alto + 1.9, z), Color3.fromHex("2B2B2B"))
			end
		end
		-- motor con baliza al inicio
		local motor = pieza(modelo, "Motor", Vector3.new(1.6, 1.8, 2.4 * carriles), base * CFrame.new(-LARGO / 2 - 1.2, alto, 0),
			COLOR_BORDE[nivel])
		local baliza = pieza(modelo, "Baliza", Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(-LARGO / 2 - 1.2, alto + 1.2, 0),
			Color3.fromHex("7CFF6B"), { forma = Enum.PartType.Ball, material = Enum.Material.Neon })
		local luz = Instance.new("PointLight")
		luz.Color = Color3.fromHex("7CFF6B")
		luz.Range = 8
		luz.Shadows = false
		luz.Parent = baliza
		local _, l = letrero(motor, veces(MULT[nivel]), Color3.fromHex("7CFF6B"), 2.6, 90, 40)
		l.Name = "Multiplicador"
	end
	-- punto del botón (compra o mejora): invisible, al frente de la banda, del lado del pasillo
	local cartel = pieza(modelo, "Cartel", Vector3.new(0.4, 0.4, 0.4), base * CFrame.new(0, alto - 1, -1.6 - (carriles - 1) * 1.4),
		Color3.fromHex("BFC5CC"))
	cartel.Transparency = 1
	modelo.PrimaryPart = cartel
	return cartel
end

local estado = {} -- jugador -> { modelo, base }
local comprar

local function ponerBoton(jugador, cartel, nivel)
	local costo = COSTOS[nivel + 1]
	jugador:SetAttribute("CostoBanda", costo) -- Objetivos
	if not costo then return end
	local boton = Instance.new("ProximityPrompt")
	boton.Name = "ComprarBanda"
	boton.ActionText = nivel == 0 and `Comprar: {corto(costo)}` or `Mejorar: {corto(costo)}`
	boton.ObjectText = `{NOMBRES[nivel + 1]} ({veces(MULT[nivel + 1])})`
	boton.KeyboardKeyCode = Enum.KeyCode.F
	boton.GamepadKeyCode = Enum.KeyCode.ButtonY
	boton.HoldDuration = 0
	boton.MaxActivationDistance = 14
	boton.RequiresLineOfSight = false
	boton.Parent = cartel
	boton.Triggered:Connect(function(quien)
		if quien == jugador then comprar(jugador) end
	end)
	local aviso, texto = letrero(cartel, nivel == 0 and "¡BANDA x1,5!" or "¡MEJORAR!", Color3.fromHex("7CFF6B"), 3.2, 160, 46)
	aviso.Name = "PuedeComprar"
	local function revisar()
		local libre = (jugador:GetAttribute("PasoInicio") or PASO_LIBRE) == PASO_LIBRE
		boton.Enabled = libre
		aviso.Enabled = libre and (jugador:GetAttribute("Plata") or 0) >= costo
	end
	local c1 = jugador:GetAttributeChangedSignal("Plata"):Connect(revisar)
	local c2 = jugador:GetAttributeChangedSignal("PasoInicio"):Connect(revisar)
	cartel.Destroying:Connect(function() c1:Disconnect() c2:Disconnect() end)
	revisar()
	TweenService:Create(aviso, TweenInfo.new(0.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ StudsOffsetWorldSpace = Vector3.new(0, 4, 0) }):Play()
end

local function celebrar(modelo, nivel)
	local centro = modelo:FindFirstChild("Cinta") or modelo.PrimaryPart
	if not centro then return end
	local chispas = Instance.new("ParticleEmitter")
	chispas.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	chispas.Color = ColorSequence.new(Color3.fromHex("FFD36B"), Color3.fromHex("7CFF6B"))
	chispas.Rate = 0
	chispas.Lifetime = NumberRange.new(0.6, 1.2)
	chispas.Speed = NumberRange.new(8, 16)
	chispas.SpreadAngle = Vector2.new(80, 80)
	chispas.Size = NumberSequence.new(0.8, 0)
	chispas.EmissionDirection = Enum.NormalId.Top
	chispas.Parent = centro
	chispas:Emit(90)
	Debris:AddItem(chispas, 1.5)
	local b = letrero(centro, `¡{string.upper(NOMBRES[nivel])}!`, Color3.fromHex("FFD36B"), 5, 320, 60)
	local b2 = letrero(centro, `Lo que fríen solas {veces(MULT[nivel])}`, Color3.new(1, 1, 1), 3.4, 280, 36)
	Debris:AddItem(b, 3)
	Debris:AddItem(b2, 3)
end

local ultimo = {}
comprar = function(jugador)
	if os.clock() - (ultimo[jugador] or 0) < 0.5 then return end
	ultimo[jugador] = os.clock()
	local e = estado[jugador]
	if not e or not e.modelo.Parent then return end
	if (jugador:GetAttribute("PasoInicio") or PASO_LIBRE) ~= PASO_LIBRE then return end
	local nivel = e.modelo:GetAttribute("Nivel") or 0
	local costo = COSTOS[nivel + 1]
	if not costo then return end
	local plata = jugador:GetAttribute("Plata")
	if typeof(plata) ~= "number" or plata < costo then
		local b = letrero(e.modelo.PrimaryPart, `Te faltan {corto(costo - (plata or 0))}`, Color3.fromHex("FF8A80"), 4.5, 220, 40)
		Debris:AddItem(b, 1.5)
		return
	end
	jugador:SetAttribute("Plata", plata - costo)
	nivel += 1
	jugador:SetAttribute("MultBanda", MULT[nivel])
	jugador:SetAttribute("NivelBanda", nivel) -- Objetivos
	local cartel = armar(e.modelo, e.base, nivel)
	ponerBoton(jugador, cartel, nivel)
	celebrar(e.modelo, nivel)
end

local function montar(jugador)
	if not Balance.Banda.Activa then
		-- sin modelo, botón ni letrero; el nivel ya comprado se conserva en el guardado
		local datos = game:GetService("ServerStorage"):WaitForChild("CargarProgreso"):Invoke(jugador)
		jugador:SetAttribute("BandaGuardada", datos and tonumber(datos.banda) or 0)
		jugador:SetAttribute("MultBanda", 1)
		jugador:SetAttribute("NivelBanda", 0)
		return
	end
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	if not negocio then return end
	local base = baseDe(negocio)
	if not base then return end
	local modelo = Instance.new("Model")
	modelo.Name = "Banda"
	modelo.Parent = negocio
	local datos = game:GetService("ServerStorage"):WaitForChild("CargarProgreso"):Invoke(jugador)
	local nivel = math.clamp(math.floor(datos and tonumber(datos.banda) or 0), 0, #COSTOS)
	jugador:SetAttribute("MultBanda", MULT[nivel] or 1)
	jugador:SetAttribute("NivelBanda", nivel)
	local cartel = armar(modelo, base, nivel)
	ponerBoton(jugador, cartel, nivel)
	estado[jugador] = { modelo = modelo, base = base }
end

-- al renacer la banda vuelve a ser silueta (Renacer.legacy.luau)
game:GetService("ServerStorage"):WaitForChild("Renacio").Event:Connect(function(jugador)
	jugador:SetAttribute("BandaGuardada", 0) -- renacer también la reinicia
	local e = estado[jugador]
	if not e or not e.modelo.Parent then return end
	jugador:SetAttribute("MultBanda", 1)
	jugador:SetAttribute("NivelBanda", 0)
	local cartel = armar(e.modelo, e.base, 0)
	ponerBoton(jugador, cartel, 0)
end)

Players.PlayerAdded:Connect(montar)
for _, jugador in Players:GetPlayers() do task.spawn(montar, jugador) end
Players.PlayerRemoving:Connect(function(jugador)
	estado[jugador] = nil
	ultimo[jugador] = nil
end)
