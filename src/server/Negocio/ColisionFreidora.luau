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
local Players = game and game:GetService("Players")

local C = {}

-- huellas en metros del modelo de Blender: x0, x1, y0, y1 (piso de 16 x 11 m, 3 studs por metro)
local MUEBLES = {
	-- mesas con sus sillas (fila del frente)
	{ 1.02, 2.98, 1.1, 1.9 }, { 4.62, 6.58, 1.1, 1.9 }, { 6.42, 8.38, 1.1, 1.9 }, { 11.62, 13.58, 1.1, 1.9 },
	-- mesas de madera y poltronas
	{ 1.42, 3.38, 3.4, 4.2 }, { 4.22, 6.18, 3.4, 4.2 }, { 8.85, 10.65, 2.35, 4.45 },
	-- cocina: hornos, escabiladeros, neveras, estante de pan
	{ 8.2, 11.0, 9.82, 10.75 }, { 11.6, 13.19, 9.6, 10.34 }, { 0.45, 2.0, 9.99, 10.75 }, { 15.3, 15.75, 9.0, 10.6 },
	-- columnas
	{ 3.9, 4.08, 6.3, 6.48 }, { 7.2, 7.38, 6.3, 6.48 }, { 13.6, 13.78, 6.3, 6.48 },
}
-- donde aparece el jugador (CopiasNegocio.legacy.luau), en studs sobre Piso__base
local APARICION = { x = -10, z = 8.4, mitad = 1.2 }
local MITAD_PERSONA = 1.2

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
		local mz = signoZ * ((m[3] + m[4]) / 2 - 5.5) * 3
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
