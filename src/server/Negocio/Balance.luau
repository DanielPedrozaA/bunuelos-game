-- Balance: todos los números del juego en un solo lugar (precios, producción,
-- tiempos, probabilidades). Los scripts del servidor leen de aquí.
--
-- La hoja de balance (docs/balance.md tiene el enlace y las reglas) muestra
-- estos mismos valores ordenados por categoría. Si cambias un número:
--   1. cámbialo aquí (o en la hoja y pide que lo pasen aquí),
--   2. que la hoja y este archivo digan lo mismo,
--   3. si toca la curva de progreso, corre tools/simular_progreso.py.
--
-- Las listas van por nivel: el primer valor es el nivel 1, el segundo el nivel 2...
local Balance = {}

-- Economía general
Balance.Economia = {
	PrecioBunuelo = 10, -- plata por buñuelo vendido (antes de multiplicadores)
	PlataInicial = 0,
	BunuelosIniciales = 12, -- los que trae la vitrina al empezar
	PremioPorMeta = 1, -- premio de la montaña: plata por cada buñuelo de la meta (100 -> 100)
}

-- Freidoras (el generador principal): cada una puesta produce sola, por segundo
Balance.Freidora = {
	Maximo = 5, -- freidoras PUESTAS a la vez en el local; las guardadas en la bodega no tienen tope
	ProduccionPorSegundo = { 0.2, 0.4, 1.2, 3, 8 }, -- buñuelos por segundo que produce cada freidora puesta, por nivel
	TickSegundos = 1, -- cada cuánto el servidor suma la producción (un solo bucle para todos)
	-- cada nivel es una máquina distinta que se compra aparte: nada se mejora en el lugar
	Precios = { 50, 100, 1200, 12000, 120000 }, -- precio de una freidora de cada nivel (la primera la regala el tutorial)
	-- colocar (PonerFreidora): el servidor valida todo
	Escala = 0.9, -- un poco más chicas para que quepan y quede pasillo (el cliente la lee de CatalogoFreidoras.Escala)
	EsperaPoner = 0.2, -- segundos mínimos entre dos pedidos de colocar del mismo jugador
	ReduccionCaja = 0.2, -- studs que se achica la caja de colisión por lado (tolera roces)
	InventarioPrueba = { 0, 0, 0, 0, 0 }, -- SOLO en Studio: regalo para probar si no hay inventario guardado; no se guarda
}

-- Banda transportadora (multiplica lo que fríen solas)
Balance.Banda = {
	Activa = false, -- false: no se vende, no se ve y no multiplica (no se usa por ahora)
	Nombres = { "Banda transportadora", "Banda doble", "Banda turbo dorada" },
	Costos = { 10000, 80000, 400000 },
	Mult = { 1.5, 2, 3 },
}

-- Caja y cajero
Balance.Caja = {
	CajeroAutomatico = true, -- la caja cobra sola desde el primer cliente; false = el cajero se compra (CostoCajero)
	CostoCajero = 3000,
	EsperaCajero = 1.2, -- segundos que tarda el cajero en atender a cada cliente
}

-- Clientes
Balance.Clientes = {
	CompraMin = 1, -- buñuelos que pide: entre CompraMin y CompraMax
	CompraMax = 3, -- ... multiplicado por (1 + 2 x (suma de niveles de las freidoras - 1))
	Cada = 6, -- segundos entre clientes (baja 1 por cada nivel de la mejor freidora, mínimo 2)
	MaxActivos = 2, -- clientes a la vez al empezar (sube 1 cada 2 niveles, tope 4)
	TopeActivos = 4,
	Paciencia = 30, -- segundos que espera el primero de la fila
	Propina = 0.5, -- fracción extra si lo atienden antes de gastar la mitad de la paciencia
	ProbAmigo = 0.6, -- probabilidad de que el cliente sea un amigo del jugador
	ProbAtuendoAmigo = 0.5, -- probabilidad de que un amigo llegue con atuendo típico
	ProbComer = 0.5, -- probabilidad de que se siente a comer
	VidaMaxima = 150, -- segundos; si se enreda en el camino, desaparece
}

-- Bóveda y robos
Balance.Robos = {
	CostosBoveda = { 2000, 25000, 300000 }, -- nivel 1, 2, 3
	Protege = { [0] = 0, 0.5, 0.75, 0.9 }, -- fracción de buñuelos protegida por nivel de bóveda
	Tope = 0.15, -- se roba como mucho este % de lo expuesto
	Escudo = 5 * 60, -- segundos de escudo después de que te roban
	EsperaLadron = 60, -- segundos entre robos del mismo ladrón
	Novato = 1000, -- no se le puede robar a quien ha frito menos de esto
	Multa = 0.05, -- de la plata del ladrón, al dueño, si lo atrapan
	Defensa = 14, -- studs del dueño a su vitrina para atrapar al ladrón
}

-- Primer minuto (tutorial)
Balance.Inicio = {
	TurboMult = 2, -- el aceite turbo multiplica lo que se fríe
	TurboSegundos = 120,
	EsperaRegalo = 8, -- segundos después de la primera venta
}

-- Renacer (etapas)
Balance.Renacer = {
	Base = 1e6, -- plata para salir de la etapa 1
	Salto = 1000, -- cada etapa multiplica producción, precios y el costo de renacer
}

-- Guardado
Balance.Guardado = {
	Cada = 60, -- segundos entre guardados automáticos
}

return Balance
