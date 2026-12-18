# Locales y progresión: propuesta

Última actualización: 18 de diciembre de 2026. Propuesta para debatir con
Daniel antes de programar más. Los números son provisionales y se ajustan con
`tools/simular_progreso.py` y mirando jugar a niños.

## El problema

Hoy la progresión confunde: hay freidoras con niveles, banda, cajero, bóveda,
objetivos y un renacer que cambia la "etapa" pero deja el mismo edificio. El
niño no sabe cuál es la meta grande ni qué hacer después. El local de Blender
además se siente chico y apretado.

## La idea en una frase

**Tu negocio crece mudándose a un local cada vez más grande, y llevas tus cosas
contigo.** El tema es la panadería colombiana: se empieza en una panadería de
barrio y se termina en una cadena gigante, inspirada en las panaderías famosas
del país (como Pan Pa' Ya) pero con nombre y marca propios. El local es la meta grande que siempre se ve; dentro de cada local
hay muchas compras chicas que llevan hasta la siguiente mudanza.

**El local pone el espacio, no un número de piezas.** Puedes comprar tantas
máquinas como quieras; las compradas van a tu **inventario** y tú pones y
quitas las que quieras. Solo las que están puestas dentro del local producen
buñuelos. Cada máquina es un objeto distinto por nivel: la de nivel 1 no sube a
nivel 2, se compra la de nivel 2 aparte y se pone en su lugar (decidido el 18
de diciembre de 2026).
Así hay un solo camino claro: llenar el local con máquinas cada vez mejores →
mudarse → hay más espacio para más y mejores.

## Historia de origen

Tu abuelo te deja su vieja panadería de barrio, que se estaba
quebrando. Tú la revives y la conviertes en la cadena de panaderías más grande
del mundo Roblox. Es nuestra propia "historia de cómo empezó" una panadería
famosa colombiana, con nombre y marca inventados.

Se cuenta casi sin texto y **sin intro que haga esperar** (regla del primer
minuto: en 10 segundos el jugador ya está friendo):

- El jugador aparece frente a la panadería vieja: letrero caído y despintado,
  telarañas, una sola paila sucia que brilla.
- En la pared hay una foto del abuelo con bigote y delantal. Cuando el jugador
  fríe la primera tanda, la foto le guiña el ojo y aparece un pulgar arriba.
- Las primeras mejoras **arreglan la panadería** antes de agrandarla: el
  letrero se vuelve a colgar, se van las telarañas, la cortina se pinta. Cada
  arreglo se ve al instante.
- En cada mudanza la foto del abuelo viaja con el jugador y aparece en el local
  nuevo, cada vez en un marco más lujoso. En la fábrica gigante es una estatua.
- Nombre propio de la panadería por definir (ver preguntas abiertas). Mientras
  tanto, el letrero dice "Buñuelos de <nombre del jugador>", como hoy.

## Identidad colombiana

La panadería tiene que sentirse como **la parodia de una panadería famosa
colombiana**: que cualquier colombiano diga "¡jaja, es como Pan Pa' Ya!", con
humor y memes, pero sin ser esa marca.

- **Sí:** colores cálidos y fuertes, letrero gigante, empleados con gorra y
  delantal del mismo color, vitrina llena de pandebonos, buñuelos y almojábanas,
  frases y chistes colombianos, un nombre que juegue con la idea ("Pan Pa'
  Todos", "Pan Pa' Ahorita"...).
- **No:** copiar el logo, la tipografía, la mascota ni la combinación exacta de
  colores de la marca real. Un reclamo de marca puede hacer que Roblox baje el
  juego, y en ese momento se pierden los jugadores.
- Daniel y Pablo eligen el nombre y diseñan el logo propio (pregunta abierta).

**Clientes con atuendos típicos.** Los clientes NPC llegan vestidos de
personajes colombianos, en tono de chiste cariñoso (nunca burlándose de una
región):

| Personaje | Atuendo |
| --- | --- |
| Costeño | Sombrero vueltiao, pañuelo rojo rabo e' gallo, mochila wayuu |
| Paisa | Sombrero aguadeño, bigote, poncho al hombro, carriel |
| Boyaco | Ruana de colores, bigote, a veces sombrero |
| Vecina | Ruana y mochila wayuu |

Ya está en el juego (`src/server/Negocio/Atuendos.luau`): los vecinos siempre
llegan con atuendo y los amigos del jugador la mitad de las veces. Cada atuendo
son de 4 a 11 piezas simples sin sombra ni colisión, para que no pese en Android.
Siguiente: silleta de flores, abuela con pañolón, vendedor de tinto con termo,
hincha con camiseta amarilla.

## La escalera de locales

| # | Local | Cómo se ve | Generador nuevo | Espacio | Mudanza (plata) | Llega a los (aprox.) |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | **Panadería de barrio** | Panaderia esquinera colombiana: cortina metálica, letrero pintado a mano, vitrina con buñuelos y pandebonos, 2 mesitas | Paila (freidora nv 1-2) | Chico: caben unas 2 freidoras, 1 vitrina y 2 mesitas | inicio | 0 min |
| 2 | **Panadería con cafetería** | Más ancha, mostrador largo, tinto y avena, 4 mesas | Freidora nv 3, caja y cajero | Mediano: unas 4 freidoras y 4 mesas | 5K | 8-10 min |
| 3 | **Panadería grande** | Dos pisos con terraza, vitrina larga, luces, estilo de cadena famosa con marca propia | Freidora nv 4-5, banda | Grande: unas 8 freidoras, 10 mesas y decoración | 150K | 35-45 min |
| 4 | **Cocina con máquinas** | Panadería industrial con ventanal: se ve la producción desde la calle | Amasadora, horno rotativo, bandas largas | Muy grande: unas 6 máquinas grandes y 16 mesas | 5M | 2-3 h (día 1-2) |
| 5 | **Fábrica gigante** | Nave enorme con silos, chimeneas que escupen buñuelos, máquinas gigantes | Máquinas gigantes (volcán de aceite, buñuelera de 3 pisos) | Enorme (el tope es técnico, por Android) | 500M | día 3+ |

- **Cada local es otro edificio, más grande**, en un terreno que también crece.
  El local 5 tiene que dar "wow" de escala: el jugador se ve chiquito al lado
  de las máquinas.
- **El siguiente local siempre se ve**: al fondo del lote, en silueta con un
  "?" y un letrero con su precio. Es la meta que el niño persigue.
- **Después de la fábrica** sigue el juego sin fin (ciudad buñuelo, el
  espacio) que ya está en `docs/diseno.md`, como renacer. Ver preguntas
  abiertas.

### La mudanza

- Botón grande "¡Mudarse!" cuando alcanza, con el local nuevo brillando.
- Escena corta (5-8 s, se puede saltar): llega un camión, se lleva las
  freidoras y mesas, la cámara viaja al local nuevo, se abre la cortina,
  confeti. Es el momento más grande del juego y tiene que sentirse así.
- **No se pierde nada**: todo lo que el jugador compró es suyo. Freidoras,
  caja, vitrina, mesas, sillas, decoración, skins y empleados viajan con su
  nivel y llegan al local nuevo en cajas de mudanza.
- **El jugador decide dónde va cada cosa** en el local nuevo: dónde pone las
  freidoras, la caja, la vitrina, las mesas, por dónde entran los clientes a
  comprar. Saca las piezas de las cajas y las acomoda (ver "Colocar y
  personalizar").
- Para el niño que no quiere acomodar, un botón "Acomodar solo" pone todo con
  un plano por defecto; después lo puede cambiar cuando quiera.
- La plata no se reinicia (la mudanza cuesta, pero no es un renacer).

## Ritmo de desbloqueos

Regla del video de retención: algo nuevo en menos de 1 minuto, la siguiente
meta siempre visible, y los saltos se van alargando sin quedar nunca más de
~5 minutos sin una compra mientras se juega.

| Momento | Qué se desbloquea |
| --- | --- |
| 0-1 min | Fríe a mano, primer cliente, compra la paila de nivel 2 |
| 1-5 min | 2ª freidora, vitrina nv 2, primer butaco extra |
| 5-10 min | Barra "¡Múdate al local!" casi llena → **mudanza 1** |
| 10-40 min | Compra algo cada 1-3 min: freidoras de nivel 3 y 4, mesas, caja, cajero, decoración |
| ~40 min | **Mudanza 2** (local grande) |
| 40 min-2 h | Banda, freidora dorada, empleados, terraza, una compra cada 3-5 min |
| día 1-2 | **Mudanza 3** (cocina con máquinas): generadores nuevos, otra forma de producir |
| día 3+ | **Mudanza 4** (fábrica gigante) y luego el juego sin fin |

Cada local tiene entre **10 y 15 compras** antes de la mudanza, para que haya
muchas compras chicas y seguidas.

## Mejoras por local

| Local | Producción | Ventas | Vida y decoración |
| --- | --- | --- | --- |
| Panadería de barrio | Comprar paila nv 2, 2ª paila | Bandeja → vitrina nv 2 | Letrero, mesitas, pandebonos en la vitrina |
| Panadería con cafetería | Comprar freidoras nv 3 | Vitrina nv 3, caja, cajero | Mesas, cuadros, plantas, letrero |
| Panadería grande | Comprar freidoras nv 4-5, banda nv 1-3 | Vitrina nv 4-5, mesero | Terraza, luces, nevera, café y avena |
| Cocina con máquinas | Amasadora → horno rotativo → línea con banda | Mostrador largo, 2 cajas | Ventanal, uniformes, empleados por nivel |
| Fábrica gigante | Máquinas gigantes, silos, volcán de aceite | Camiones que despachan | Chimeneas, luces, montaña enorme |

Todas las máquinas siguen `docs/mejoras-y-skins.md`: **cada nivel cambia la
silueta** y las skins solo cambian el material.

## Vida, no solo brillo

Todo lo que el jugador compró se tiene que mover, como en Clash of Clans:

- **Cada pieza tiene una animación en reposo**: la paila burbujea y salta un
  buñuelo, la amasadora gira, el horno abre y cierra, la banda corre.
- **Empleados trabajando**: el freidor revuelve, el cajero cobra, el mesero
  lleva bandejas. Los clientes comen en las mesas y se van contentos.
- **Comprar se ve**: la máquina nueva llega en una caja, se abre con un
  rebote (squash and stretch) y empieza a trabajar al instante.
- **La plata vuela**: monedas que saltan de la caja al contador.
- Reglas para Android barato (de `AGENTS.md`): animaciones con Tween y
  ancladas, efectos de un golpe (`Emit`), nada de física, y las animaciones
  lejanas se apagan.

## Colocar y personalizar

Dentro de cada local el jugador acomoda sus cosas como quiera.

- **Modo decorar**: un botón con ícono de martillo. Al tocar una pieza aparecen
  tres botones grandes: mover (flechas), girar (90°) y guardar (caja).
- **Cuadrícula** de 2 studs: la pieza se arrastra con el dedo y se ve verde si
  cabe y roja si no. Nada de teclas: todo con el dedo y con control.
- **Inventario**: todo lo que compras llega al inventario. Pones y quitas
  piezas cuando quieras; lo que no cabe o no usas espera ahí. **Solo las
  máquinas puestas en el local producen.** Así el jugador decide qué rinde más
  en el espacio que tiene.
- **Todo se puede mover**: freidoras, caja, vitrina y mostrador también, no
  solo la decoración. Los clientes buscan la caja donde esté.
- **Skins y personalización visual**: en modo decorar, tocar una pieza deja
  cambiarle la skin (freidora de lava, vitrina acuario...) sin cambiar su
  nivel. Más adelante: piso, paredes, letrero y colores del local.
- **Plano por defecto** solo si el jugador toca "Acomodar solo".
- **Sin tope de piezas por compra, solo el espacio del local.** Si en pruebas
  en Android vemos que muchas piezas lo calientan, se pone un tope técnico (por
  definir).

## Tutorial casi sin texto

Para niños chiquitos que no leen bien:

- Una **mano animada** que toca donde hay que tocar, y una **flecha 3D** que
  rebota sobre lo siguiente.
- La pieza que importa **brilla**; lo demás no.
- Puede haber texto, pero poco y muy claro. Idealmente textos de máximo 3 palabras ("¡Fríe!", "¡Cobra!", "¡Múdate!") con ícono.
- Números con ícono (🪙 50) en vez de frases.
- Cada cosa nueva aparece cuando hace falta, nunca antes.

## Libro de la tienda más simple

El libro se ve bien pero tiene 5 pestañas y mucho texto. Propuesta:

- **Todo se compra en el libro**, cada nivel de cada máquina como un producto
  aparte. Tocar una pieza en el mundo solo sirve para moverla, girarla o
  guardarla; ya no hay botón "Mejorar".
- **3 pestañas con ícono**: Comprar 🛒 (máquinas por nivel, decoración,
  equipo), Inventario 🎒 (todo lo que tienes: poner y quitar del local) y Metas ⭐. La bóveda se
  abre tocándola en el local.
- **Una sola recomendación grande** arriba de cada pestaña ("¡Siguiente!") con
  brillo verde; lo demás más chico debajo.
- Cada tarjeta: dibujo grande, precio, y una barra de lo que falta si no
  alcanza. Lo bloqueado en silueta con el ícono del local que lo abre.
- Punto rojo en la pestaña solo cuando hay algo para comprar o reclamar.

## Qué cambia frente a lo decidido

- **Ajusta** la decisión del 17 de diciembre "seis tamaños, todos locales
  físicos, no carritos": sigue sin carrito (el jugador empieza en una
  panadería de barrio), pero ahora son cinco locales a los que se muda, más
  el juego sin fin.
- **Las etapas de `docs/diseno.md`** (puesto, panadería, fábrica...) pasan a
  ser locales de verdad, con edificio propio, y se llega mudándose, no
  renaciendo.
- **El renacer actual** (1M de plata, reinicia freidoras y banda) choca con
  "tus cosas te acompañan". Propuesta: sacarlo del camino principal y dejarlo
  solo para después de la fábrica.

## Preguntas abiertas

- [ ] **Nombre del local 5.** "Pampaya Mall" suena a Pan Pa' Ya, que es una
      marca real; propongo un nombre propio ("Mega Buñuelería", "Buñuelandia")
      y usar Pan Pa' Ya solo como inspiración visual.
- [ ] **Nombre de la panadería del abuelo** y de la cadena final, propios
      (no Pan Pa' Ya). Ideas: "Panadería El Abuelo", "Buñuelos Don Pacho",
      "Pan Pa' Todos". (El que la deja es el abuelo: decidido el 18 de
      diciembre de 2026.)
- [ ] **Logo y colores propios** de la panadería: que recuerde a una panadería
      colombiana famosa sin copiar su logo ni sus colores exactos.
- [ ] **Renacer:** ¿solo después de la fábrica, o se quita? ¿Qué se conserva?
- [ ] **¿Un terreno que crece o lotes separados?** Un solo lote que se agranda
      es más simple de programar; lotes separados permiten ver el local viejo.
- [ ] **Raids por local:** emparejar por número de local (ya está en el diseño
      emparejar por tamaño).
- [ ] **Robux:** ¿se puede pagar para mudarse antes? Riesgo de que se sienta
      obligatorio; propongo que no.
- [ ] **Modelos:** cinco edificios en Blender, con presupuesto de triángulos
      para Android barato. ¿Cuál se modela primero? Propongo la panadería de
      barrio y la de cafetería, que son los primeros 40 minutos.
- [ ] **Precios de mudanza** y cuántas compras por local: simular y probar.

## Orden sugerido para construir

1. Panadería de barrio y panadería con cafetería, con la mudanza (lo que ve el 100% de los jugadores).
2. Modo decorar con cuadrícula y plano por defecto.
3. Animaciones en reposo de las piezas que ya existen.
4. Libro simplificado a 3 pestañas, con cada nivel de máquina como compra aparte.
5. Local grande, cocina con máquinas y fábrica, uno por PR.
