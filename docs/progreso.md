# Curva de progreso

Meta: que siempre haya algo nuevo cerca. Hitos por tiempo de juego:

| Minuto | Qué pasa (jugador promedio) |
|---|---|
| 1 | Termina el tutorial: frió, atendió al primer cliente y mejoró la freidora a nivel 2 |
| 3 | Objetivos de tandas doradas y 5 clientes; compra la 2ª freidora |
| 5 | Contrata al cajero (la fila se atiende sola) y compra la 3ª freidora |
| 10 | Compra la banda |
| 30 | Freidora de oro (nivel 5) y banda nivel 2 |
| 60 | 5ª freidora y banda nivel 3 |
| 120 | Renacer |

## Precios

| Qué | Precios |
|---|---|
| Freidora nueva (2ª a 5ª) | 800, 5.000, 25.000, 120.000 |
| Mejorar freidora (a nivel 2, 3, 4, 5) | 100, 700, 4.000, 35.000 |
| Cajero | 3.000 |
| Banda (nivel 1, 2, 3) | 10.000, 80.000, 400.000 |
| Bóveda | 2.000, 25.000, 300.000 |
| Renacer | 1M (luego x1.000 por etapa) |

## De dónde salen

Los clientes compran `1 a 3 × (1 + 2 × (suma de niveles de las freidoras − 1))`
buñuelos a 10 cada uno. Con más freidoras y mejores, piden más: así la plata
crece con la cocina y no se estanca al final.

`tools/simular_progreso.py` simula a un jugador que sigue los objetivos en orden
(Python normal, sin Blender). Con los precios de arriba da: nivel 2 al minuto
0,5, 2ª freidora 1,6, cajero 3,6, 3ª freidora 5,8, banda 10, nivel 5 a los 22,
banda 2 a los 31, 5ª freidora a los 42, banda 3 a los 70 y renacer a los 128.
Es una estimación: hay que confirmarla mirando jugar a niños de verdad.

Los objetivos están en `src/server/Negocio/Objetivos.legacy.luau`.
