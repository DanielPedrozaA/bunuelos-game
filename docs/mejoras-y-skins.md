# Mejoras por nivel y skins

Última actualización: 18 de diciembre de 2026. Propuesta para revisar con Daniel.

**Cada nivel es una máquina distinta que se compra aparte.** Una paila de
nivel 1 no se mejora a nivel 2: el jugador compra la freidora de nivel 2 y
va a su **inventario**, desde donde la pone en el local donde quiera. Puede
poner y quitar máquinas cuando quiera, y **solo las que están puestas en el
local producen**. Decidido el 18 de diciembre de 2026; reemplaza las mejoras
en el lugar al estilo Clash of Clans. No hay tope de cuántas puedes comprar:
el límite es el espacio del local para las que pones. Cada nivel sigue cambiando la forma de manera evidente.
Las skins son aparte: cambian el material y el color, nunca el nivel.

## Lo único que se mejora en una máquina

El nivel no cambia nunca. Cada máquina puesta tiene solo dos mejoras, que se
pagan con plata (decidido el 18 de diciembre de 2026):

- **Producción:** produce más buñuelos por tanda.
- **Velocidad:** produce más seguido.

Cuántos pasos tiene cada mejora, cuánto suben y cuánto cuestan está por decidir
(se anotan en `docs/balance.md` y en la hoja de balance). Las mejoras son de esa
máquina; si la guardas en el inventario, se queda con ellas.

## Reglas visuales

- **El nivel cambia la silueta.** De un nivel al siguiente cambian el tamaño,
  la forma o se agregan partes grandes (campana, chimenea, banda, cúpula).
  Un jugador debe poder decir el nivel de una pieza ajena desde lejos.
- **Los materiales suben con el nivel:** barro y madera → aluminio → acero
  inoxidable → acero con color y luces → oro.
- **Más buñuelos a la vista en cada nivel.** La pila de buñuelos es la
  "barra de progreso" que se ve.
- **El nivel máximo tiene algo animado** (vapor, buñuelos que giran o
  saltan, luces) que solo existe en ese nivel.
- **La skin no tapa el nivel.** Una skin cambia colores y materiales de las
  piezas `Grupo__nombre`, pero respeta la silueta del nivel. Así una freidora
  de lava nivel 2 se ve distinta de una de lava nivel 5.
- Presupuesto: 300 a 1.500 triángulos por pieza y nivel.

## Freidora (generador de buñuelos)

| Nivel | Modelo | Producción (provisional) |
| --- | --- | --- |
| 1 | "La paila del abuelo": paila de barro gordita con franja amarilla y puntos rojos, fogón de ladrillos con llamas, aceite que burbujea, espumadera y mesita con pirámide de buñuelos | 1 cada 5 s |
| 2 | "La paila a gas": estufa roja con patas y llamas azules, paila de aluminio grande, pipeta de gas, escurridor con buñuelos y el primer buñuelo poco común (verde con anillo de brillo) | 2 cada 5 s |
| 3 | "La freidora doble": gabinete rojo y de acero con dos pozos, canastas que suben y bajan solas, campana roja con chimenea que echa humo, rampa que lleva los buñuelos a una bandeja y el buñuelo raro azul | 4 cada 5 s |
| 4 | Freidora industrial con banda transportadora y bandeja de salida | 8 cada 5 s |
| 5 | Mega freidora dorada con tanque, chimenea y buñuelos flotando | 16 cada 5 s |

Rediseño 18 dic 2026: las freidoras se rediseñan una por una en `tools/disenio/` (ver su README), cada una con su ícono para el libro en `art/iconos/`. Nivel 1 listo: ~2.500 triángulos, sin letrero; burbujas, vapor y llamas van como partículas en Roblox. Nivel 2 listo: ~2.900 triángulos. Nivel 3 listo: ~3.300 triángulos.

Skins: lava, hielo, oro, caldero de bruja, neón.

## Vitrina (capacidad de venta y lo que se puede robar)

**Pendiente:** diseñar niveles distintos de vitrina, uno por uno, como las
freidoras (lo hace el hilo de diseño; ver `tools/disenio/README.md`).

| Nivel | Modelo | Capacidad (provisional) |
| --- | --- | --- |
| 1 | Bandeja metálica sobre mesa de madera con trapo de cuadros | 12 |
| 2 | Vitrina pequeña de vidrio recto sobre mostrador | 30 |
| 3 | Vitrina de vidrio curvo, luz cálida, dos pisos | 75 |
| 4 | Vitrina larga de tres pisos con letrero de precios | 200 |
| 5 | Vitrina gigante dorada con cúpula y bandeja giratoria | 500 |

Skins: acuario, cofre pirata, diamante.

## Resto de piezas (por modelar)

| Pieza | Nivel 1 | Nivel 3 | Nivel 5 | Skins |
| --- | --- | --- | --- | --- |
| Amasadora | Bowl y cuchara de palo | Batidora planetaria de panadería | Amasadora robot con brazos | Robot, steampunk, licuadora gigante |
| Horno | Horno de barro | Horno de piso de acero | Horno rotativo gigante con vidrio | Barro, volcán, nave espacial |
| Caja registradora | Cajón de madera con monedas | Caja con pantalla y datáfono | Caja dorada que escupe billetes | Tragamonedas, cofre, terminal sci-fi |
| Café y tinto | Olla y pocillos | Greca grande | Máquina de espresso doble | Barril, plata, café espacial |
| Avena y kumis | Jarra de vidrio | Dispensador de un grifo | Dispensador triple con luces | Poción, lava de avena, laboratorio |
| Nevera de bebidas | Nevera de icopor | Nevera vertical de una puerta | Nevera de tres puertas iluminada | Ártica, arcade, portal |
| Mesas | Mesa plástica y butacos | Mesas de madera | Mesas con sombrilla y luces | Rimax, trono, flotantes |
| Bóveda | Alcancía de marrano | Caja fuerte | Cuarto frío blindado | Cofre mágico, banco suizo, glaciar |

Los niveles 2 y 4 son intermedios entre las columnas.

## Cómo encaja con el diseño

- Producción (freidora, amasadora, horno) y ventas (vitrina, caja, clientes)
  suben por separado, que es la tensión de `docs/diseno.md`.
- La vitrina define cuántos buñuelos expuestos hay, y por tanto cuánto se
  puede robar en un raid. Subirla es más ganancia y más riesgo.
- Las skins son buen producto de Robux ("decoración exclusiva"), y no dan
  ventaja de producción.

## Archivos

- `tools/generar_freidoras.py` y `tools/generar_vitrinas.py` generan los
  cinco niveles de cada pieza, exportan `art/export/freidora_nN.fbx` y
  `art/export/vitrina_nN.fbx`, y un render de la fila de niveles en
  `art/renders/`.

## Por decidir

- Precio de cada máquina por nivel y cómo sube al comprar varias del mismo nivel.
- Pasos, efecto y costo de las mejoras de producción y de velocidad.
- Si el local desbloquea qué niveles aparecen en la tienda (por ejemplo, nv 4 y 5 solo desde la panadería grande).
- Si se pueden vender las máquinas del inventario (devolver parte de la plata) o solo guardarlas.
- Cuántas skins por pieza en el lanzamiento.
