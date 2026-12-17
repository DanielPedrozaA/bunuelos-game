-- Generador (ModuleScript) del ProceduralModel "Parqueadero" que rodea cada negocio.
-- Lo crea CopiasNegocio. Se construye alrededor del origen: el negocio queda en un
-- hueco del asfalto pegado al fondo (+Z) y el frente del parqueadero mira hacia -Z.
-- Para retocarlo, cambia los atributos del ProceduralModel o los valores de abajo.
local Parqueadero = {}

Parqueadero.Attributes = {
	AnchoLocal = 60,    -- hueco para el negocio, en X
	FondoLocal = 46,    -- hueco para el negocio, en Z
	Atras = 20,         -- carril de servicio detras del negocio
	Borde = 4,          -- franja de pasto alrededor del parqueadero
	AnchoPlaza = 10,
	LargoPlaza = 18,
	Pasillo = 22,       -- ancho de los carriles para carros
	AnchoEntrada = 32,  -- hueco en el pasto del frente
	PuertaX = 0,        -- X de la puerta del negocio; ahi va la cebra
	Postes = true,      -- postes de luz
}

type Atributos = typeof(Parqueadero.Attributes)

local COLOR = {
	Asfalto = Color3.fromHex("3A3A3C"),
	Linea = Color3.fromHex("F2F2EE"),
	Pasto = Color3.fromHex("5E8C35"),
	Concreto = Color3.fromHex("B8B4AC"),
	Metal = Color3.fromHex("8E9296"),
	Lampara = Color3.fromHex("FFF1C9"),
}

local ALTO_ASFALTO = 0.2  -- el tope del asfalto queda a esta altura sobre el suelo
local ALTO_PASTO = 0.6
local GROSOR_LINEA = 0.3
local ANCHO_ISLA = 4      -- islas de concreto al final de cada fila doble
local ALTO_POSTE = 22

local function valor(atributos, nombre)
	local v = atributos and atributos[nombre]
	if v == nil then
		return Parqueadero.Attributes[nombre]
	end
	return v
end

-- Z (local) del centro del hueco del negocio. CopiasNegocio lo usa para ubicar el modelo.
function Parqueadero.centroLocal(tamano: Vector3, atributos): number
	return tamano.Z / 2 - valor(atributos, "Borde") - valor(atributos, "Atras")
		- valor(atributos, "FondoLocal") / 2
end

-- bloque alineado a los ejes, dado por sus limites
local function bloque(carpeta, nombre, color, material, x1, x2, y1, y2, z1, z2, solido)
	local sx, sy, sz = math.abs(x2 - x1), math.abs(y2 - y1), math.abs(z2 - z1)
	if sx < 0.01 or sy < 0.01 or sz < 0.01 then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = nombre
	p.Anchored = true
	p.CanCollide = solido
	p.CastShadow = solido
	p.Color = color
	p.Material = material
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = Vector3.new(sx, sy, sz)
	p.CFrame = CFrame.new((x1 + x2) / 2, (y1 + y2) / 2, (z1 + z2) / 2)
	p.Parent = carpeta
	return p
end

local function linea(carpeta, x1, x2, z1, z2)
	bloque(carpeta, "Linea__plaza", COLOR.Linea, Enum.Material.SmoothPlastic,
		x1, x2, ALTO_ASFALTO, ALTO_ASFALTO + 0.05, z1, z2, false)
end

-- poste con dos lamparas, brazo a lo largo de Z
local function poste(carpeta, x, z, base)
	bloque(carpeta, "Poste__luz", COLOR.Metal, Enum.Material.Metal,
		x - 0.4, x + 0.4, base, base + ALTO_POSTE, z - 0.4, z + 0.4, true)
	local brazo = bloque(carpeta, "Poste__brazo", COLOR.Metal, Enum.Material.Metal,
		x - 0.3, x + 0.3, base + ALTO_POSTE - 0.4, base + ALTO_POSTE + 0.2, z - 3.5, z + 3.5, false)
	for _, dz in { -3, 3 } do
		bloque(carpeta, "Lampara__poste", COLOR.Lampara, Enum.Material.Neon,
			x - 0.8, x + 0.8, base + ALTO_POSTE - 0.8, base + ALTO_POSTE - 0.4, z + dz - 1.2, z + dz + 1.2, false)
	end
	local luz = Instance.new("PointLight")
	luz.Color = COLOR.Lampara
	luz.Range = 35
	luz.Brightness = 0.5
	luz.Shadows = false
	luz.Parent = brazo
end

type Params = {
	Size: Vector3,
	Attributes: Atributos,
	Pause: (self: any) -> (),
}

function Parqueadero.OnGenerate(params: Params, carpeta: GeneratedFolder)
	local a = params.Attributes
	local W, D = params.Size.X, params.Size.Z
	local B = valor(a, "Borde")
	local Ap, Lp, P = valor(a, "AnchoPlaza"), valor(a, "LargoPlaza"), valor(a, "Pasillo")
	local y = ALTO_ASFALTO

	-- zona interior (asfalto) y hueco del negocio
	local ix1, ix2, iz1, iz2 = -W / 2 + B, W / 2 - B, -D / 2 + B, D / 2 - B
	local zc = Parqueadero.centroLocal(params.Size, a)
	local hx1, hx2 = -valor(a, "AnchoLocal") / 2, valor(a, "AnchoLocal") / 2
	local hz1, hz2 = zc - valor(a, "FondoLocal") / 2, zc + valor(a, "FondoLocal") / 2

	-- asfalto: cuatro losas alrededor del hueco
	local asfalto = Enum.Material.Asphalt
	bloque(carpeta, "Asfalto__frente", COLOR.Asfalto, asfalto, ix1, ix2, y - 1, y, iz1, hz1, true)
	bloque(carpeta, "Asfalto__atras", COLOR.Asfalto, asfalto, ix1, ix2, y - 1, y, hz2, iz2, true)
	bloque(carpeta, "Asfalto__izquierda", COLOR.Asfalto, asfalto, ix1, hx1, y - 1, y, hz1, hz2, true)
	bloque(carpeta, "Asfalto__derecha", COLOR.Asfalto, asfalto, hx2, ix2, y - 1, y, hz1, hz2, true)

	-- pasto alrededor, con la entrada al frente
	local E = math.min(valor(a, "AnchoEntrada"), W - 2 * B)
	local pasto = Enum.Material.Grass
	bloque(carpeta, "Pasto__atras", COLOR.Pasto, pasto, -W / 2, W / 2, -1, ALTO_PASTO, iz2, D / 2, true)
	bloque(carpeta, "Pasto__izquierda", COLOR.Pasto, pasto, -W / 2, ix1, -1, ALTO_PASTO, iz1, iz2, true)
	bloque(carpeta, "Pasto__derecha", COLOR.Pasto, pasto, ix2, W / 2, -1, ALTO_PASTO, iz1, iz2, true)
	bloque(carpeta, "Pasto__frente_izq", COLOR.Pasto, pasto, -W / 2, -E / 2, -1, ALTO_PASTO, -D / 2, iz1, true)
	bloque(carpeta, "Pasto__frente_der", COLOR.Pasto, pasto, E / 2, W / 2, -1, ALTO_PASTO, -D / 2, iz1, true)
	bloque(carpeta, "Asfalto__entrada", COLOR.Asfalto, asfalto, -E / 2, E / 2, y - 1, y, -D / 2, iz1, true)

	-- paso peatonal (cebra) frente a la puerta, cruzando el carril de bomberos
	local puerta = math.clamp(valor(a, "PuertaX"), hx1 + 5, hx2 - 5)
	for dx = -4, 4, 2 do
		local x = puerta + dx
		bloque(carpeta, "Linea__cebra", COLOR.Linea, Enum.Material.SmoothPlastic,
			x - 0.5, x + 0.5, y, y + 0.05, hz1 - P + 1, hz1 - 1, false)
	end

	-- frente: filas dobles de plazas, separadas por pasillos
	local n = math.floor((ix2 - ix1 - 2 * P - 2 * ANCHO_ISLA) / Ap)
	if n > 0 then
		local fx1, fx2 = -n * Ap / 2, n * Ap / 2
		local z = hz1 - P -- despues del carril frente al negocio
		while z - 2 * Lp - P >= iz1 do
			params:Pause()
			local zMedio = z - Lp
			linea(carpeta, fx1, fx2, zMedio - GROSOR_LINEA / 2, zMedio + GROSOR_LINEA / 2)
			for i = 0, n do
				local x = fx1 + i * Ap
				linea(carpeta, x - GROSOR_LINEA / 2, x + GROSOR_LINEA / 2, z - 2 * Lp, z)
			end
			for _, xi in { fx1 - ANCHO_ISLA, fx2 } do
				bloque(carpeta, "Isla__concreto", COLOR.Concreto, Enum.Material.Concrete,
					xi, xi + ANCHO_ISLA, y, y + 0.5, z - 2 * Lp + 1, z - 1, true)
				bloque(carpeta, "Isla__pasto", COLOR.Pasto, pasto,
					xi + 0.4, xi + ANCHO_ISLA - 0.4, y + 0.5, y + 0.6, z - 2 * Lp + 1.4, z - 1.4, true)
				if valor(a, "Postes") then
					poste(carpeta, xi + ANCHO_ISLA / 2, zMedio, y + 0.6)
				end
			end
			z -= 2 * Lp + P
		end
	end

	-- lados: una fila de plazas contra el pasto, a lo largo del negocio
	if hx1 - ix1 >= Lp + 8 then
		local m = math.floor((hz2 - hz1) / Ap)
		local z0 = (hz1 + hz2) / 2 - m * Ap / 2
		for _, lado in { -1, 1 } do
			params:Pause()
			local xb = lado < 0 and ix1 or ix2 -- borde exterior
			local xa = xb - lado * Lp          -- punta de las plazas
			for i = 0, m do
				local zz = z0 + i * Ap
				linea(carpeta, math.min(xa, xb), math.max(xa, xb), zz - GROSOR_LINEA / 2, zz + GROSOR_LINEA / 2)
			end
			if valor(a, "Postes") then
				poste(carpeta, xb + lado * B / 2, (hz1 + hz2) / 2, ALTO_PASTO)
			end
		end
	end
end

return Parqueadero
