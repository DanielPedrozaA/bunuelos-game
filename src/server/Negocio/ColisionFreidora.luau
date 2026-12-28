-- Regla ÚNICA de "¿cabe una freidora aquí?", la misma en servidor y cliente.
-- Freidoras.legacy.luau copia este módulo a ReplicatedStorage para que
-- Colocacion.local.luau use exactamente el mismo cálculo. Prueba: tools/probar_colision.luau.
--
-- Solo estorban:
--   * las piezas sólidas del negocio (CanCollide) y la banda (CanQuery);
--   * los muebles, que vienen fusionados en mallas que abarcan todo el local y
--     no chocan: sus huellas salen de tools/generar_negocio.py;
--   * la caja COMPLETA de cada otra freidora puesta;
--   * al poner (no al restaurar ni al mejorar): los jugadores y el punto de aparición.
-- Las decorativas (marcos, menús, lámparas...) no cuentan.
--
-- Además la base tiene que estar APOYADA en algo sólido del negocio (piso, mostrador,
-- base de la vitrina). No cuentan como apoyo el techo, los vidrios ni otra freidora.
local Players = game and game:GetService("Players")

local C = {}

-- huellas en metros del modelo de Blender: x0, x1, y0, y1 (piso de 16 x 18 m, 3 studs por metro)
local MUEBLES = {
	-- mesas con sus sillas (fila del frente)
	{ 1.02, 2.98, 1.1, 1.9 }, { 4.62, 6.58, 1.1, 1.9 }, { 6.42, 8.38, 1.1, 1.9 }, { 11.62, 13.58, 1.1, 1.9 },
	-- mesas de madera y poltronas
	{ 1.42, 3.38, 3.4, 4.2 }, { 4.22, 6.18, 3.4, 4.2 }, { 8.85, 10.65, 2.35, 4.45 },
	-- cocina: hornos, escabiladeros, neveras, estante de pan
	{ 8.2, 11.0, 16.82, 17.75 }, { 11.6, 13.19, 16.6, 17.34 }, { 0.45, 2.0, 16.99, 17.75 }, { 15.3, 15.75, 16.0, 17.6 },
	-- cocina: mesa de trabajo y costales de harina
	{ 3.6, 6.6, 16.9, 17.6 }, { 2.4, 3.5, 17.1, 17.7 },
	-- columnas
	{ 3.9, 4.08, 6.3, 6.48 }, { 7.2, 7.38, 6.3, 6.48 }, { 13.6, 13.78, 6.3, 6.48 },
}
-- donde aparece el jugador (CopiasNegocio.legacy.luau), en studs sobre Piso__base
local APARICION = { x = -10, z = 8.4, mitad = 1.2 }
local MITAD_PERSONA = 1.2

C.DIST_MIN = 3 -- studs del personaje al pivote: lo más cerca que va el fantasma
C.DIST_MAX = 16 -- lo más lejos que va el fantasma
C.DIST_SERVIDOR = 18 -- lo que acepta el servidor (el máximo + el imán y algo de retraso)
C.ALTO_MAX = 8 -- studs sobre el piso
C.APOYO_TOL = 0.3 -- studs entre la base y la superficie de apoyo
C.EMPUJE_MAX = 0.8 -- studs que el fantasma se puede separar de una pared para caber

-- ¿altura (sobre el piso) y distancia horizontal al personaje aceptables? NaN da false
function C.enRango(alto, distancia)
	return alto >= -C.APOYO_TOL and alto <= C.ALTO_MAX and distancia <= C.DIST_SERVIDOR
end

-- ¿esta pieza sirve de apoyo? (el techo y los vidrios no)
function C.sirveDeApoyo(nombre)
	return not (nombre:find("^Techo__") or nombre:find("^Vidrio__"))
end

-- distancia del personaje (px, pz) al pivote, en la dirección (dx, dz), desde la que la
-- freidora ya no lo pisa. (ox, oz): del pivote al centro de la caja; (hx, hz, yaw): la caja
function C.distanciaPegada(dx, dz, ox, oz, hx, hz, yaw)
	local d = C.DIST_MIN
	while d < C.DIST_MAX
		and C.seSolapan(dx * d + ox, dz * d + oz, hx, hz, yaw, 0, 0, MITAD_PERSONA, MITAD_PERSONA, 0) do
		d += 0.1
	end
	if d > C.DIST_MIN then d += 0.2 end -- margen: el servidor ve al personaje un pelo atrás
	return d
end

-- primer desplazamiento, yendo de "desde" hacia "hasta" en pasos de "paso" (incluidos los
-- dos extremos), en el que cabe(d) es cierto; nil si en ninguno. Sirve para pegar el
-- fantasma a una pared sin meterlo en lo que sobresale (antepechos, otra freidora)
function C.primerLibre(desde, hasta, paso, cabe)
	local n = math.ceil(math.abs(hasta - desde) / paso - 1e-6)
	for i = 0, n do
		local d = i == n and hasta or desde + (hasta - desde) * i / n
		if cabe(d) then return d end
	end
	return nil
end

-- rayo contra lo sólido, sin personajes, clientes ni montaña. Con "soloApoyo" tampoco
-- cuentan las freidoras, el parqueadero, el techo ni los vidrios. El techo nunca.
function C.rayo(negocio, origen, direccion, soloApoyo)
	local fuera = {}
	for _, j in Players:GetPlayers() do
		if j.Character then table.insert(fuera, j.Character) end
	end
	local carpetas = soloApoyo and { "Clientes", "Montana", "Freidoras", "Parqueadero" } or { "Clientes", "Montana" }
	for _, nombre in carpetas do
		local carpeta = negocio:FindFirstChild(nombre)
		if carpeta then table.insert(fuera, carpeta) end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.RespectCanCollide = true
	params.FilterDescendantsInstances = fuera
	for _ = 1, 6 do
		local r = workspace:Raycast(origen, direccion, params)
		if not r then return nil end
		local nombre = r.Instance.Name
		if soloApoyo and not C.sirveDeApoyo(nombre) or not soloApoyo and nombre:find("^Techo__") then
			params:AddToFilter(r.Instance)
		else
			return r
		end
	end
	return nil
end

-- altura (mundo) de la superficie del negocio en la que se apoya un pivote, o nil si flota
-- o está hundido
function C.apoyo(negocio, posicion)
	local tol = C.APOYO_TOL
	local r = C.rayo(negocio, posicion + Vector3.new(0, tol, 0), Vector3.new(0, -2 * tol, 0), true)
	if r and r.Instance:IsDescendantOf(negocio) and r.Normal.Y > 0.7 then return r.Position.Y end
	return nil
end

-- ¿se cruzan dos rectángulos girados? Cada uno: centro (x, z), medias medidas y giro (radianes)
function C.seSolapan(ax, az, ahx, ahz, ayaw, bx, bz, bhx, bhz, byaw)
	local acx, asx, bcx, bsx = math.cos(ayaw), math.sin(ayaw), math.cos(byaw), math.sin(byaw)
	local ejes = { { acx, -asx }, { asx, acx }, { bcx, -bsx }, { bsx, bcx } }
	local dx, dz = bx - ax, bz - az
	for _, e in ejes do
		local ex, ez = e[1], e[2]
		local ra = ahx * math.abs(acx * ex - asx * ez) + ahz * math.abs(asx * ex + acx * ez)
		local rb = bhx * math.abs(bcx * ex - bsx * ez) + bhz * math.abs(bsx * ex + bcx * ez)
		if math.abs(dx * ex + dz * ez) >= ra + rb then return false end
	end
	return true
end

-- ¿la caja (en coordenadas del piso) pisa un mueble? signoX/signoZ: hacia dónde quedó
-- el modelo importado respecto a Blender (ver signos)
function C.chocaMuebles(x, z, hx, hz, yaw, signoX, signoZ)
	for _, m in MUEBLES do
		local mx = signoX * ((m[1] + m[2]) / 2 - 8) * 3
		local mz = signoZ * ((m[3] + m[4]) / 2 - 9) * 3
		if C.seSolapan(x, z, hx, hz, yaw, mx, mz, (m[2] - m[1]) * 1.5, (m[4] - m[3]) * 1.5, 0) then
			return true
		end
	end
	return false
end

-- suma "cantidad" (con decimales) a lo pendiente y devuelve lo que queda y los enteros listos
function C.acumular(pendiente, cantidad)
	local total = pendiente + cantidad
	local enteros = math.floor(total + 1e-6)
	return total - enteros, enteros
end

-- caja de un modelo ya escalado y con el pivote en el origen: offset del pivote al
-- centro y tamaño achicado "reduccion" studs por lado (tolera roces)
function C.medirCaja(modelo, reduccion)
	local cf, tam = modelo:GetBoundingBox()
	local r = reduccion * 2
	return {
		offset = cf,
		size = Vector3.new(math.max(tam.X - r, 0.1), math.max(tam.Y - r, 0.1), math.max(tam.Z - r, 0.1)),
	}
end

-- centro, medias medidas y giro de una caja puesta en "pivote", en coordenadas del piso
local function enPiso(piso, caja, pivote)
	local rel = piso.CFrame:ToObjectSpace(pivote * caja.offset)
	local derecha = rel.RightVector
	return rel.X, rel.Z, caja.size.X / 2, caja.size.Z / 2, math.atan2(-derecha.Z, derecha.X)
end

-- la vitrina está en x = +2,4 m y z = +1,95 m del centro en Blender: con eso se sabe
-- cómo quedó girado el import (sin ella: el giro de siempre)
local function signos(negocio, piso)
	local ref = negocio:FindFirstChild("Madera__base_vitrina", true)
	if not ref then return -1, 1 end
	local p = piso.CFrame:PointToObjectSpace(ref.Position)
	return p.X > 0 and 1 or -1, p.Z < 0 and -1 or 1
end

local function estorba(negocio, parte)
	for _, nombre in { "Freidoras", "Clientes", "Parqueadero", "Montana" } do
		local carpeta = negocio:FindFirstChild(nombre)
		if carpeta and parte:IsDescendantOf(carpeta) then return false end
	end
	if parte.CanCollide then return true end
	local banda = negocio:FindFirstChild("Banda")
	return banda ~= nil and parte:IsDescendantOf(banda)
end

-- ¿choca una freidora con caja "caja" y pivote "pivote"?
-- cajaDe(nivel) da la caja de las otras; "ignorar" es la propia al mejorar;
-- "conPersonas" rechaza además encima de un jugador o del punto de aparición.
function C.choca(negocio, piso, caja, pivote, cajaDe, ignorar, conPersonas)
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { negocio }
	for _, parte in workspace:GetPartBoundsInBox(pivote * caja.offset, caja.size, params) do
		if estorba(negocio, parte) then return true end
	end

	local x, z, hx, hz, yaw = enPiso(piso, caja, pivote)
	if C.chocaMuebles(x, z, hx, hz, yaw, signos(negocio, piso)) then return true end

	local carpeta = negocio:FindFirstChild("Freidoras")
	if carpeta then
		for _, f in carpeta:GetChildren() do
			local nivel = f:GetAttribute("Nivel")
			if f ~= ignorar and f:IsA("Model") and nivel then
				-- por nivel y no por el modelo: durante la celebración está encogido
				local x2, z2, hx2, hz2, yaw2 = enPiso(piso, cajaDe(nivel), f:GetPivot())
				if C.seSolapan(x, z, hx, hz, yaw, x2, z2, hx2, hz2, yaw2) then return true end
			end
		end
	end

	if conPersonas then
		local a = APARICION
		if C.seSolapan(x, z, hx, hz, yaw, a.x, a.z, a.mitad, a.mitad, 0) then return true end
		for _, j in Players:GetPlayers() do
			local raiz = j.Character and j.Character:FindFirstChild("HumanoidRootPart")
			if raiz then
				local p = piso.CFrame:PointToObjectSpace(raiz.Position)
				if C.seSolapan(x, z, hx, hz, yaw, p.X, p.Z, MITAD_PERSONA, MITAD_PERSONA, 0) then return true end
			end
		end
	end
	return false
end

return C
