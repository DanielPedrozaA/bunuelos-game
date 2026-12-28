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

if fallos > 0 then error(fallos .. " fallos") end
print("ColisionFreidora: todo bien")
