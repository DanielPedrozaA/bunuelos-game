-- Atuendos típicos colombianos para los clientes NPC, en tono de chiste cariñoso:
-- sombrero vueltiao, sombrero aguadeño, ruana, poncho, carriel, mochila wayuu,
-- pañuelo rabo e' gallo y bigote. Hechos con pocas piezas simples (sin assets),
-- soldadas al cuerpo, sin sombra ni colisión, para que corran en Android barato.
-- Uso: require(Atuendos).vestir(cuerpo) antes de mover el cuerpo a su lugar.
local Atuendos = {}

local C = {
	crema = Color3.fromHex("F2E3C0"), negro = Color3.fromHex("2B2B2B"), blanco = Color3.fromHex("FAF7F0"),
	rojo = Color3.fromHex("D7263D"), vino = Color3.fromHex("8C1C2E"), cafe = Color3.fromHex("7A4A2A"),
	cuero = Color3.fromHex("9C5B2E"), gris = Color3.fromHex("8E8A84"), amarillo = Color3.fromHex("FFC83D"),
	azul = Color3.fromHex("2F6FD6"), verde = Color3.fromHex("2EA86B"), naranja = Color3.fromHex("FF7A1A"),
	morado = Color3.fromHex("9B5DE5"), rosado = Color3.fromHex("FF5DA2"),
}
local RUANAS = {
	{ C.vino, C.crema }, { C.gris, C.negro }, { C.cafe, C.crema }, { C.azul, C.blanco }, { C.verde, C.amarillo },
}
local WAYUU = {
	{ C.rosado, C.amarillo, C.azul }, { C.naranja, C.morado, C.verde }, { C.rojo, C.amarillo, C.negro },
}
local PARADO = CFrame.Angles(0, 0, math.rad(90)) -- un cilindro de Roblox va a lo largo de X

local function pieza(cuerpo, ancla, nombre, tam, cf, color, forma)
	local p = Instance.new("Part")
	p.Name = "Atuendo__" .. nombre
	if forma then p.Shape = forma end
	p.Size = tam
	p.CFrame = cf
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Anchored = false
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Massless = true
	local soldar = Instance.new("WeldConstraint")
	soldar.Part0, soldar.Part1 = ancla, p
	soldar.Parent = p
	p.Parent = cuerpo
	return p
end

local function cilindro(cuerpo, ancla, nombre, diametro, alto, cf, color)
	return pieza(cuerpo, ancla, nombre, Vector3.new(alto, diametro, diametro), cf * PARADO, color, Enum.PartType.Cylinder)
end

-- sombrero vueltiao: ala ancha con anillos crema y negro, copa de bandas
local function vueltiao(cuerpo, cabeza)
	local s = cabeza.Size.X
	local base = cabeza.CFrame * CFrame.new(0, cabeza.Size.Y * 0.45, 0)
	cilindro(cuerpo, cabeza, "ala", s * 2.6, 0.12, base, C.crema)
	cilindro(cuerpo, cabeza, "anillo", s * 2.1, 0.12, base * CFrame.new(0, 0.03, 0), C.negro)
	cilindro(cuerpo, cabeza, "anillo2", s * 1.6, 0.12, base * CFrame.new(0, 0.06, 0), C.crema)
	for i = 1, 3 do
		local color = i % 2 == 1 and C.negro or C.crema
		cilindro(cuerpo, cabeza, "copa" .. i, s * (1.1 - i * 0.08), s * 0.22,
			base * CFrame.new(0, s * 0.11 + (i - 1) * s * 0.22, 0), color)
	end
end

-- sombrero aguadeño: blanco, ala ancha y cinta negra
local function aguadeno(cuerpo, cabeza)
	local s = cabeza.Size.X
	local base = cabeza.CFrame * CFrame.new(0, cabeza.Size.Y * 0.45, 0)
	cilindro(cuerpo, cabeza, "ala", s * 2.2, 0.12, base, C.blanco)
	cilindro(cuerpo, cabeza, "copa", s * 1.05, s * 0.55, base * CFrame.new(0, s * 0.28, 0), C.blanco)
	cilindro(cuerpo, cabeza, "cinta", s * 1.08, s * 0.14, base * CFrame.new(0, s * 0.1, 0), C.negro)
end

local function bigote(cuerpo, cabeza)
	local s = cabeza.Size
	pieza(cuerpo, cabeza, "bigote", Vector3.new(s.X * 0.55, s.Y * 0.1, 0.12),
		cabeza.CFrame * CFrame.new(0, -s.Y * 0.12, -s.Z * 0.5), C.negro)
end

-- ruana: manta cuadrada sobre los hombros, con dos franjas
local function ruana(cuerpo, torso, colores)
	local t = torso.Size
	local cf = torso.CFrame * CFrame.new(0, t.Y * 0.05, 0)
	local tam = Vector3.new(t.X * 1.9, t.Y * 0.95, t.Z * 1.5)
	pieza(cuerpo, torso, "ruana", tam, cf, colores[1])
	for _, y in { -0.25, 0.1 } do
		pieza(cuerpo, torso, "franja", Vector3.new(tam.X + 0.04, tam.Y * 0.08, tam.Z + 0.04),
			cf * CFrame.new(0, tam.Y * y, 0), colores[2])
	end
end

-- poncho al hombro (paisa): una tira doblada sobre el hombro izquierdo
local function poncho(cuerpo, torso)
	local t = torso.Size
	pieza(cuerpo, torso, "poncho", Vector3.new(t.X * 0.3, t.Y * 1.1, t.Z * 1.15),
		torso.CFrame * CFrame.new(-t.X * 0.32, t.Y * 0.1, 0), C.blanco)
end

-- pañuelo rabo e' gallo: rojo en el cuello
local function panuelo(cuerpo, torso)
	local t = torso.Size
	pieza(cuerpo, torso, "panuelo", Vector3.new(t.X * 0.6, t.Y * 0.18, t.Z * 1.08),
		torso.CFrame * CFrame.new(0, t.Y * 0.42, 0), C.rojo)
end

-- bolso colgado de una correa cruzada: carriel de cuero o mochila wayuu de colores
local function bolso(cuerpo, torso, estilo)
	local t = torso.Size
	local lado = torso.CFrame * CFrame.new(t.X * 0.62, -t.Y * 0.45, 0)
	pieza(cuerpo, torso, "correa", Vector3.new(0.15, t.Y * 1.35, t.Z * 1.06),
		torso.CFrame * CFrame.Angles(0, 0, math.rad(38)), estilo == "carriel" and C.cuero or C.negro)
	if estilo == "carriel" then
		pieza(cuerpo, torso, "carriel", Vector3.new(0.35, t.Y * 0.4, t.Z * 0.8), lado, C.cuero)
	else
		local colores = WAYUU[math.random(#WAYUU)]
		for i, color in colores do
			cilindro(cuerpo, torso, "wayuu" .. i, t.Z * 0.75, t.Y * 0.16,
				lado * CFrame.new(0, (i - 2) * t.Y * 0.16, 0), color)
		end
	end
end

-- cada estilo es un personaje que se reconoce de lejos
local ESTILOS = {
	costeno = function(cuerpo, cabeza, torso)
		vueltiao(cuerpo, cabeza)
		panuelo(cuerpo, torso)
		bolso(cuerpo, torso, "wayuu")
	end,
	paisa = function(cuerpo, cabeza, torso)
		aguadeno(cuerpo, cabeza)
		bigote(cuerpo, cabeza)
		poncho(cuerpo, torso)
		bolso(cuerpo, torso, "carriel")
	end,
	boyaco = function(cuerpo, cabeza, torso)
		ruana(cuerpo, torso, RUANAS[math.random(#RUANAS)])
		bigote(cuerpo, cabeza)
		if math.random() < 0.5 then aguadeno(cuerpo, cabeza) end
	end,
	vecina = function(cuerpo, _, torso)
		ruana(cuerpo, torso, RUANAS[math.random(#RUANAS)])
		bolso(cuerpo, torso, "wayuu")
	end,
}
local NOMBRES_ESTILO = { "costeno", "paisa", "boyaco", "vecina" }

-- Viste el cuerpo con un estilo (o uno al azar). Devuelve el nombre del estilo,
-- o nil si el cuerpo no tiene cabeza o torso (no pasa nada: sale sin atuendo).
function Atuendos.vestir(cuerpo, estilo)
	local cabeza = cuerpo:FindFirstChild("Head")
	local torso = cuerpo:FindFirstChild("UpperTorso") or cuerpo:FindFirstChild("Torso")
	if not (cabeza and cabeza:IsA("BasePart") and torso and torso:IsA("BasePart")) then return nil end
	-- sin gorras ni sombreros propios, para que no choquen con el nuevo
	for _, x in cuerpo:GetChildren() do
		if x:IsA("Accessory") and x.AccessoryType == Enum.AccessoryType.Hat then x:Destroy() end
	end
	estilo = estilo or NOMBRES_ESTILO[math.random(#NOMBRES_ESTILO)]
	local vestir = ESTILOS[estilo]
	if not vestir then return nil end
	vestir(cuerpo, cabeza, torso)
	return estilo
end

return Atuendos
