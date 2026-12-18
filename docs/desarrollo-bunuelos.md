# Desarrollo de los buñuelos por rareza

Cómo se espera que se haga cada buñuelo del catálogo (50 diseños en 7 rarezas)
y en qué orden. Los números de esta página son **provisionales**: solo la
cantidad de diseños por rareza está decidida. **Las probabilidades y los
valores de venta todavía no son los definitivos**: están de ejemplo para tener
una tabla que sume 100 % y se afinan con `docs/balance.md` cuando haya pruebas.

Contexto: `docs/diseno.md` (sección "Rarezas") y `docs/plan.md` (cuándo entra
cada cosa). Reglas de rendimiento y seguridad: `../AGENTS.md`.

## Estado

- El primer diseño, el **buñuelo dragón**, era de rareza **Legendario** y **no
  fue aprobado** por la gente. No entra al catálogo. Se conserva como referencia técnica (ver
  "Lo aprendido con el dragón").
- Hace falta otro diseño. Su objetivo principal es **aprender y dejar
  documentado el proceso**, no ser el más vistoso. Por eso el primero debe ser
  barato (común), y el segundo uno raro con brillo, para probar la variante
  cara. Ver "Orden de trabajo".

## Catálogo provisional

| Rareza | Diseños | Probabilidad (NO definitiva) | Por diseño | Venta (NO definitiva) |
| --- | --- | --- | --- | --- |
| Común | 12 | 44,5 % | 3,71 % | $10 |
| Poco común | 10 | 28 % | 2,80 % | $14 |
| Raro | 8 | 15 % | 1,88 % | $20 |
| Épico | 6 | 8 % | 1,33 % | $30 |
| Legendario | 6 | 3 % | 0,50 % | $45 |
| Mítico | 6 | 1,25 % | 0,21 % | $65 |
| OG | 2 | 0,25 % | 0,125 % | $120 |
| **Total** | **50** | **100 %** | | |

- La probabilidad de cada diseño es la de su rareza dividida entre los
  diseños de esa rareza. Así agregar o quitar un diseño no obliga a rehacer
  la tabla a mano.
- Las siete rarezas quedaron **decididas el 18 de diciembre de 2026**:
  Común, Poco común, Raro, Épico, Legendario, Mítico y OG (Common, Uncommon,
  Rare, Epic, Legendary, Mythical, OG), y `docs/diseno.md` ya las usa. El color
  de la rareza es aparte del color del buñuelo (el dragón era verde y
  Legendario).
- La freidora de nivel bajo debe sacar casi solo comunes y la de nivel alto
  puede sacar las raras (`docs/diseno.md`): los pesos dependen del nivel de la
  freidora, no son una tabla única.

## Presupuesto por rareza (propuesta, sin medir)

El jugador promedio es un niño en un Android barato. El dragón, que era un
Legendario, tenía 12.898 triángulos, 49 huesos y se animaba cada cuadro: eso
no se puede repetir en los 50 diseños, y además **quedó por encima** del
presupuesto de Legendario de la tabla de abajo. Roblox acepta hasta 20.000 triángulos por malla, pero nuestro tope debe
salir de pruebas en el teléfono (`docs/pruebas-android.md`).

| Rareza | Triángulos | Acabado | Animación |
| --- | --- | --- | --- |
| Común, poco común | 300 a 800 | Color por grupo, sin texturas | Ninguna o un Tween |
| Raro, épico | 1.000 a 2.500 | Color por grupo y un material brillante | Brillo con `EmissiveStrength` o un `Emit` |
| Legendario, mítico | 3.000 a 6.000 | Puede usar `SurfaceAppearance` si la prueba lo aguanta | Brillo y pocos huesos |
| OG | Hasta unos 12.000 | `SurfaceAppearance` y brillo | Brillo y huesos |

Esas cifras son una hipótesis. Se confirman o se cambian con la prueba de
"Orden de trabajo", paso 4. Si un Legendario como el dragón (12.898
triángulos) aguanta en el Android de prueba, el presupuesto de Legendario sube;
si no, un Legendario con ese nivel de detalle hay que recortarlo.

Reglas que valen para todos (de `../AGENTS.md`): piezas chicas sin sombra,
`CanQuery` y `CanTouch` apagados, luces sin sombras, nada con física cerca del
jugador (animar con Tween y anclado), tope si una pieza se repite mucho.

## La ficha de cada buñuelo

Antes de modelar se llena una ficha corta y se guarda junto al script. Sin
ficha no se modela.

- `id`: minúsculas con guion bajo, por ejemplo `clasico`.
- Nombre (en español, es lo que ve el jugador) y descripción de una línea.
- Rareza.
- Colores (hasta 3) y cobertura (azúcar, miel, chispas, etc.).
- Elementos prohibidos (por ejemplo: nada de texto, nada de marcas, nada
  agresivo: el público es infantil).
- Tamaño en studs. Referencia: el buñuelo normal es el de `Bunuelo__plantilla`.
- Animación: ninguna, Tween, brillo, o huesos.
- Presupuesto de triángulos según su rareza.
- Peso dentro de su rareza (por defecto 1) y valor de venta, que van a
  `Balance.luau`.

## Del diseño al juego

Cada buñuelo sigue estos pasos, en este orden. Un paso no empieza si el
anterior no está verificado.

1. **Ficha.** La aprueba Daniel antes de seguir.
2. **Modelo en Blender.** Un script en `tools/disenio/bunuelo_<id>.py`, como
   las freidoras: se puede rehacer y ajustar sin perder nada. Piezas
   `Grupo__nombre` (ver `docs/decisiones.md`); el grupo decide color y
   material en `CopiasNegocio.legacy.luau`.
3. **Exportar.** `tools/disenio/exportar.py` deja `art/blender/bunuelo_<id>.blend`
   y `art/export/bunuelo_<id>.fbx`. Revisar el conteo de triángulos que imprime
   contra el presupuesto de la rareza. Los `.blend`, `.fbx` y `.png` van por Git
   LFS.
4. **Ícono.** `tools/disenio/icono.py` genera el del libro en `art/iconos/`.
5. **Importar en Studio.** Después de importar se verifica siempre: cantidad de
   mallas, triángulos, escala (en studs), orientación, anclado y posición. Se
   nombra, se pone el `PrimaryPart` y se registra el ID del asset.
6. **Conectar al juego.** El buñuelo se agrega al catálogo (ver "Dónde viven los
   datos") y el servidor lo puede sacar.
7. **Probar.** En Play, junto al personaje, varias copias a la vez, y en el
   Android de `docs/pruebas-android.md`. Se anota en esa tabla.

### Subir assets

- Todo asset subido es permanente: la API no permite borrarlo, solo el Creator
  Dashboard. **Antes de subir, preguntar** (`../AGENTS.md`).
- Validar todo en local antes de subir (triángulos, UV, tamaño). Una
  importación fallida igual deja un asset.
- Subir de a pocos, nunca los 50 de una vez, y guardar cada ID.
- Si `open_cloud_invoke` falla con `Header x-api-key has a value too long`, el
  token de Studio es demasiado largo (con las más de cien permisos activos).
  Se resuelve dejando activos solo `asset:read` y `asset:write` mientras se
  sube, o importando a mano con Asset Manager.
- Una corrección en la copia ya insertada no cambia el asset subido. Si hay
  que corregir geometría, se vuelve a subir; si solo hay que corregir un script,
  no.

## Dónde viven los datos

Propuesta, todavía sin crear:

- Un solo módulo con el catálogo (id, nombre, rareza, peso, valor, asset,
  animación). De ahí lo leen el servidor, el libro (Buñuelopedia) y las
  herramientas. Los números se cambian en `Balance.luau`, no en cada script.
- **El servidor decide.** El resultado de cada tirada, el valor de venta y el
  inventario se calculan solo en el servidor. El cliente solo muestra. Si un
  RemoteEvent trae un id de buñuelo, el servidor valida que exista y que el
  jugador lo tenga.
- Si algún día se pagan tiradas con Robux, hay que mostrar las probabilidades y
  revisar `PolicyService` antes. Pensarlo desde el diseño de datos.

## Lo aprendido con el dragón

Datos del proceso que no están en ningún otro lado:

- Importamos un GLB con un esqueleto de 49 huesos y cinco mapas PBR. Studio
  los asignó solos (color, normales, rugosidad, metalicidad y máscara
  emisiva), sin subir texturas aparte.
- Un GLB en metros llega con 1 m = 1 stud, 3,57 veces más chico de lo
  esperado. Se corrige con `Model:ScaleTo`.
- En el place está `StreamingEnabled = true`. Un modelo puede llegar al
  cliente **antes que sus hijos** y también salir y volver a entrar. Un script
  de cliente no puede asumir que la malla, los huesos o el `SurfaceAppearance`
  ya están: espera con tiempo límite y avisa con `warn` si falta algo. Para
  modelos de una sola pieza lógica sirve `ModelStreamingMode = Atomic`.
- Una sola conexión a `PreRender` por modelo, y desconectarla antes de crear
  otra.
- El tinte emisivo se **multiplica** con el color base: un tinte lima sobre
  dorado sale amarillo. Se ajustó a (110, 255, 20) y se verificó en Play.
- Verificar siempre midiendo (`Bone.Transform`, `EmissiveStrength` en un ciclo
  de 4 s) y con una captura dentro del juego, no solo en Edit.
- Quitamos el `BloomEffect` del script original por costo en móviles.
- La parte de rendimiento en un celular real **sigue sin medirse**. Limitar la
  distancia de actualización no demuestra nada por sí solo.

## Orden de trabajo

1. Decidir cómo se muestra un buñuelo en el juego: modelo 3D, ícono o ambos, y
   a qué tamaño. De eso depende el presupuesto de triángulos.
2. Definir los 50 (nombre, rareza, descripción corta) en una tabla de fichas,
   con los valores marcados como provisionales.
3. Hacer **un común** de punta a punta por la ruta barata y documentar cada
   tropiezo en este archivo.
4. Hacer **un raro con brillo** para probar la variante cara y **medir ambos en
   un Android**. Con esos números se corrigen los presupuestos.
5. Con el proceso probado, automatizar lo repetitivo (validaciones del
   exportador, registro de IDs).
6. Recién entonces, el resto del catálogo, de común hacia arriba. Los
   legendarios, míticos y OG, al final.

## Definición de listo

Un buñuelo está listo cuando:

- La ficha está aprobada y el modelo respeta su presupuesto de triángulos.
- Se importó, se verificó (escala, orientación, anclado) y su ID quedó
  registrado.
- Sale en el juego con su probabilidad y su valor, decididos por el servidor.
- Tiene ícono en el libro y todo texto está en español.
- Se probó en Play y en un Android, con las pruebas anotadas en
  `docs/pruebas-android.md`.

## Pendiente

- Elegir el primer diseño (común) y el segundo (raro con brillo).
- Decidir si poco común y OG entran en `docs/diseno.md`.
- Cómo se ve el buñuelo en el juego (modelo, ícono o ambos).
- Presupuestos de triángulos reales, tras medir en Android.
- Si el catálogo se guarda en JSON o en un módulo de Luau.
