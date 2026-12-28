# Bread for Now: diseño del juego

Última actualización: 17 de diciembre de 2026.

## Visión

Bread for Now es un tycoon de Roblox donde cada jugador recibe un terreno, monta su tienda de buñuelos y la expande hasta tener el local más grande y de mayor producción.

El juego tiene tres pilares:

- **Construir y decorar:** la tienda empieza vacía y el jugador la llena con piezas que producen y embellecen.
- **Producir y vender:** los buñuelos se convierten en plata, y la plata paga la expansión.
- **Defender y atacar:** más adelante, los jugadores pueden asaltar las tiendas de otros y deben proteger la suya.

El estilo visual es Roblox low poly, no visual ia, simple y colorido, con identidad colombiana.

### Guía de estilo: "Juguete de panadería"

Así se llama el estilo de las piezas que se hacen en Blender, para que Iguana,
Daniel y los agentes hablen de lo mismo. Es *low poly de juguete*: se ve como
una pieza de plástico o plastilina de una juguetería, no como una foto.

- **Formas gordas y redondeadas.** Siluetas simples y grandes, bordes con bisel
  suave, sin esquinas filosas. Una pieza se reconoce en silueta, de lejos y en
  una pantalla chica.
- **Pocos triángulos.** 300 a 1.500 por pieza y nivel. Los detalles chicos van
  pintados en el color, no modelados.
- **Colores planos y saturados**, sin texturas realistas. Amarillo y rojo de
  panadería como base; café tostado para la masa; acentos de crema y azul
  cielo. Cada pieza usa 3 a 5 colores.
- **Contorno oscuro en los íconos** (café casi negro) para que se lean en el
  libro de la tienda.
- **Materiales que suben con el nivel:** barro y madera, aluminio, acero,
  acero con color y luces, oro (ver `docs/mejoras-y-skins.md`).
- **Todo con vida:** burbujas, vapor, llamas y rebotes. Van como partículas y
  animaciones con Tween, no como piezas pesadas ni física.
- **Lo colombiano es subtexto:** mariposas amarillas, ruanas, sombrero
  vueltiao, cumbia. Un guiño, no un cartel.
- **No es** realista, ni "visual IA", ni minimalista oscuro, ni voxel.

## Loop principal

El jugador produce buñuelos, los vende por plata y reinvierte esa plata en producir y vender más.

1. Las freidoras producen buñuelos, que se acumulan en la bandeja o vitrina de la tienda.
2. Llegan clientes, que se ven caminando hasta la tienda, y compran buñuelos. Cada venta da plata.
3. Con la plata el jugador compra freidoras mejores, más mostrador, decoración o un local más grande.
4. Más capacidad y más producción dan más ventas, y el ciclo continúa.

## Economía

La moneda de compra es la plata, y la plata sale de vender buñuelos, y esa decisión ya está tomada.

| Recurso | Qué es | Para qué sirve |
| --- | --- | --- |
| Buñuelos | Lo que producen las freidoras | Se venden a los clientes; los que están expuestos se pueden robar en un raid |
| Plata | Lo que se gana al vender | Comprar freidoras, locales, decoración y defensas |

Hay dos líneas de crecimiento que se equilibran entre sí:

- **Producción:** más freidoras y de mejor nivel. Cada nivel es una máquina
  distinta que se compra aparte y va al inventario; el jugador pone y quita las
  que quiera, y solo las que están puestas en el local producen. El nivel de
  una máquina nunca cambia (decidido el 18 de diciembre de 2026). La única
  mejora que tiene una máquina es **producir más** y **producir más rápido**
  (ver `docs/mejoras-y-skins.md`). El límite es el espacio del local, no un
  número de máquinas.
- **Ventas:** más clientes, más mostrador, mejor precio.

Si solo se mejora una, la otra se vuelve el cuello de botella. Esa tensión es lo que da decisiones al jugador.

Se pueden robar buñuelos y plata (decidido el 18 de diciembre de 2026), siempre con tope por robo y con escudos. Las mejoras compradas nunca se roban.

Los números son grandes a propósito, con un estilo "brainrot": costos y ganancias en miles, millones y más, para que el jugador sienta que maneja mucha plata. Falta definir cómo se muestran.

**Monetización con Robux**

- Decoración exclusiva que solo se consigue con Robux.
- Pases de producción.
- Terrenos o locales más grandes.
- Escudos de protección contra raids (ver Protecciones y balance).

## Terreno y locales

Cada jugador tiene su propio terreno, y dentro de él construye su local; comprar un local más grande es la meta principal de progreso.

Cada tamaño de local deja más espacio para freidoras, mesas y decoración. Decidido el 18 de diciembre de 2026: son cinco locales a los que el jugador se muda (panadería de barrio, panadería con cafetería, panadería grande, cocina con máquinas y fábrica gigante), llevando todas sus cosas y acomodándolas como quiera. La propuesta completa está en `docs/locales-y-progresion.md`.

La meta final es tener el local más grande y con mayor producción de todos.

Los jugadores pueden visitar el terreno de otros y ayudarles. Falta definir qué puede hacer un visitante.

## Producción

La freidora es el primer generador: el jugador la coloca donde quiera dentro de su lote y produce buñuelos de forma pasiva.

Valores actuales del prototipo, que son provisionales:

| Dato | Valor actual |
| --- | --- |
| Máximo de freidoras | 5 hoy en el código; la regla nueva es sin tope, solo el espacio del local (en el inventario caben las que sean) |
| Producción por freidora | 1 buñuelo cada 5 segundos |
| Costo | La primera es gratis (la da el tutorial); después 50, 250, 1.000 y 5.000 de plata |
| Freír a mano | Hoy en el prototipo: tocar la freidora da 1 buñuelo; la primera vez da 6. **Se quita** (decidido el 28 de diciembre de 2026): todo produce solo |
| Colocación | Hoy: botón en pantalla, vista previa, **R** gira 45°, clic coloca. Nueva (decidida, pendiente de código): fantasma libre que sigue la mirada, rojo si choca y verde o azul si está libre, imán suave apagable, botones en pantalla para rotar y cancelar (ver `docs/decisiones.md`, 2026-12-28) |
| Producción (nueva) | Generador automático: +X buñuelos por segundo, animación constante y numerito "+X buñuelo" encima, sin banda |

Falta que haya versiones mejores (los niveles de `docs/mejoras-y-skins.md`, que se compran como máquinas aparte) y poder recoger o mover una freidora ya colocada.

## Clientes

Los clientes NPC caminan desde un extremo de la acera hasta el mostrador, compran entre 1 y 3 buñuelos a 10 de plata cada uno y se van. Llega uno cada 6 segundos, con máximo 2 a la vez por negocio. Más o menos 6 de cada 10 tienen el avatar de un amigo del jugador, con su nombre encima, para que el jugador piense "¡yo conozco a ese!"; los demás son vecinos con nombres como "Doña Rosa". Valores provisionales en `src/server/Negocio/Clientes.legacy.luau`.

## Primer minuto

El primer minuto decide si Roblox muestra el juego en Home (bounce rate de los primeros 3 minutos) y si el jugador vuelve al día siguiente. La regla: **en 10 segundos el jugador ya está friendo y en 30 ya vendió.** Lo implementa `src/server/Negocio/Inicio.legacy.luau` y se prueba con `docs/pruebas-primer-minuto.md`.

| Tiempo | Qué pasa |
| --- | --- |
| 0-5 s | Aparece en su acera mirando una freidora gratis que brilla. Sin menú, intro ni pop-ups. |
| 5-10 s | La toca y fríe: la primera tanda da 6 buñuelos que saltan de la paila. |
| 10-30 s | Llega su primer cliente caminando y paga. |
| 30-45 s | Aparece la meta: una barra con lo que falta para la segunda freidora. |
| 45-60 s | Regalo: aceite turbo, todo frie el doble por 2 minutos. |
| 1-2 min | Compra su segunda freidora y termina el tutorial. |

- Una sola pista corta en el centro de abajo; el botón de la freidora aparece cuando ya hace falta.
- La recompensa diaria, "únete al grupo" y cualquier oferta de Robux van **después** del tutorial, una sola a la vez.
- El tutorial no explica lo que está lejos (raids, skins, renacer).
- Cada paso se registra en Analytics → Funnels: entró, frió, primer cliente pagó, recibió el turbo, compró la segunda freidora.

## Decoración y ambiente

El interior de la tienda empieza vacío, y la decoración da al jugador un motivo para gastar plata más allá de producir.

- Las piezas decorativas suman **ambiente**, un multiplicador suave de clientes o de lo que pagan. Así decorar ayuda a ganar, y no es solo estética.
- Para empezar basta con pocas piezas.
- Algunas piezas pueden cumplir doble función como defensa en los raids (rejas, cámaras, perros), de modo que decorar y proteger sea lo mismo.

Por definir: si el ambiente tiene un tope por tamaño de local y cómo se ve en el juego.

## Raids y defensa

Un jugador puede asaltar la tienda de otro para robarle buñuelos o sabotearla, y el dueño debe defenderla; el resultado puede dar pérdidas o ganancias a ambos. Se construye en la última fase.

Los raids funcionan contra jugadores conectados y desconectados. Propuesta de orden: construir primero la versión contra desconectados, que es la más simple de balancear.

**Reglas del robo**

- Se roban buñuelos expuestos y plata, con un tope por robo. Las mejoras compradas no.
- Un tope por raid, por ejemplo entre 10% y 20% del stock expuesto (valor por probar).
- El sabotaje es temporal: una freidora apagada unos minutos o clientes ahuyentados. Nunca se destruye una pieza que el jugador colocó.

**Apuesta del atacante**

- El atacante arriesga algo para atacar, como plata o "ganzúas".
- Si gana, se lleva parte del stock expuesto del defensor.
- Si falla, pierde lo apostado y eso pasa al defensor.

**El raid como juego**

Un minijuego corto: el atacante llega a la bandeja esquivando defensas antes de que suene la alarma.

**Defensas**

Son piezas del terreno: perros, rejas, cámaras, cerraduras, charcos de aceite caliente. El defensor recibe una notificación del ataque y un botón de venganza.

## Protecciones y balance

Sin protecciones, los jugadores grandes aplastan a los pequeños y la gente se va; estas reglas evitan que perder se sienta injusto.

- **Escudo después de un ataque**, por ejemplo 30 minutos (valor por probar).
- **Escudo para novatos** mientras aprenden el juego.
- **Emparejamiento por tamaño de local:** un local pequeño no ataca a uno grande ni al revés.
- **Enfriamiento** entre ataques al mismo jugador.
- **Servidor autoritativo:** el servidor decide el resultado de cada robo y cada venta, y no confía en valores que envíe el cliente.

El jugador puede comprar un **escudo** de protección contra raids, pagándolo con plata del juego o con Robux. Falta definir su duración y su precio.

## Hiperproducción: etapas sin fin

Decidido el 18 de diciembre de 2026. El chiste del juego es la **hiperproducción**:
pasar de una paila de barro a una máquina gigante que escupe millones de buñuelos,
y que siempre haya algo más grande. Todo crecimiento tiene que **verse en el mundo**,
no solo en un número.

**Etapas.** Cada etapa cambia el lote entero, no solo una pieza. Los 5 niveles de
freidora y vitrina de `docs/mejoras-y-skins.md` son la Etapa 1.

| Etapa | Nombre | Cómo se ve | Producción (orden) |
| --- | --- | --- | --- |
| 1 | El puesto | Paila de barro → mega freidora dorada; vitrinas 1 a 5 | decenas por segundo |
| 2 | Panadería | Máquinas y bandas transportadoras que cruzan el lote | miles |
| 3 | Fábrica | Líneas de producción, tubos y silos de masa | millones |
| 4 | Mega fábrica | Volcán de aceite, chimeneas que escupen buñuelos | miles de millones |
| 5+ | Ciudad buñuelo, luego el espacio | Edificios, cohetes, planetas de buñuelo | sin tope |

- Cada etapa multiplica la producción por ~1.000 y los números se muestran como
  12,3K · 4,56M · 7B · 1,2T · 3Qa · 9Qi.
- **Renacer** abre la siguiente etapa (un edificio o zona nueva), no es solo un
  multiplicador. Así el juego no se acaba.
- Etapa 1 se termina en ~15 minutos; los saltos entre niveles van más o menos a
  1, 5, 15 y 45 minutos (la primera compra nueva siempre en menos de 2).
- No se explica en el tutorial: las etapas siguientes se ven de lejos o con "?".

**Lo que ya está en el juego**

- **Montaña de buñuelos** (`src/server/Negocio/Montana.legacy.luau`): una pila en
  el parqueadero que crece con los buñuelos guardados. Uno por uno al principio,
  luego crece con el logaritmo y los buñuelos se agrandan (desde el 28 de diciembre
  de 2026 es solo un marcador del total, sin buñuelos que lleguen por banda; los
  mostradores muestran una cantidad visual según lo que tiene el jugador); tope de 220 piezas para
  que vaya bien en Android barato. Encima, el número en grande.
- **Metas de producción**: al pasar 100, 1K, 10K, 100K... buñuelos fritos (atributo
  `Producidos`) cae un buñuelo gigante del cielo sobre la montaña, llueven buñuelos,
  confeti, letrero "¡1K BUÑUELOS FRITOS!" y premio en plata igual a la meta.
- **Celebración al comprar freidora**: rebote, chispas, confeti, destello y letrero.
- **Freidoras nivel 1 a 5** (`ModelosFreidora.luau`): paila de barro, paila de gas,
  freidora doble, industrial con banda y mega freidora dorada. Todas fríen
  solas. Cada nivel se compra aparte en el libro y el jugador la pone donde quiera
  (hasta 5 puestas); las demás quedan en la bodega.
- **Caja registradora** (`Caja.legacy.luau`): los clientes pagan en la caja y el
  jugador cobra; un cajero (2.000) cobra solo.
- **Clientes**: piden con globo, saltan al recibir, la mitad se queda a comer en
  las mesas. Con mejores freidoras llegan más y con más hambre.
- **Pantallas vivas** (`Pantallas.local.luau`): televisor con buñuelos fritos y
  la etapa, tablero de menú con precio, ventas y próxima mejora.
- **Banda transportadora** (`Banda.legacy.luau`): 3 niveles, x1,5 / x2 / x3 a lo
  que fríen solas; los buñuelos viajan hasta la montaña. **En pausa por completo**
  (decidido el 28 de diciembre de 2026): las freidoras producen solas sin banda y la
  montaña es solo un marcador del total.
- **Renacer** (`Renacer.legacy.luau`; desde el 28 de diciembre de 2026 queda sin definir y en pausa): con 1M de plata pasa a la etapa 2
  (Panadería) y cada etapa multiplica producción y ventas x1000. Se reinician
  plata, freidoras y banda; se quedan la montaña, el total frito y el cajero.
- **Guardado** (`Guardado.legacy.luau`): DataStore `Progreso_v1`.

**Siguiente**

- Zona nueva por etapa (hoy la etapa cambia números y nombre, no el edificio).
- Modelos de Blender en el juego (falta permiso para subir assets al grupo).
- Colores más vivos en los niveles 2 a 4 de freidora y vitrina (hoy son grises).

## Enganche y metas

El juego necesita razones para volver y metas que no se agoten cuando el jugador llega al local máximo.

- **Ver las tiendas de otros** y una tabla de los emporios más grandes, que es la meta final.
- **Ganancias mientras el jugador está desconectado**, con un límite (estilo idle).
- **Prestigio o "renacer"** más adelante, para tener metas después del local máximo.
- **Venganza** tras un raid, como motivo extra para entrar.

## Identidad, rarezas y eventos

Ideas del 18 de diciembre de 2026. Cuándo entra cada una está en `docs/plan.md`.

**Identidad**

- Lo colombiano va de subtexto, no de cartel: referencias a la panadería de
  barrio y a la Navidad (buñuelos y natilla), cumbia de fondo, mariposas
  amarillas sutiles que revolotean por el mapa.
- Paleta amarilla y roja de panadería, con logo propio (ver "Identidad
  colombiana" en `docs/locales-y-progresion.md`).
- Cada jugador le pone nombre a su panadería y sale en el letrero.

**Rarezas**

- Hay **siete rarezas** (decidido el 18 de diciembre de 2026): Común, Poco
  común, Raro, Épico, Legendario, Mítico y OG (en inglés: Common, Uncommon,
  Rare, Epic, Legendary, Mythical, OG). Cada tanda puede sacar un buñuelo de
  cualquiera, con más suerte según la freidora (por ejemplo, el buñuelo
  mariposa arcoíris). Cantidades y probabilidades: `docs/desarrollo-bunuelos.md`.
- **El color de la rareza es aparte del color del buñuelo.** La rareza se
  muestra con su propio color (letrero, borde y brillo); el buñuelo tiene el suyo.
  Por ejemplo, el dragón era verde y Legendario: verde era su pintura, y su
  rareza se leía por el color de rareza. Colores de rareza (propuesta, siguen
  los de las freidoras): Común gris, Poco común verde, Raro azul, Épico morado,
  Legendario dorado, Mítico rojo y OG arcoíris animado.
- La freidora de nivel 1 saca casi solo comunes; la de último nivel puede sacar
  legendarios y míticos. Así mejorar también es mejorar la suerte.
- Los raros salen por suerte en alguna producción de la freidora (una probabilidad
  pequeña en cada una) y hay que ir a verlos y recogerlos. Dan mucha plata,
  dan buffs (producción o raids) y se exhiben en el local.
- Buñuelopedia: colección de todos los tipos, con premio por completarla.

**Eventos**

- **La chiva:** cada pocos minutos llega con bocina y cumbia y trae una ola de
  clientes que pagan más. Compran solos: no hay que atender a mano.
- **Panadería abandonada (PvP):** evento épico donde aparece un buñuelo súper
  raro. El primero que lo saca se lo queda y los demás pueden atacarlo para
  quitárselo, con armas de panadería (rodillo, sartén, manga pastelera) que
  tienen skins.
- **Robar a otros:** atacar panaderías ajenas para robar buñuelos (y quizá
  plata: decidido, se roban ambos, con tope y escudos).

## Hoja de ruta

El plan por fases, con el MVP para probar con niños, está en `docs/plan.md`:
fase 0 arreglar y probar lo que hay, fase 1 MVP, fase 2 vida y eventos, fase 3
con otros jugadores, fase 4 lo épico (PvP, skins, Robux, fábrica).

## Estado actual

A 17 de diciembre de 2026 existen la tienda por jugador, el contador de buñuelos y la freidora, pero nada se guarda ni se vende todavía.

**Ya existe**

- Cada jugador recibe su propio modelo de tienda y un lote ("Parqueadero") al entrar, con un color de tema y un letrero "Buñuelos de <nombre>", y se borra al salir.
- La vitrina muestra tantos buñuelos como indique el atributo `Bunuelos` del jugador (empieza en 12), y un contador en pantalla muestra el total.
- El jugador aparece en la acera frente a su negocio.
- Freidora low poly colocable (máximo 5, 1 buñuelo cada 5 segundos). Escrita pero **sin probar en el juego**.
- Proyecto en GitHub con Script Sync hacia Roblox Studio. El prototipo ya está en la rama `main`.
- La comunidad "Rolox Estudios" y el juego guardado como "Bread for Now", con Team Create activo.

**Falta**

- Guardado de datos (hoy la freidora no se conserva al salir). Cuando exista, el tutorial debe saltarse para quien ya lo completó.
- Probar en Studio el primer minuto, los clientes y el costo de las freidoras (ver `docs/pruebas-primer-minuto.md`).
- Más tipos de freidora, locales más grandes y decoración.
- Recoger o mover piezas ya colocadas.
- Defensas y raids.

## Decisiones tomadas

El 17 de diciembre de 2026 se acordaron estas decisiones de diseño (el detalle está en `docs/decisiones.md`).

| Tema | Decisión |
| --- | --- |
| Moneda | Se venden los buñuelos por plata |
| Clientes | NPCs que se ven caminando hasta la tienda |
| Raids | Contra jugadores conectados y desconectados |
| Terreno | Se puede visitar y ayudar en el terreno de otros |
| Protección | Escudo que se compra con plata del juego o con Robux |
| Locales | Cinco locales, de la panadería de barrio a la fábrica gigante; las cosas del jugador se mudan con él (18 dic) |
| Robux | Decoración exclusiva, pases de producción, terrenos o locales más grandes |
| Números | Valores muy grandes, estilo "brainrot", para sentir mucha plata |

## Preguntas abiertas

Hay seis decisiones pendientes; marca cada una cuando quede resuelta y anota la respuesta en la sección que corresponda.

- [ ] **Locales:** nombres y dimensiones de los seis tamaños.
- [ ] **Balance:** costos de freidoras, precio por buñuelo, tope de robo y duración de escudos, con números grandes.
- [x] **Números grandes:** abreviados con coma decimal: 12,3K · 4,56M · 7B · 1,2T · 3Qa · 9Qi (desde 10.000).
- [ ] **Visitantes:** qué puede hacer quien visita un terreno ajeno y cómo se evita el abuso.
- [ ] **Raids en vivo:** reglas cuando el dueño está conectado, por ejemplo si puede defender en persona.
- [ ] **Escudo y Robux:** duración y precio del escudo, y precios de los pases y de la decoración exclusiva.
