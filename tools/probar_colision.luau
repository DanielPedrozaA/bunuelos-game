-- Prueba la lógica pura de ColisionFreidora (sin Studio):  luau tools/probar_colision.luau
local C = require("../src/server/Negocio/ColisionFreidora")

local fallos = 0
local function probar(nombre, ok)
	if not ok then
		fallos += 1
		print("FALLA: " .. nombre)
	end
end

-- solapes
probar("cajas juntas chocan", C.seSolapan(0, 0, 1, 1, 0, 1.5, 0, 1, 1, 0))
probar("cajas pegadas no chocan", not C.seSolapan(0, 0, 1, 1, 0, 2, 0, 1, 1, 0))
probar("girada 45 alcanza más", C.seSolapan(0, 0, 1, 1, math.rad(45), 2.3, 0, 1, 1, 0))

-- acumulador
local resto, enteros = C.acumular(0.8, 0.4)
probar("acumular", enteros == 1 and math.abs(resto - 0.2) < 1e-6)

-- lo que acepta el servidor (altura sobre el piso, distancia al personaje)
local nan = 0 / 0
probar("piso cerca", C.enRango(0, 3))
probar("sobre el mostrador", C.enRango(3, 10))
probar("límite de distancia", C.enRango(0, C.DIST_SERVIDOR))
probar("muy lejos", not C.enRango(0, C.DIST_SERVIDOR + 0.1))
probar("Y falsa arriba", not C.enRango(500, 3))
probar("bajo el piso", not C.enRango(-5, 3))
probar("Y NaN", not C.enRango(nan, 3))
probar("distancia NaN", not C.enRango(0, nan))
probar("Y inf", not C.enRango(math.huge, 3))
probar("Y -inf", not C.enRango(-math.huge, 3))
probar("el cliente no pasa del servidor", C.DIST_MAX < C.DIST_SERVIDOR)

-- qué sirve de apoyo
probar("piso apoya", C.sirveDeApoyo("Piso__base"))
probar("mostrador apoya", C.sirveDeApoyo("Madera__mostrador"))
probar("techo no apoya", not C.sirveDeApoyo("Techo__losa"))
probar("vidrio no apoya", not C.sirveDeApoyo("Vidrio__vitrina"))

-- lo más cerca del personaje: nunca menos de DIST_MIN ni encima de sus pies
for _, mitad in { 0.5, 1.5, 2.5 } do
	for grados = 0, 345, 15 do
		for _, yaw in { 0, math.rad(30), math.rad(90) } do
			local dx, dz = math.cos(math.rad(grados)), math.sin(math.rad(grados))
			local d = C.distanciaPegada(dx, dz, 0.3, -0.2, mitad, mitad, yaw)
			probar("mínimo", d >= C.DIST_MIN and d < 8)
			probar("no pisa al personaje", not C.seSolapan(dx * d + 0.3, dz * d - 0.2, mitad, mitad, yaw, 0, 0, 1.2, 1.2, 0))
		end
	end
end

-- imán contra una pared (cara en x = 0, la freidora a la izquierda). La caja de la
-- regla es la del modelo menos 0.2 por lado
local MARGEN, MITAD = 0.2, 1.5
local CAJA = MITAD - MARGEN
local function libreDe(obstaculos, x)
	for _, o in obstaculos do
		-- en Studio, tocar la pared también cuenta (GetPartBoundsInBox): de ahí el 0.001
		if C.seSolapan(x, o.z, CAJA + 0.001, CAJA, 0, o.x, o.z, o.hx, 1, 0) then return false end
	end
	return true
end
-- gap: de la caja a lo que ve el rayo (la cara en x = cara). Devuelve dónde queda el centro
local function imantarEn(obstaculos, x, cara)
	local pegado = cara - (x + CAJA) - MARGEN
	local d = C.primerLibre(pegado, math.min(pegado, 0) - C.EMPUJE_MAX, 0.15, function(d)
		return libreDe(obstaculos, x + d)
	end)
	return d and x + d
end

local pared = { { x = 0.5, z = 0, hx = 0.5 } }
probar("tocando la pared es rojo (la falla)", not libreDe(pared, -CAJA))
local x = imantarEn(pared, -2.5, 0)
probar("imán contra pared: verde", x and libreDe(pared, x))
probar("imán contra pared: el modelo queda a ras", x and math.abs(x + MITAD) < 1e-6)
x = imantarEn(pared, -CAJA + 0.1, 0)
probar("imán desde adentro de la pared: sale", x and math.abs(x + MITAD) < 1e-6)

-- ventana: el rayo ve el vidrio (x = 0.33) y el antepecho sobresale 0.33 (cara en x = 0)
for _, desde in { -2.5, -1.55, -1.1 } do
	x = imantarEn(pared, desde, 0.33)
	probar("imán en ventana: verde", x and libreDe(pared, x))
	probar("imán en ventana: queda cerca del antepecho", x and -(x + CAJA) <= MARGEN + 0.15)
	probar("imán en ventana: no atraviesa", x and x + CAJA < 0)
end
-- sin imán mirando el vidrio: se separa del antepecho
local enVidrio = 0.33 - MITAD + MARGEN - 0.05 -- donde lo deja la cámara
probar("mirando el vidrio choca (la falla)", not libreDe(pared, enVidrio))
local d = C.primerLibre(0, C.EMPUJE_MAX, 0.15, function(d) return libreDe(pared, enVidrio - d) end)
probar("se separa y cabe", d and d <= 0.45)

-- contra otra freidora cuyo cuerpo (lo que ve el rayo) va más adentro que su caja
local otra = { { x = 1.3, z = 0, hx = 1.3 } } -- caja desde x = 0; el rayo llega a x = 0.6
x = imantarEn(otra, -2.5, 0.6)
probar("imán contra freidora: verde y junto", x and libreDe(otra, x) and -(x + CAJA) <= 0.15)

probar("primerLibre prueba el extremo", C.primerLibre(1, 0, 0.3, function(v) return v == 0 end) == 0)
probar("primerLibre sin sitio", C.primerLibre(1, 0, 0.3, function() return false end) == nil)
probar("primerLibre tramo vacío", C.primerLibre(0, 0, 0.3, function() return true end) == 0)

if fallos > 0 then error(fallos .. " fallos") end
print("ColisionFreidora: todo bien")
