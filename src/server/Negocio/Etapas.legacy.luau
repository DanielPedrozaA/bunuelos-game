-- Edificios de cada etapa: al renacer aparece en el lote algo nuevo y grande que se
-- ve desde lejos, así renacer se siente como abrir una zona y no solo un número.
--   2 Panadería: horno de ladrillo con chimenea y letrero
--   3 Fábrica: silos de masa y tubos
--   4 Mega fábrica: volcán de aceite que escupe buñuelos
--   5 Ciudad buñuelo: torre con un buñuelo gigante arriba
--   6+ El espacio: cohete de buñuelo
-- Se acumulan (la etapa 4 muestra también la 2 y la 3). Hechos con piezas simples,
-- pocas por edificio, sombra solo en lo grande, y se arman solo cuando cambia la etapa.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local LUGAR = Vector3.new(0, 0, -80) -- desde la acera: el fondo del lote, cada edificio en su esquina
local C = {
	ladrillo = Color3.fromHex("B5543A"), ladrilloOscuro = Color3.fromHex("8A3B28"), crema = Color3.fromHex("FFF6E5"),
	fuego = Color3.fromHex("FF7A1A"), oro = Color3.fromHex("FFC83D"), masa = Color3.fromHex("C9711F"),
	acero = Color3.fromHex("DDE2E6"), azul = Color3.fromHex("2F80ED"), rojo = Color3.fromHex("E23B3B"),
	negro = Color3.fromHex("2B2B2B"), roca = Color3.fromHex("5A4A42"), lava = Color3.fromHex("FFB238"),
	morado = Color3.fromHex("9B5DE5"), turquesa = Color3.fromHex("2EC4B6"), blanco = Color3.new(1, 1, 1),
}
local PARADO = CFrame.Angles(0, 0, math.rad(90))

local function hacer(padre)
	return function(nombre, tam, cf, color, forma, material, opciones)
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
		p.CanCollide = opciones == "choca"
		p.CanQuery = opciones == "choca" -- el lote no deja poner freidoras encima
		p.CanTouch = false
		p.CastShadow = tam.Magnitude > 8
		p.Parent = padre
		return p
	end
end

local function cartel(adornee, texto, color, alto)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(300, 64)
	gui.StudsOffsetWorldSpace = Vector3.new(0, alto, 0)
	gui.LightInfluence = 0
	gui.MaxDistance = 250
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.TextColor3 = color
	t.Text = texto
	local borde = Instance.new("UIStroke")
	borde.Thickness = 4
	borde.Color = Color3.fromHex("1E1512")
	borde.Parent = t
	t.Parent = gui
	gui.Parent = adornee
end

local function humo(parte, color, tam)
	local h = Instance.new("ParticleEmitter")
	h.Texture = "rbxasset://textures/particles/smoke_main.dds"
	h.Color = ColorSequence.new(color or Color3.fromHex("DDDDDD"))
	h.Rate = 2
	h.Lifetime = NumberRange.new(2, 3)
	h.Speed = NumberRange.new(4, 6)
	h.Size = NumberSequence.new(tam or 2, (tam or 2) * 2.5)
	h.Transparency = NumberSequence.new(0.3, 1)
	h.Parent = parte
end

local function luz(parte, color, rango)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = rango or 14
	l.Brightness = 1.5
	l.Shadows = false
	l.Parent = parte
end

-- 2. Panadería: horno de ladrillo con boca de fuego, chimenea y letrero
local function panaderia(base, pieza)
	local b = base * CFrame.new(-48, 0, 12) * CFrame.Angles(0, math.pi, 0)
	pieza("Horno", Vector3.new(16, 9, 12), b * CFrame.new(0, 4.5, 0), C.ladrillo, nil, Enum.Material.Brick, "choca")
	pieza("Techo", Vector3.new(17, 1.2, 13), b * CFrame.new(0, 9.6, 0), C.ladrilloOscuro)
	pieza("Cupula", Vector3.new(10, 10, 10), b * CFrame.new(0, 10, 0), C.ladrillo, Enum.PartType.Ball, Enum.Material.Brick)
	local boca = pieza("Boca", Vector3.new(6, 4, 0.4), b * CFrame.new(0, 3, -6.1), C.fuego, nil, Enum.Material.Neon)
	luz(boca, C.fuego, 18)
	pieza("Arco", Vector3.new(7.4, 0.8, 0.6), b * CFrame.new(0, 5.3, -6.2), C.crema)
	local chimenea = pieza("Chimenea", Vector3.new(2.6, 12, 2.6), b * CFrame.new(5, 14, 3), C.ladrilloOscuro, nil, Enum.Material.Brick)
	humo(chimenea, nil, 2.5)
	local letrero = pieza("Letrero", Vector3.new(12, 2.4, 0.4), b * CFrame.new(0, 8, -6.3), C.crema)
	cartel(letrero, "PANADERÍA", C.oro, 6)
	-- pila de buñuelos en canastas a los lados
	for _, x in { -6.5, 6.5 } do
		pieza("Canasta", Vector3.new(1.4, 3.4, 3.4), b * CFrame.new(x, 0.7, -8) * PARADO, Color3.fromHex("A0724A"), Enum.PartType.Cylinder,
			Enum.Material.Wood)
		for i = 0, 4 do
			local a = i / 5 * math.pi * 2
			pieza("Bunuelo", Vector3.new(1, 1, 1), b * CFrame.new(x + math.cos(a) * 0.8, 1.7, -8 + math.sin(a) * 0.8), C.masa,
				Enum.PartType.Ball)
		end
	end
end

-- 3. Fábrica: tres silos de masa unidos por un tubo
local function fabrica(base, pieza)
	local b = base * CFrame.new(-48, 0, -38) * CFrame.Angles(0, math.pi, 0)
	for i, z in { -7, 0, 7 } do
		local alto = 18 + i * 3
		pieza("Silo", Vector3.new(alto, 6, 6), b * CFrame.new(0, alto / 2, z) * PARADO, C.acero, Enum.PartType.Cylinder,
			Enum.Material.Metal, "choca")
		pieza("Tapa", Vector3.new(6.2, 6.2, 6.2), b * CFrame.new(0, alto, z), i == 2 and C.rojo or C.azul, Enum.PartType.Ball)
		pieza("Franja", Vector3.new(1, 6.2, 6.2), b * CFrame.new(0, alto * 0.6, z) * PARADO, C.oro, Enum.PartType.Cylinder)
	end
	pieza("Tubo", Vector3.new(1.4, 1.4, 16), b * CFrame.new(0, 14, 0), C.oro, nil, Enum.Material.Metal)
	pieza("Bajante", Vector3.new(1.4, 14, 1.4), b * CFrame.new(5, 7, -7), C.oro, nil, Enum.Material.Metal)
	local s = pieza("Letrero", Vector3.new(0.4, 0.4, 0.4), b * CFrame.new(0, 26, 0), C.oro)
	s.Transparency = 1
	cartel(s, "FÁBRICA", C.turquesa, 2)
end

-- 4. Mega fábrica: volcán de aceite que escupe buñuelos
local function volcan(base, pieza)
	local b = base * CFrame.new(0, 0, -60) * CFrame.Angles(0, math.pi, 0)
	for i = 0, 3 do
		local r = 22 - i * 5
		pieza("Ladera", Vector3.new(4, r, r), b * CFrame.new(0, 2 + i * 4, 0) * PARADO, C.roca, Enum.PartType.Cylinder,
			Enum.Material.Rock, i == 0 and "choca" or nil)
	end
	local crater = pieza("Crater", Vector3.new(0.6, 6, 6), b * CFrame.new(0, 16.2, 0) * PARADO, C.lava, Enum.PartType.Cylinder,
		Enum.Material.Neon)
	luz(crater, C.lava, 30)
	humo(crater, Color3.fromHex("FF9A4A"), 3)
	local salto = Instance.new("ParticleEmitter")
	salto.Name = "BunuelosVolando"
	salto.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	salto.Color = ColorSequence.new(C.oro)
	salto.Rate = 6
	salto.Lifetime = NumberRange.new(1.5, 2)
	salto.Speed = NumberRange.new(25, 35)
	salto.SpreadAngle = Vector2.new(25, 25)
	salto.Acceleration = Vector3.new(0, -30, 0)
	salto.Size = NumberSequence.new(1.6)
	salto.EmissionDirection = Enum.NormalId.Right -- el cilindro está parado: su eje X mira arriba
	salto.Parent = crater
	cartel(crater, "VOLCÁN DE ACEITE", C.lava, 6)
end

-- 5. Ciudad buñuelo: torre con un buñuelo gigante que gira arriba
local function torre(base, pieza)
	local b = base * CFrame.new(48, 0, -38) * CFrame.Angles(0, math.pi, 0)
	pieza("Torre", Vector3.new(10, 40, 10), b * CFrame.new(0, 20, 0), C.morado, nil, Enum.Material.Glass, "choca")
	for y = 5, 35, 6 do
		pieza("Ventanas", Vector3.new(10.2, 1.2, 10.2), b * CFrame.new(0, y, 0), C.oro, nil, Enum.Material.Neon)
	end
	local gigante = pieza("BunueloGigante", Vector3.new(12, 12, 12), b * CFrame.new(0, 48, 0), C.masa, Enum.PartType.Ball)
	luz(gigante, C.oro, 30)
	cartel(gigante, "CIUDAD BUÑUELO", C.oro, 9)
	TweenService:Create(gigante, TweenInfo.new(4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
		{ CFrame = gigante.CFrame * CFrame.new(0, 3, 0) }):Play()
end

-- 6+. El espacio: cohete de buñuelo listo para despegar
local function cohete(base, pieza)
	local b = base * CFrame.new(48, 0, 12) * CFrame.Angles(0, math.pi, 0)
	pieza("Cuerpo", Vector3.new(26, 8, 8), b * CFrame.new(0, 15, 0) * PARADO, C.blanco, Enum.PartType.Cylinder, nil, "choca")
	pieza("Punta", Vector3.new(8, 8, 8), b * CFrame.new(0, 28, 0), C.rojo, Enum.PartType.Ball)
	pieza("Ventana", Vector3.new(3, 3, 3), b * CFrame.new(0, 20, -3.6), C.turquesa, Enum.PartType.Ball, Enum.Material.Neon)
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		pieza("Aleta", Vector3.new(1, 8, 5), b * CFrame.Angles(0, a, 0) * CFrame.new(0, 4, 5), C.rojo)
	end
	local fuego = pieza("Fuego", Vector3.new(1, 6, 6), b * CFrame.new(0, 1.2, 0) * PARADO, C.fuego, Enum.PartType.Cylinder,
		Enum.Material.Neon)
	luz(fuego, C.fuego, 25)
	humo(fuego, Color3.fromHex("FFFFFF"), 3)
	cartel(fuego, "¡AL ESPACIO!", C.turquesa, 34)
end

local EDIFICIOS = { [2] = panaderia, [3] = fabrica, [4] = volcan, [5] = torre, [6] = cohete }

local function armar(jugador, negocio, base)
	local viejo = negocio:FindFirstChild("Etapas")
	if viejo then viejo:Destroy() end
	local etapa = jugador:GetAttribute("Etapa") or 1
	if etapa < 2 then return end
	local modelo = Instance.new("Model")
	modelo.Name = "Etapas"
	local pieza = hacer(modelo)
	for n = 2, math.min(etapa, 6) do
		EDIFICIOS[n](base, pieza)
	end
	modelo.Parent = negocio
end

local function seguir(jugador)
	local negocio = workspace:WaitForChild("Negocio_" .. jugador.UserId, 30)
	local acera = negocio and negocio:WaitForChild("Negocio", 10) and negocio:FindFirstChild("Anden__acera", true)
	local lote = negocio and negocio:FindFirstChild("Parqueadero")
	if not acera or not lote then return end
	local giro = lote:GetPivot().Rotation
	local base = CFrame.new(acera.Position + giro:VectorToWorldSpace(LUGAR) - Vector3.new(0, acera.Size.Y / 2, 0)) * giro
	jugador:GetAttributeChangedSignal("Etapa"):Connect(function() armar(jugador, negocio, base) end)
	armar(jugador, negocio, base)
end

Players.PlayerAdded:Connect(seguir)
for _, jugador in Players:GetPlayers() do task.spawn(seguir, jugador) end
