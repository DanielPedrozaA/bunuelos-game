# Plan: de muchas ideas a un juego que se pueda probar

Última actualización: 18 de diciembre de 2026. Propuesta para revisar con
Daniel. Ordena todas las ideas de las reuniones en un camino corto hacia una
versión que niños de verdad puedan jugar.

## El juego en una frase

**Fríes buñuelos sin parar, los vendes, mejoras tu panadería hasta mudarte a
una más grande, y persigues los buñuelos raros que salen de tus freidoras.**

Todo lo que no ayude a esa frase espera.

## Evaluación honesta de lo que llevamos

**Lo que está bien**

- El primer minuto está pensado con datos (freír en 10 s, vender en 30 s).
- La hiperproducción se ve: montaña de buñuelos, metas con buñuelo gigante,
  freidoras que cambian de forma por nivel.
- La escalera de locales da una meta grande y clara.
- La identidad (panadería colombiana con humor, Navidad, cumbia) es nuestra y
  no se parece a los demás tycoons.

**Lo que falla o falta**

1. **Nadie lo ha jugado.** Primer minuto, clientes, atuendos y el libro están
   escritos pero sin probar en Studio ni en un Android barato. No sabemos si es
   divertido.
2. **Tenemos más ideas que juego.** Raids, PvP, chiva, plaza, bóveda, skins,
   renacer, rarezas, cinco locales... para dos personas. Si hacemos todo a la
   vez, nada queda bien.
3. **El loop central está borroso.** Hoy el jugador atiende cliente por
   cliente con un botón. El estudio de mercado muestra que los juegos grandes
   producen solos y piden moverse solo para lo valioso. Atender a mano cansa a
   un niño en celular.
4. **Falta el gancho más fuerte del género:** la rareza ("¡me salió
   dorado!"). Es lo primero que hay que agregar.
5. **No hay ganancias sin conexión.** Es lo que trae a la gente de vuelta al
   día siguiente.
6. **Choques entre decisiones:** el renacer borra las freidoras pero la
   mudanza dice que tus cosas son tuyas; la idea de robar plata choca con "la
   plata cobrada no se roba"; el libro mostraba precios en buñuelos y el juego
   cobra en plata.
7. **Bugs de números.** Los números de 10.000 para arriba salían 10 veces más
   chicos (123.456 se veía "12,3K"), 100M salía "1M" y los decimales
   aparecían con puntos raros. Arreglado en este PR en los 11 scripts que
   tenían su propia copia; falta dejar una sola función compartida.

**¿Es divertido?** Todavía no se puede saber, y eso es lo más importante que
falta. En papel tiene las piezas de un buen tycoon, pero hoy es sobre todo
tocar botones, y le faltan el momento de suerte (rareza) y una razón para
moverse. Mi apuesta: con rarezas y producción sola, sí. Hay que validarlo con
niños antes de construir más.

## Cómo organizar las ideas

Cada idea nueva entra al **banco de ideas** (abajo) y se pasa por tres
preguntas:

1. ¿Hace más fuerte la frase del juego?
2. ¿Se puede probar con niños en menos de 2 semanas?
3. ¿Corre bien en un Android barato?

Tres sí: **Ahora**. Uno o dos: **Después**. Ninguno: **Nevera** (no se
borra, se guarda). Regla: **ninguna idea nueva entra a "Ahora" hasta probar el
MVP con niños.**

## Fase 0: arreglar antes de sumar (esta semana)

- [x] Números grandes bien mostrados (este PR).
- [ ] Una sola función de números compartida (ModuleScript en
      ReplicatedStorage) en vez de 11 copias.
- [ ] Probar en Studio todo lo que ya está: primer minuto, clientes con
      atuendo, libro, banda, renacer. Anotar bugs.
- [ ] Medir FPS y temperatura en el Android viejo (`docs/pruebas-android.md`).
- [ ] Decidir los choques del punto 6.
- [ ] Cambiar el código a "cada nivel se compra aparte, con inventario; la única mejora de una máquina es producir más y más rápido" (ver `docs/balance.md`). En pausa hasta que Iguana lo pida.

## Fase 1: MVP para probar con niños (2 a 3 semanas)

Solo esto:

- **Panadería de barrio heredada del abuelo** y una mudanza a la panadería
  con cafetería.
- **El jugador nombra su panadería** (letrero con su nombre).
- **Freidoras niveles 1 a 5 que fríen solas**; tocar fríe más rápido. Cada nivel
  es una máquina que se compra aparte y va al inventario; la pones y quitas del
  local cuando quieras y solo las puestas producen. No se sube de nivel en el
  lugar. Sin tope de cantidad, solo el espacio.
- **Clientes que compran solos** en la vitrina; el cajero llega temprano y es **tu primo**, que viene a ayudarte con la panadería del abuelo.
  No hay que atender a mano: les pareció aburrido ("meh").
- **Rarezas básicas:** de las siete rarezas (Común, Poco común, Raro, Épico,
  Legendario, Mítico, OG) entran primero Común, Poco común y Raro, cada una
  con su color. Saltan de la freidora y hay que ir a recogerlos; valen mucho más y se exhiben en la vitrina. *Les gusta, pero falta pensarlo más: cómo salen, cuánto valen y cómo se ven (por definir antes de construir).*
- **Montaña, metas y celebraciones** (ya existen).
- **Ganancias sin conexión** con pantalla "Mientras no estabas".
- **Libro de 3 pestañas** (Comprar, Inventario, Metas): cada nivel de máquina es una compra aparte.
- **Guardado** que funcione.
- **Tutorial con muy poco texto:** puede tener texto, pero poco y muy claro, apoyado en flechas, brillo y la mano animada.

**Cómo se valida:** 3 a 5 niños de 7 a 12 años, en celular, sin ayuda. Se mira
cuánto tardan en la primera compra, en qué se traban, si quieren seguir a los
10 minutos y si vuelven al otro día. Grabar la pantalla.

## Fase 2: vida y eventos

- **La chiva:** cada pocos minutos llega con bocina y cumbia y trae una ola de
  clientes que pagan x5 por 60 a 90 segundos. Compran solos: el chiste es ver
  la panadería llena y la plata volando, no atender a mano.
- **Mariposas amarillas** sutiles: si atrapas una, la próxima tanda sale con
  mutación mariposa.
- **Buñuelopedia:** colección de rarezas con premio por completarla.
- Rarezas Épico, Legendario, Mítico y OG según el nivel de freidora.
- Música: cumbia que suena por momentos en el juego (no todo el tiempo), y más fuerte cuando llega la chiva. Sonidos de fritura.
- Animaciones en reposo de todas las piezas.
- Tercer local: panadería grande.

## Fase 3: con otros jugadores

- Exhibir los raros en el local y visitar panaderías ajenas.
- Robo suave con candado (bóveda), solo de lo expuesto.
- Tabla de las panaderías más grandes.
- Cuarto local: cocina con máquinas.

## Fase 4: lo épico

- **Evento PvP en la panadería abandonada:** aparece un buñuelo súper raro;
  el primero que lo saca se lo queda y los demás pueden quitárselo. Armas de
  panadería (rodillo, sartén, manga pastelera) con skins.
- Buffs de los raros para raids.
- Skins y Robux.
- Fábrica gigante y renacer.
- Evento de Navidad (novena, natilla, luces) para diciembre de 2027.

## Banco de ideas

| Idea | Dónde | Por qué |
| --- | --- | --- |
| Rarezas por nivel de freidora | Ahora (básicas) | Gancho más fuerte del género |
| Ganancias sin conexión | Ahora | Trae al jugador de vuelta |
| Nombrar tu panadería | Ahora | Barato y da sentido de dueño |
| Mudanza y locales 1-2 | Ahora | Meta grande clara |
| Modo decorar con cuadrícula | Después (fase 2) | Bueno, pero no es la frase |
| La chiva | Después (fase 2) | Evento con reloj, caos en dosis |
| Mariposas amarillas | Después (fase 2) | Sutil, barato, mutación |
| Buñuelopedia | Después (fase 2) | Colección |
| Cumbia de fondo | Después (fase 2) | Ambiente |
| Exhibir raros | Después (fase 3) | Social |
| Robar plata o buñuelos a otros | Después (fase 3) | Decidido: se roban ambos, con tope y escudos |
| Evento PvP panadería abandonada | Después (fase 4) | Épico, pero caro y difícil de balancear |
| Armas de panadería y skins | Después (fase 4) | Va con el PvP |
| Plaza de mercado común | Nevera | Se parece mucho a la chiva |
| Fusión de 3 iguales | Nevera | Otra regla para explicar |
| Renacer | Fase 4, después de la fábrica | Antes: servidores de "OG". Desde el 28 de diciembre de 2026 queda sin definir y en pausa |
| Navidad | Nevera hasta dic. 2027 | No alcanza para este diciembre |

## Decisiones que necesitamos de Daniel y Pablo

- [x] ¿Aceptan el MVP de la fase 1 tal cual? Sí, Iguana lo aceptó el 18 de diciembre de 2026.
- [x] Atender a mano: no. Les parece aburrido; los clientes compran solos, también en la chiva.
- [x] ¿Se puede robar plata, o solo buñuelos expuestos? Ambos, con tope por robo y con escudos para que no sea injusto.
- [x] Renacer: sí, solo después de la fábrica gigante. Al renacer pasas a servidores con otros jugadores que también renacieron (los "OG", los capos).
- [x] ¿Abuelo o tío? Abuelo.
- [ ] Nombre y logo de la panadería.
