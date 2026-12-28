# Curva de progreso

Meta: que siempre haya algo nuevo cerca. Hitos por tiempo de juego:

| Minuto | Qué pasa (jugador promedio) |
|---|---|
| 1 | Termina el tutorial: frió, atendió al primer cliente y compró la paila de gas (nivel 2) |
| 3 | Objetivos de tandas doradas y 5 clientes; tiene 2 pailas de gas y compra la freidora doble |
| 5 | Contrata al cajero (la fila se atiende sola) y compra otra freidora doble |
| 10 | Banda y freidora industrial |
| 25 a 30 | Mega freidora dorada (nivel 5) y banda nivel 2 |
| 60 a 80 | Banda nivel 3 y cocina toda de oro |
| 120 | Renacer |

## Precios

| Qué | Precios |
|---|---|
| Comprar una freidora (de nivel 1, 2, 3, 4, 5) | 50, 100, 1.200, 12.000, 120.000 |
| Cajero | 3.000 |
| Banda (nivel 1, 2, 3) | 10.000, 80.000, 400.000 |
| Bóveda | 2.000, 25.000, 300.000 |
| Renacer | 1M (luego x1.000 por etapa) |

## De dónde salen

Los clientes compran `1 a 3 × (1 + 2 × (suma de niveles de las freidoras − 1))`
buñuelos a 10 cada uno. Con más freidoras y mejores, piden más: así la plata
crece con la cocina y no se estanca al final.

`tools/simular_progreso.py` simula a un jugador que sigue los objetivos en orden
(Python normal, sin Blender). Con los precios de arriba da: paila de gas al minuto
0,5, freidora doble 1,4, cajero 2,5, banda 6,2, industrial 9,1, mega dorada a los 23,
banda 2 a los 28, banda 3 a los 60, cocina de oro a los 79 y renacer a los 128.
Es una estimación: hay que confirmarla mirando jugar a niños de verdad.

Los objetivos están en `src/server/Negocio/Objetivos.legacy.luau`.
