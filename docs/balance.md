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

## Choques que encontró la hoja

- Locales dice máximo **2 freidoras** en el local 1, pero el juego deja
  comprar **5** (Freidoras.Maximo).
- Locales cobra la mudanza al local 2 en **5K**, y la 2ª freidora cuesta
  **800** y la 5ª **120K**: hay que decidir cuántas freidoras caben antes de
  mudarse.
- Vitrina: hoy no tiene niveles ni tope; la hoja trae las capacidades
  propuestas (12, 30, 75, 200, 500) sin costos.
