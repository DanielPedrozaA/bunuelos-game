# Instrucciones para agentes

Juego de Roblox: cada jugador tiene su propio negocio de buñuelos.

## Código

- El código del juego es Luau. Los scripts de servidor van en `src/server`
  (`*.server.luau`, o `*.legacy.luau` para un Script con RunContext Legacy),
  los de cliente en `src/client` (`*.local.luau`, un LocalScript; no uses
  `*.client.luau`) y los módulos compartidos
  en `src/shared`.
- Roblox Studio sincroniza con Script Sync `src/server/Negocio` (servidor) y
  `src/client/Negocio` (cliente). Edita los scripts ahí; un archivo fuera de
  esas carpetas no llega al juego.
- Si Studio avisa de un conflicto de Script Sync, elige Keep Disk: manda lo
  que está en el repo.
- Los scripts de `tools/` son Python para Blender (necesitan `bpy`), menos
  `tools/simular_progreso.py`, que es Python normal y se puede correr.
  No los ejecutes sin preguntar: sobrescriben `art/blender/*.blend` y
  `art/export/negocio.fbx`.

## Nombres de las piezas del modelo

- Cada pieza se llama `Grupo__nombre`, con dos guiones bajos. Ejemplo: `Piso__base`.
- El grupo decide el color, el material y la colisión en
  `src/server/Negocio/CopiasNegocio.legacy.luau`, y el código busca piezas por nombre
  (`Piso__base`, `Anden__acera`, `Bandeja__1`, `Bunuelo__plantilla`...).
- No renombres piezas existentes. Si hace falta una pieza nueva, sigue el
  mismo formato.

## Textos

- Todo texto que ve el jugador va en español.

## Rendimiento y claridad

El jugador promedio es un niño en un celular barato (ver `docs/pruebas-android.md`).
Todo cambio tiene que verse bien y correr ahí sin calentar el teléfono.

- Nada de rearmar modelos enteros cuando cambia un número: agregar o quitar
  solo las piezas que cambian (como la vitrina y la montaña).
- Toda pieza que se repite muchas veces lleva un tope (la montaña: 220).
- Piezas chicas sin sombra (`CastShadow = false`), y `CanQuery`/`CanTouch` en
  false si nadie las toca. Luces sin sombras.
- Efectos de un solo golpe (`Emit`) en vez de partículas siempre prendidas.
- Nada que caiga o rebote con física cerca del jugador: animar con Tween y
  anclado, para no empujarlo.
- Fácil de entender sin leer: una acción a la vez, texto corto en el centro,
  y que todo se pueda hacer con el dedo y con control (nada de "presiona R").

## Seguridad

- El servidor no confía en valores del cliente. Todo lo que llegue por
  RemoteEvent o RemoteFunction se valida en el servidor (tipo, rango y
  permiso) y el servidor decide el resultado: precios, cantidades, dinero,
  inventario.

## Acciones que requieren preguntar antes

- Publicar el juego o subir assets a Roblox.
- Borrar datos: DataStores, archivos del repo o assets.

## Flujo de trabajo

- Todo cambio entra por una rama y un pull request. Nunca hagas commit
  directo en `main`.
- No hagas commit ni push sin que te lo pidan.
