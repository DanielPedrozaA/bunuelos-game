# Decisiones

Registro de decisiones del proyecto. Las nuevas van al final.

Formato: fecha, decisión, motivo.

## 2026-12-17: piezas nombradas `Grupo__nombre`

El grupo (antes de `__`) decide el color, el material y la colisión de cada
pieza en Roblox. Las piezas no se renombran, porque el código las busca por
nombre.

## 2026-12-17: binarios en Git LFS

Los `.blend`, `.fbx`, `.png`, `.jpg` y `.jpeg` van por Git LFS para no
inflar el historial.

## 2026-12-17: scripts de Blender con rutas relativas al repo

`tools/generar_*.py` calculan la raíz del repo a partir de su propia
ubicación y escriben en `art/blender`, `art/export` y `art/renders`.

## 2026-12-17: la plata sale de vender buñuelos

La moneda de compra es la plata, y se gana vendiendo buñuelos. Da decisiones al jugador (producir o vender) y hace que decorar valga la pena.

## 2026-12-17: clientes NPC que caminan hasta la tienda

Los clientes se ven llegar y comprar, para dar vida a la tienda. Cuesta más de construir que una venta automática.

## 2026-12-17: raids contra jugadores conectados y desconectados

Los dos tipos de raid entran en el diseño. Propuesta de orden: construir primero la versión contra desconectados, que es más simple de balancear.

## 2026-12-17: se puede visitar y ayudar en terrenos ajenos

Los jugadores pueden visitar el terreno de otros y ayudarles. Falta definir qué puede hacer un visitante.

## 2026-12-17: escudo contra raids comprable con plata o Robux

El jugador puede pagar un escudo de protección con plata del juego o con Robux. Falta definir su duración y su precio. Riesgo a vigilar: que pagar el escudo se sienta obligatorio.

## 2026-12-17: seis tamaños de local, todos locales físicos con mesas

Ningún tamaño es un carrito ni un puesto: todos son locales con mesas. Los nombres y las dimensiones quedan por definir.

## 2026-12-17: monetización con Robux

Se venderán decoración exclusiva, pases de producción y terrenos o locales más grandes, además de los escudos.

## 2026-12-17: números muy grandes, estilo "brainrot"

Costos y ganancias en miles, millones y más, para que el jugador sienta que maneja mucha plata. Falta definir cómo se muestran.

## 2026-12-17: las mejoras cambian la silueta y las skins solo el material

Cada nivel de mejora debe notarse a simple vista, como en Clash of Clans, así que cambia la forma del objeto; la skin cambia solo materiales y colores, para que no se confunda con el nivel (ver `docs/mejoras-y-skins.md`).

## 2026-12-18: el primer minuto va directo a freír y vender

El jugador aparece mirando una freidora gratis, frie en los primeros 10 segundos y vende en los primeros 30; no hay intro, menú ni pop-ups al entrar. Motivo: Roblox mide el bounce de los primeros 3 minutos y con eso decide cuánto muestra el juego en Home (video "First Minute Maxxing" de Masty). Se revisa con `docs/pruebas-primer-minuto.md`.

## 2026-12-18: algunos clientes NPC son amigos del jugador

Usan el avatar y el nombre de amigos del jugador de Roblox, como en Lowball o Drive-Through Rush. Es barato de hacer y da un motivo emocional para quedarse.

## 2026-12-18: el progreso es mudarse a locales cada vez más grandes

Cada etapa es un local nuevo y más grande (panadería de barrio → panadería con cafetería → panadería grande → cocina con máquinas → fábrica gigante), con tema de panadería colombiana inspirado en Pan Pa' Ya pero con marca propia. Todo lo que el jugador compró es suyo y viaja con él; en el local nuevo decide dónde va cada cosa (freidoras, caja, vitrina, mesas) y le pone skins. Ajusta la decisión de "seis tamaños": siguen sin carrito, ahora son cinco locales. Motivo: la progresión confundía y el local se sentía chico; mudarse da una meta grande y clara. Detalle en `docs/locales-y-progresion.md`.

## 2026-12-18: identidad de panadería colombiana con humor, marca propia

La panadería es una parodia reconocible de las panaderías famosas colombianas (estilo Pan Pa' Ya), con memes y chistes, pero con nombre, logo y colores propios: un reclamo de marca puede bajar el juego de Roblox. Los clientes NPC llevan atuendos típicos (sombrero vueltiao, ruana, carriel, mochila wayuu) en tono de chiste cariñoso.

## 2026-12-18: primero un MVP probado con niños, después lo demás

Las ideas se ordenan en fases (`docs/plan.md`) y ninguna idea nueva entra a construcción hasta probar el MVP con niños. Motivo: hay más ideas que juego, nada se ha probado en Studio y no sabemos todavía si es divertido. Iguana aceptó el MVP de la fase 1 tal cual el 18 de diciembre.

## 2026-12-18: no se atiende a mano y se puede robar plata

Atender clientes a mano se siente aburrido: los clientes compran solos, también en la chiva. En los robos se pueden llevar buñuelos y plata, siempre con tope por robo y con escudos. Reemplaza la regla de que la plata cobrada no se roba.

## 2026-12-18: renacer solo después de la fábrica gigante, con servidores de OG

El renacer sale del camino principal: solo se abre después de la fábrica gigante, así no choca con la mudanza (tus cosas no se borran mientras subes de local). Al renacer, el jugador pasa a servidores donde solo están los que también renacieron (los "OG", los capos), para presumir y competir entre iguales.

## 2026-12-18: el buñuelo dragón no entra; el primer diseño es para aprender el proceso

El diseño del buñuelo dragón legendario no fue aprobado por la gente, así que no entra al catálogo. Se busca otro diseño cuyo objetivo es dejar probado y documentado el proceso de hacer un buñuelo (ficha, modelo en Blender, exportación, importación, pruebas), empezando por uno común barato y luego uno raro con brillo. El catálogo será de 50 diseños en 7 rarezas (12, 10, 8, 6, 6, 6 y 2); las probabilidades y valores son provisionales. Motivo: el dragón (12.898 triángulos, 49 huesos) no escala a 50 diseños en celulares baratos. Detalle en `docs/desarrollo-bunuelos.md`.

## 2026-12-18: cada nivel de máquina se compra aparte, sin tope de cantidad

Una máquina no se mejora en el lugar: la de nivel 1 es un objeto distinto a la de nivel 2, y para tener la de nivel 2 se compra aparte. Lo comprado va a un inventario del que el jugador pone y quita piezas cuando quiera; solo las máquinas puestas en el local generan buñuelos. Tampoco hay tope de cuántas máquinas se pueden tener guardadas (en el inventario son solo un número por nivel, sin piezas dibujadas); el límite es que quepan en el local. Si en un Android se siente pesado se agrega un tope técnico alto de máquinas puestas, y se mide cuando exista el sistema. Reemplaza las mejoras en el lugar al estilo Clash of Clans y los topes de piezas por local. Impacto en código y hoja de balance en `docs/balance.md`.

## 2026-12-18: siete rarezas, y el color de la rareza es aparte del color del buñuelo

Las rarezas son Común, Poco común, Raro, Épico, Legendario, Mítico y OG (Common, Uncommon, Rare, Epic, Legendary, Mythical, OG). El color de la rareza (letrero, borde, brillo) no depende del color del buñuelo: el dragón era verde y Legendario. Reemplaza la lista de seis rarezas (común, dorado, arcoíris...) de `docs/diseno.md`.

## 2026-12-18: las máquinas solo mejoran producción y velocidad

Una máquina nunca cambia de nivel. Lo único que se le puede mejorar es producir más buñuelos y producir más rápido. Complementa la decisión de que cada nivel se compra aparte con inventario. El código todavía no lo hace.

## 2026-12-18: la panadería la hereda el abuelo; el estilo es "Juguete de panadería"

El que deja la panadería es el abuelo (no el tío). El estilo visual de las piezas de Blender se llama "Juguete de panadería" (ver `docs/diseno.md`).

## 2026-12-28: colocación libre con fantasma e imán suave

El jugador coloca las máquinas donde quiera, sin cuadrícula. Aparece un fantasma que sigue hacia donde mira el personaje: rojo si choca con algo (no deja poner) y verde o azul clarito si está libre (un toque lo coloca). Se pega a paredes y a otras máquinas solo si están cerca, en un rango pequeño; un botón apaga el imán para quien quiere control total. Rotar y cancelar son botones en pantalla (también en celular y control). El servidor revisa otra vez la colisión, que el lote sea del jugador y que tenga la máquina en el inventario. Motivo: libertad de armar la granja eficiente o bonita, y simple para quien no quiere personalizar.

## 2026-12-28: las freidoras son generadores automáticos; la banda queda en pausa

La freidora produce en cualquier lugar libre, sin estar conectada a nada: genera +X buñuelos por segundo, con su animación de siempre y un numerito corto encima ("+1 buñuelo"). La producción real la suma el servidor; la animación y el numerito son solo visuales (el numerito sale cada 1 o 2 segundos y solo en las freidoras cercanas). La banda transportadora queda en pausa por completo. La montaña de buñuelos pasa a ser solo un marcador del total: crece pero no recibe buñuelos que viajan. Los mostradores muestran una cantidad visual de buñuelos según lo que tiene el jugador, con tope, solo como efecto (no es inventario real).

## 2026-12-28: los buñuelos raros salen por suerte y hay que ir a recogerlos

En cada producción de una freidora hay una probabilidad pequeña de que, en vez de un buñuelo normal, salga uno de una rareza. Sale solo con el tiempo: el jugador ve que pasó algo, va a mirarlo y lo recoge para su colección. Cada buñuelo raro da ventajas, pequeñas o grandes según su rareza. Las probabilidades por rareza siguen provisionales (`docs/desarrollo-bunuelos.md`).

## 2026-12-28: el juego es automático; lo manual solo da un extra

No se fríe a mano: todo produce solo, para que el jugador pueda dejar el juego corriendo sin estar encima. Las actividades extra (recoger raros, eventos) dan bonos, pero nunca son lo principal. Al inicio el juego toma pocas decisiones por el jugador, para que no se demore. Quita el "Freír" a mano de la primera freidora; el tutorial debe ajustarse.

## 2026-12-28: se puede recoger una máquina puesta para moverla, guardarla o mejorarla

Una máquina ya colocada se puede recoger y entonces el jugador elige: moverla a otro lugar, guardarla en el inventario o mejorarla (producir más y más rápido).

## 2026-12-28: raids con lo nuevo, y el stand de los buñuelos raros

Un robo es de uno de dos tipos: o va contra los buñuelos raros activos, o se lleva plata y buñuelos (stock), con tope por robo. No se mezclan. Los buñuelos raros activos están en un stand especial para ellos, y solo mientras están ahí se pueden robar; el atacante tiene que ir a buscarlos. El stand sirve para mostrar su rareza y su efecto. Los raros que no están en el stand se quedan en el inventario, a salvo, y se lleva una bitácora de rarezas con lo que el jugador ha desbloqueado y lo que no. El escudo se activa después de que te atacan o si lo compras. El efecto del raro solo funciona mientras está en el stand; en el inventario no sirve para eso, pero tiene otros usos (ver abajo). Un raro robado se pierde: el atacante se lo queda y el dueño no lo recupera, así que hay que prepararse bien (defensas, escudo) antes de ponerlo en el stand. La bitácora conserva que ese raro ya se desbloqueó.

## 2026-12-28: la etapa es mudarse de local; el renacer queda sin definir

Pasar de etapa es mudarse a otro local. El renacer (servidores de OG) queda sin definir y en pausa hasta saber cómo hacerlo bien; no bloquea nada de lo demás.

## 2026-12-28: los mostradores muestran existencias según el stock

Los mostradores muestran una cantidad visual de buñuelos según el stock actual del jugador (con 1.000 se ven bastantes). Es solo un efecto visual, sin efecto en el juego.

## 2026-12-28: tipos de buñuelo raro y qué pasa después de la fábrica gigante

Cada buñuelo raro tendrá su propio uso: unos para combate (raids), otros que den más producción, y así. Falta definirlos uno por uno. Después de la fábrica gigante el jugador podrá personalizar más y seguir consiguiendo más buñuelos para crecer; todavía no se sabe cómo (más locales, más cosas por hacer). Lo que importa es que la gente siga sintiendo que crece. Ideas para actividades con bono, sin decidir: ir a mover o atender clientes más rápido, tocar las freidoras para que produzcan más, ir a hacer raids, o ponerse en un lugar a ayudar a producir.

## 2026-12-28: los raros en el inventario sirven para vender, combinar y recompensas; los edificios son una segunda mejora

Un buñuelo raro guardado en el inventario no da su efecto, pero tiene otro propósito: venderlo, combinarlo (para conseguir una rareza más alta) o cambiarlo por recompensas. Cuántos stands hay y de qué tamaño depende del rediseño del local (por ejemplo, una cocina grande y una zona de clientes pequeña); está por definir. Para que el jugador siga creciendo después de la fábrica gigante, además de las máquinas se piensan edificios, por ejemplo un horno grande afuera que produce más o da bufos. Es una segunda cosa que mejorar. Sin definir.
