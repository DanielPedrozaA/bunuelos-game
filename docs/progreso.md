# Curva de progreso

Meta: que siempre haya algo nuevo cerca. Hitos por tiempo de juego:

| Minuto | Qué pasa (jugador promedio) |
|---|---|
| 1 | Termina el tutorial: atendió al primer cliente, compró la paila de gas (nivel 2) y la puso |
| 3 | Objetivo de 5 clientes; tiene 2 pailas de gas y compra la freidora doble |
| 5 | Compra otra freidora doble (el cajero ya cobra solo desde el inicio) |
| 10 a 15 | 2 freidoras industriales y la bóveda |
| 35 a 40 | Mega freidora dorada (nivel 5) |
| 70 | Cocina toda de oro |
| 120 | Renacer |

## Precios

| Qué | Precios |
|---|---|
| Comprar una freidora (de nivel 1, 2, 3, 4, 5) | 50, 100, 1.200, 12.000, 120.000 |
| Cajero | gratis (`Balance.Caja.CajeroAutomatico = true`; con false vuelve a costar 3.000) |
| Banda (nivel 1, 2, 3; desactivada por ahora) | 10.000, 80.000, 400.000 |
| Bóveda | 2.000, 25.000, 300.000 |
| Renacer | 1M (luego x1.000 por etapa) |

## De dónde salen

Los clientes compran `1 a 3 × (1 + 2 × (suma de niveles de las freidoras − 1))`
buñuelos a 10 cada uno. Con más freidoras y mejores, piden más: así la plata
crece con la cocina y no se estanca al final.

`tools/simular_progreso.py` simula a un jugador que sigue los objetivos en orden
(Python normal, sin Blender). Con los precios de arriba da: paila de gas al minuto
0,5, freidora doble 2,1, cajero 4, industrial 10,8, mega dorada a los 37, cocina
de oro a los 71 y renacer a los 120 (sin freír a mano y con la banda desactivada).
Es una estimación: hay que confirmarla mirando jugar a niños de verdad.

Los objetivos están en `src/server/Negocio/Objetivos.legacy.luau`.
