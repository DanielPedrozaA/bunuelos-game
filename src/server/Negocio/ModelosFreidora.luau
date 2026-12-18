-- Modelos low poly de la freidora, del nivel 1 al 5 (Etapa 1, "El puesto").
-- Siguen docs/mejoras-y-skins.md: cada nivel cambia la silueta, los materiales
-- suben (barro → aluminio → acero con color → oro) y hay más buñuelos a la vista.
-- Hechos con piezas para no depender de subir mallas; cuando estén los FBX de
-- Blender en Roblox se pueden cambiar aquí sin tocar Freidoras.legacy.luau.
--
-- Cada modelo trae: PrimaryPart "Origen" (centro de la base, el frente mira a -Z),
-- "Cuerpo" (donde van los botones) y "Aceite" (un disco; su eje X apunta arriba,
-- de ahí salen el humo y las chispas).
local Modelos = {}

local V = Vector3.new
local function en(x, y, z) return CFrame.new(x, y, z) end
local PARADO = CFrame.Angles(0, 0, math.rad(90)) -- cilindro con el eje hacia arriba

local C = {
	barro = Color3.fromHex("A0522D"), barroClaro = Color3.fromHex("C46A3A"),
	piedra = Color3.fromHex("8E8A84"), lena = Color3.fromHex("5A3A22"),
	fuego = Color3.fromHex("FF7A1A"), llama = Color3.fromHex("FFD23F"),
	aceite = Color3.fromHex("E0A32E"), masa = Color3.fromHex("C9711F"), masa2 = Color3.fromHex("E39A3B"),
	aluminio = Color3.fromHex("BFC5CC"), acero = Color3.fromHex("DDE2E6"), negro = Color3.fromHex("2B2B2B"),
	rojo = Color3.fromHex("E23B3B"), azul = Color3.fromHex("2F80ED"), turquesa = Color3.fromHex("2EC4B6"),
	amarillo = Color3.fromHex("FFC93C"), verde = Color3.fromHex("6BCB3A"), morado = Color3.fromHex("9B5DE5"),
	oro = Color3.fromHex("FFC83D"), oroOscuro = Color3.fromHex("D99A1E"), blanco = Color3.fromHex("FFF6E5"),
}

local function nuevoModelo()
	local modelo = Instance.new("Model")
	modelo.Name = "Freidora"
	local function pieza(nombre, tam, cf, color, forma, opciones)
		opciones = opciones or {}
		local p = Instance.new("Part")
		p.Name = nombre
		if forma then p.Shape = forma end
		p.Size = tam
		p.CFrame = cf
		p.Color = color
		p.Material = opciones.material or Enum.Material.SmoothPlastic
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Anchored = true
		p.CanCollide = opciones.choca == true
		p.CastShadow = tam.Magnitude > 3 -- solo lo grande hace sombra (liviano en celular)
		if not opciones.choca and not opciones.consulta then
			p.CanQuery = false
			p.CanTouch = false
		end
		if opciones.transparencia then p.Transparency = opciones.transparencia end
		p.Parent = modelo
		return p
	end
	local origen = pieza("Origen", V(0.2, 0.2, 0.2), en(0, 0, 0), C.negro)
	origen.Transparency = 1
	modelo.PrimaryPart = origen
	return modelo, pieza
end

-- buñuelos en anillo o pila, alternando dos tonos
local function bunuelos(pieza, centro, radio, cuantos, tam, alto)
	for i = 1, cuantos do
		local a = i / cuantos * math.pi * 2
		local r = (i % 2 == 0) and radio or radio * 0.55
		pieza("Bunuelo", V(tam, tam, tam), centro * en(math.cos(a) * r, alto or 0, math.sin(a) * r),
			i % 2 == 0 and C.masa or C.masa2, Enum.PartType.Ball)
	end
end

-- 1. Carrito de buñuelos: carrito amarillo con ruedas, toldo de rayas, letrero,
-- paila de barro con aceite que brilla, la masa a un lado y un plato con buñuelos
local function nivel1()
	local m, pieza = nuevoModelo()
	-- ruedas y carrito
	for _, x in { -2.25, 2.25 } do
		pieza("Rueda", V(0.35, 1.5, 1.5), en(x, 0.75, 0.4), C.azul, Enum.PartType.Cylinder)
		pieza("Rin", V(0.4, 0.6, 0.6), en(x, 0.75, 0.4), C.blanco, Enum.PartType.Cylinder)
	end
	pieza("Pata", V(0.3, 0.8, 0.3), en(0, 0.4, -1), C.negro)
	pieza("Cuerpo", V(4.2, 2.2, 2.8), en(0, 1.85, 0), C.amarillo, nil, { choca = true })
	pieza("Franja", V(4.25, 0.4, 2.85), en(0, 1.4, 0), C.rojo)
	pieza("Tablero", V(4.6, 0.25, 3.1), en(0, 3.05, 0), C.barroClaro, nil, { material = Enum.Material.Wood })
	-- buñuelo pintado al frente
	pieza("Dibujo", V(0.1, 1.2, 1.2), en(0, 2.25, -1.42) * CFrame.Angles(0, math.rad(90), 0), C.masa, Enum.PartType.Cylinder)
	pieza("Brillo", V(0.12, 0.45, 0.45), en(-0.18, 2.42, -1.43) * CFrame.Angles(0, math.rad(90), 0), C.masa2, Enum.PartType.Cylinder)
	-- paila de barro con brasas que asoman
	pieza("Brasa", V(0.2, 2.9, 2.9), en(0, 3.25, 0.1) * PARADO, C.fuego, Enum.PartType.Cylinder, { material = Enum.Material.Neon })
	pieza("Paila", V(0.8, 2.6, 2.6), en(0, 3.6, 0.1) * PARADO, C.barro, Enum.PartType.Cylinder)
	pieza("Borde", V(0.25, 2.9, 2.9), en(0, 4.0, 0.1) * PARADO, C.barroClaro, Enum.PartType.Cylinder)
	pieza("Aceite", V(0.1, 2.4, 2.4), en(0, 4.08, 0.1) * PARADO, C.aceite, Enum.PartType.Cylinder, { material = Enum.Material.Glass })
	bunuelos(pieza, en(0, 4.3, 0.1), 0.75, 4, 0.55)
	-- la masa en una ollita (derecha) y un plato con buñuelos listos (izquierda)
	pieza("Olla", V(0.7, 0.9, 0.9), en(1.75, 3.5, 0.6) * PARADO, C.blanco, Enum.PartType.Cylinder)
	pieza("Masa", V(0.7, 0.7, 0.7), en(1.75, 3.85, 0.6), C.blanco, Enum.PartType.Ball)
	pieza("Plato", V(0.12, 1.3, 1.3), en(-1.7, 3.24, -0.4) * PARADO, C.blanco, Enum.PartType.Cylinder)
	for i, p in { V(-0.25, 0, -0.15), V(0.25, 0, -0.15), V(0, 0, 0.25), V(0, 0.4, 0) } do
		pieza("Bunuelo", V(0.5, 0.5, 0.5), en(-1.7, 3.55, -0.4) * en(p.X, p.Y, p.Z), i % 2 == 0 and C.masa or C.masa2, Enum.PartType.Ball)
	end
	-- toldo de rayas rojas y blancas, un poco inclinado hacia adelante
	for _, x in { -2.1, 2.1 } do
		pieza("Poste", V(0.2, 2.6, 0.2), en(x, 4.4, 1.3), C.blanco)
	end
	for i = 0, 4 do
		local x = -2.2 + i * 1.1
		pieza("Toldo", V(1.1, 0.15, 3.2), en(x, 5.65, -0.1) * CFrame.Angles(math.rad(-12), 0, 0), i % 2 == 0 and C.rojo or C.blanco)
	end
	local letrero = pieza("Letrero", V(3.2, 0.7, 0.12), en(0, 5.15, -1.75) * CFrame.Angles(math.rad(-12), 0, 0), C.rojo)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.LightInfluence = 0
	gui.PixelsPerStud = 40
	local texto = Instance.new("TextLabel")
	texto.BackgroundTransparency = 1
	texto.Size = UDim2.fromScale(1, 1)
	texto.Font = Enum.Font.FredokaOne
	texto.TextScaled = true
	texto.TextColor3 = C.blanco
	texto.Text = "BUÑUELOS"
	texto.Parent = gui
	gui.Parent = letrero
	return m
end

-- 2. Paila grande de aluminio en estufa de gas, con escurridor y pipeta azul
local function nivel2()
	local m, pieza = nuevoModelo()
	for _, x in { -1.6, 1.6 } do
		for _, z in { -1.3, 1.3 } do
			pieza("Pata", V(0.3, 2.2, 0.3), en(x, 1.1, z), C.negro)
		end
	end
	pieza("Cuerpo", V(3.8, 0.4, 3.2), en(0, 2.3, 0), C.rojo, nil, { choca = true })
	pieza("Quemador", V(0.4, 1.8, 1.8), en(0, 2.6, 0) * PARADO, C.negro, Enum.PartType.Cylinder)
	pieza("Llama", V(0.15, 1.5, 1.5), en(0, 2.85, 0) * PARADO, C.azul, Enum.PartType.Cylinder, { material = Enum.Material.Neon })
	pieza("Paila", V(0.9, 4.2, 4.2), en(0, 3.35, 0) * PARADO, C.aluminio, Enum.PartType.Cylinder, { material = Enum.Material.Metal })
	pieza("Aceite", V(0.1, 3.8, 3.8), en(0, 3.82, 0) * PARADO, C.aceite, Enum.PartType.Cylinder)
	bunuelos(pieza, en(0, 4.05, 0), 1.3, 7, 0.7)
	-- escurridor al lado
	pieza("Escurridor", V(1.4, 0.6, 1.6), en(2.6, 3.0, 0), C.acero, nil, { material = Enum.Material.DiamondPlate })
	bunuelos(pieza, en(2.6, 3.45, 0), 0.4, 3, 0.55)
	-- pipeta de gas
	pieza("Pipeta", V(2.4, 1.1, 1.1), en(-2.5, 1.2, 0.6) * PARADO, C.turquesa, Enum.PartType.Cylinder)
	pieza("Valvula", V(0.4, 0.4, 0.4), en(-2.5, 2.55, 0.6), C.amarillo, Enum.PartType.Ball)
	return m
end

-- 3. Freidora doble de acero con campana extractora y luz cálida
local function nivel3()
	local m, pieza = nuevoModelo()
	pieza("Cuerpo", V(4.6, 3, 3.4), en(0, 1.5, 0), C.acero, nil, { choca = true, material = Enum.Material.Metal })
	pieza("Franja", V(4.65, 0.35, 3.45), en(0, 2.2, 0), C.rojo)
	for _, x in { -1.1, 1.1 } do
		pieza("Perilla", V(0.3, 0.5, 0.5), en(x, 1.1, -1.75) * CFrame.Angles(0, math.rad(90), 0), C.negro, Enum.PartType.Cylinder)
		pieza("Tina", V(1.9, 0.3, 2.6), en(x, 3.05, 0), C.negro)
		pieza("Aceite", V(1.7, 0.1, 2.4), en(x, 3.2, 0), C.aceite)
		pieza("Canasta", V(1.6, 0.7, 2.2), en(x, 3.6, 0), C.amarillo, nil, { transparencia = 0.35, material = Enum.Material.DiamondPlate })
		bunuelos(pieza, en(x, 3.5, 0), 0.6, 4, 0.55)
	end
	-- campana extractora
	for _, x in { -2.1, 2.1 } do
		pieza("Poste", V(0.25, 3, 0.25), en(x, 4.5, 1.4), C.acero)
	end
	pieza("Campana", V(4.8, 1, 3.2), en(0, 6.2, 0.2), C.acero, nil, { material = Enum.Material.Metal })
	pieza("Letrero", V(2.6, 0.5, 0.1), en(0, 6.2, -1.45), C.rojo, nil, { material = Enum.Material.Neon })
	pieza("Ducto", V(1.2, 1.6, 1.2), en(0, 7.5, 0.4), C.aluminio, nil, { material = Enum.Material.Metal })
	local foco = pieza("Foco", V(0.5, 0.2, 0.5), en(0, 5.65, 0), C.amarillo, nil, { material = Enum.Material.Neon })
	local luz = Instance.new("PointLight")
	luz.Color = C.amarillo
	luz.Range = 10
	luz.Brightness = 1
	luz.Shadows = false
	luz.Parent = foco
	return m
end

-- 4. Freidora industrial con banda transportadora y baliza
local function nivel4()
	local m, pieza = nuevoModelo()
	pieza("Cuerpo", V(4.4, 3.2, 3.6), en(-1, 1.6, 0), C.azul, nil, { choca = true })
	pieza("Franja", V(4.45, 0.4, 3.65), en(-1, 2.6, 0), C.amarillo)
	pieza("Tina", V(3.8, 0.4, 3), en(-1, 3.35, 0), C.negro)
	pieza("Aceite", V(3.6, 0.1, 2.8), en(-1, 3.55, 0), C.aceite)
	for i = 0, 5 do
		pieza("Bunuelo", V(0.65, 0.65, 0.65), en(-2.4 + (i % 3) * 1.2, 3.8, -0.7 + (i // 3) * 1.4), i % 2 == 0 and C.masa or C.masa2,
			Enum.PartType.Ball)
	end
	-- banda inclinada que saca los buñuelos
	local banda = en(2.6, 3.4, 0) * CFrame.Angles(0, 0, math.rad(18))
	pieza("Banda", V(4, 0.25, 1.6), banda, C.negro, nil, { material = Enum.Material.Fabric })
	for _, z in { -0.85, 0.85 } do
		pieza("Baranda", V(4, 0.35, 0.12), banda * en(0, 0.2, z), C.amarillo)
	end
	for i = -1, 1 do
		pieza("Bunuelo", V(0.6, 0.6, 0.6), banda * en(i * 1.2, 0.45, 0), C.masa, Enum.PartType.Ball)
	end
	pieza("PataBanda", V(0.3, 4, 0.3), en(4.3, 2, 0), C.acero)
	pieza("Bandeja", V(1.8, 0.8, 2.2), en(4.6, 4.4, 0), C.rojo)
	bunuelos(pieza, en(4.6, 4.95, 0), 0.5, 5, 0.55)
	-- baliza verde que dice "estoy produciendo"
	pieza("Mastil", V(0.2, 2.2, 0.2), en(-2.8, 4.3, 1.4), C.negro)
	local baliza = pieza("Baliza", V(0.6, 0.6, 0.6), en(-2.8, 5.5, 1.4), C.verde, Enum.PartType.Ball, { material = Enum.Material.Neon })
	local luz = Instance.new("PointLight")
	luz.Color = C.verde
	luz.Range = 8
	luz.Brightness = 1.5
	luz.Shadows = false
	luz.Parent = baliza
	return m
end

-- 5. Mega freidora dorada con tanque, chimenea y buñuelos saltando
local function nivel5()
	local m, pieza = nuevoModelo()
	pieza("Base", V(1, 6.4, 6.4), en(0, 0.5, 0) * PARADO, C.morado, Enum.PartType.Cylinder)
	pieza("Cuerpo", V(3.2, 5.4, 5.4), en(0, 2.6, 0) * PARADO, C.oro, Enum.PartType.Cylinder, { choca = true, material = Enum.Material.Foil })
	pieza("Banda", V(0.7, 5.5, 5.5), en(0, 2.8, 0) * PARADO, C.rojo, Enum.PartType.Cylinder)
	pieza("Borde", V(0.5, 6, 6), en(0, 4.3, 0) * PARADO, C.oroOscuro, Enum.PartType.Cylinder, { material = Enum.Material.Foil })
	pieza("Aceite", V(0.1, 5.2, 5.2), en(0, 4.45, 0) * PARADO, C.aceite, Enum.PartType.Cylinder, { material = Enum.Material.Neon })
	bunuelos(pieza, en(0, 4.75, 0), 1.8, 8, 0.8)
	bunuelos(pieza, en(0, 6.2, 0), 1.2, 4, 0.75) -- los que "saltan"
	pieza("Gema", V(0.9, 0.9, 0.9), en(0, 2.8, -2.8), C.turquesa, Enum.PartType.Ball, { material = Enum.Material.Neon })
	-- tanque rojo y chimenea con sombrero dorado
	pieza("Tanque", V(3.6, 1.8, 1.8), en(3.6, 1.8, 0.8) * PARADO, C.rojo, Enum.PartType.Cylinder)
	pieza("TapaTanque", V(0.9, 0.9, 0.9), en(3.6, 3.75, 0.8), C.oro, Enum.PartType.Ball, { material = Enum.Material.Foil })
	pieza("Chimenea", V(7, 0.9, 0.9), en(-3.4, 3.5, 1.4) * PARADO, C.negro, Enum.PartType.Cylinder)
	local sombrero = pieza("Sombrero", V(0.4, 1.8, 1.8), en(-3.4, 7.1, 1.4) * PARADO, C.oro, Enum.PartType.Cylinder,
		{ material = Enum.Material.Foil })
	local humo = Instance.new("ParticleEmitter")
	humo.Name = "HumoChimenea"
	humo.Texture = "rbxasset://textures/particles/smoke_main.dds"
	humo.Rate = 2
	humo.Lifetime = NumberRange.new(2, 3)
	humo.Speed = NumberRange.new(3, 5)
	humo.Size = NumberSequence.new(1, 2.5)
	humo.Transparency = NumberSequence.new(0.3, 1)
	humo.EmissionDirection = Enum.NormalId.Right
	humo.Parent = sombrero
	local brillo = Instance.new("Sparkles")
	brillo.SparkleColor = C.oro
	brillo.Parent = m.Cuerpo
	return m
end

local ARMAR = { nivel1, nivel2, nivel3, nivel4, nivel5 }

Modelos.MAXIMO = #ARMAR
Modelos.NOMBRES = {
	"Paila de barro", "Paila de gas", "Freidora doble", "Freidora industrial", "Mega freidora dorada",
}

function Modelos.armar(nivel)
	nivel = math.clamp(nivel, 1, #ARMAR)
	local modelo = ARMAR[nivel]()
	modelo:SetAttribute("Nivel", nivel)
	return modelo
end

return Modelos
