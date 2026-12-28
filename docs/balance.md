# Balance: todos los números del juego

Última actualización: 18 de diciembre de 2026.

Los números del juego viven en **un solo archivo**:
`src/server/Negocio/Balance.luau`. Los scripts del servidor leen de ahí
(freidoras, banda, caja, clientes, robos, tutorial, renacer, guardado).

Para revisarlos y cambiarlos sin leer código hay una **hoja de balance** con
una pestaña por categoría (freidoras, rarezas, vitrinas, máquinas, locales,
clientes, bóveda y robos, eventos, progreso):
https://claude.ai/artifact/SiKiqvJqRCKkeWRn2JPyKW

## Cómo cambiar un número

1. Decidan el cambio mirando la hoja.
2. Cámbienlo en `Balance.luau` (la columna "En el código" de la hoja dice
   cuál es la variable) y actualicen la hoja para que digan lo mismo.
3. Si toca precios o producción, corran `python3 tools/simular_progreso.py`
   y comparen con la curva de `docs/progreso.md`.
4. Un PR pequeño, como siempre.

## Qué NO está todavía en `Balance.luau`

La columna **Estado** de la hoja dice cuáles números ya están en el juego:

- **En el juego:** ya sale de `Balance.luau`.
- **Propuesta:** está en los documentos pero el juego no lo usa (rarezas,
  niveles de vitrina, locales, chiva). Cuando se construya cada cosa, sus
  números se agregan a `Balance.luau` y pasan a "En el juego".
- **Por decidir:** falta la regla o el número.

Pendientes conocidos:

- `src/client/Negocio/FreirBarra.local.luau` tiene copia de `Dura` y `Quema`
  (la barra de freír). Si cambian, hay que cambiarlos allá también.
- Los costos del libro y las misiones salen de los atributos que ponen los
  scripts del servidor, así que no tienen copia.
- La función `corto` (números grandes) sigue copiada en varios scripts.

## Cambio de diseño: máquinas separadas por nivel (18 dic 2026)

**En el código desde el 28 de diciembre de 2026:** precio por nivel
(`Freidora.Precios`: 50, 100, 1.200, 12.000, 120.000), compra en la Tienda del
libro e inventario sin tope (la Bodega del libro). El jugador pone cada freidora
donde quiera (`Colocacion.local.luau`), hasta 5 puestas a la vez
(`Freidora.Maximo`); con 5, primero guarda una. Solo producen las puestas, por
segundo (`ProduccionPorSegundo`). Ya no se fríe a mano y la banda está
desactivada (`Banda.Activa = false`). **Falta:** las dos mejoras de producción y
velocidad y actualizar la hoja de balance. Lo de abajo es el
análisis original.

Cada nivel de una máquina es un objeto distinto que se compra aparte y va al
inventario; el jugador pone y quita las que quiera y **solo las puestas en el
local producen**. Ya no se sube de nivel en el lugar, y no hay tope de
cantidad comprada, solo el espacio del local. Impacto:

- `Balance.luau`, `Freidoras.Maximo` (5): el tope de cantidad desaparece. Hay
  que decidir el tope técnico para Android o el espacio por local.
- `Freidoras.CostoMejora` (100, 700, 4.000, 35.000) deja de ser "pasar de N a
  N+1". La única mejora que queda en una máquina es **producir más** y
  **producir más rápido** (pasos, efecto y costo por decidir; se agregan a
  `Balance.luau`). El **precio de comprar** la freidora de cada nivel sale de
  una tabla nueva. Hoy
  `Costos` (800, 5.000, 25.000, 120.000) es el precio de la 1ª, 2ª, 3ª... y
  sube por cantidad: hay que unificar en una tabla de precio por nivel.
- `Freidoras.legacy.luau`: se quita el botón Mejorar y `MejorarFreidora`, y la
  compra debe dejar elegir el nivel; `NivelMax` y `SumaNiveles` se calculan con
  las máquinas puestas. Clientes usa `SumaNiveles`.
- Libro (`Libro.local.luau`): la pestaña de mejoras desaparece y cada nivel es
  un producto de la tienda.
- Guardado: hay que guardar el inventario (cada máquina con su nivel) y cuáles
  están puestas y dónde. `Freidoras.legacy.luau`: la producción, `NivelMax`,
  `SumaNiveles` y los clientes cuentan solo las máquinas puestas, no las del
  inventario.
- Rarezas (siete, con sus probabilidades de `docs/desarrollo-bunuelos.md`):
  van a `Balance.luau` cuando se construyan.
- Simulador (`tools/simular_progreso.py`) y curva (`docs/progreso.md`): se
  rehacen con la compra de cada nivel.
- La hoja de balance (https://claude.ai/artifact/SiKiqvJqRCKkeWRn2JPyKW) tiene
  pestañas de freidoras, locales y progreso que dicen "mejorar" y "tope";
  hay que actualizarlas en cuanto se decidan los precios. Hasta entonces esos
  números están en "Por decidir".

## Choques que encontró la hoja

- Locales decía máximo **2 freidoras** en el local 1 y el juego dejaba
  comprar **5** (Freidoras.Maximo). Con la regla nueva ya no hay número fijo:
  manda el espacio del local.
- Locales cobra la mudanza al local 2 en **5K**, y la 2ª freidora cuesta
  **800** y la 5ª **120K**: hay que decidir cuántas freidoras caben antes de
  mudarse.
- Vitrina: hoy no tiene niveles ni tope; la hoja trae las capacidades
  propuestas (12, 30, 75, 200, 500) sin costos.
