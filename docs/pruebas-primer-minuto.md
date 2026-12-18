# Checklist de pruebas: primer minuto

Lista para probar el inicio del juego antes de cada publicación. Sale del video
"First Minute Maxxing" de Masty (https://youtu.be/w7mWQootV8k); las notas
completas están en el vault de Pablo
(`01 Projects/Roblox Buñuelos/Video - Retención en el primer minuto (Masty).md`).

Regla general: **en 10 segundos el jugador ya está friendo y en 30 ya vendió
su primer buñuelo.** Si una prueba falla, se anota el segundo exacto en que
pasó.

## Para quién hacemos el juego

- Casi 40% de los jugadores verificados de Roblox tiene menos de 13 años. El
  jugador promedio es un niño de unos 9 años en un iPad o en un celular.
- Los niños **no leen**: o no les da la paciencia o no juegan en nuestro idioma.
- Muchos juegan **sin sonido**.
- Cerca de 80% juega en celular (dato sin fuente del video). Una parte grande
  juega en consola y juega mucho.
- Se van con dos clics: no descargaron nada. Más de la mitad de los nuevos no
  vuelve al día 2.

## Antes de probar

- [ ] Cuenta nueva (o una que nunca haya entrado al juego).
- [ ] Un **Android barato** (tipo Samsung A04/A05), no un iPhone nuevo.
- [ ] Probar también en PC, en iPad y con control de consola.
- [ ] **Sonido apagado.**
- [ ] Cronómetro listo desde que se toca "Jugar".

## Segundo a segundo

| Tiempo | Qué tiene que pasar | Ok |
| --- | --- | --- |
| 0-5 s | El jugador aparece **dentro del mundo**, en su acera, mirando su freidora a pocos pasos. Sin menú, sin logo, sin intro. | [ ] |
| 0-5 s | La freidora brilla y el botón "Freír" se ve sin buscarlo. | [ ] |
| 5-10 s | Ya frió su primer buñuelo (el verbo del título). | [ ] |
| 5-10 s | La primera fritura es **más grande de lo normal** (salen varios buñuelos de una). | [ ] |
| 10-30 s | Llega el primer cliente caminando, compra y se ve la plata subir (**primera venta**). | [ ] |
| 30-45 s | Se ve la **siguiente meta** y se ve cerca: otra freidora con su precio y una barra de progreso que avanza. | [ ] |
| 45-60 s | Recibe un **regalo** (aceite turbo x2) sin tener que pedirlo ni pagar. | [ ] |
| 1-2 min | Ya le alcanza y compra su segunda freidora. | [ ] |
| 2-5 min | Repite el loop sin ayuda. La recompensa diaria y "únete al grupo" aparecen, si aparecen, **solo después** del tutorial. | [ ] |
| 5-10 min | Los tips nuevos salen cuando hacen falta (ej. "ya te alcanza otra freidora"), no al principio. | [ ] |

## Los 6 asesinos de D1 (todos deben estar en "no")

- [ ] ¿Hay una intro que no se puede saltar?
- [ ] ¿Aparece una tienda o una oferta de Robux en los primeros 30 s?
- [ ] ¿Hay un muro de texto?
- [ ] ¿Hay que caminar mucho antes de hacer algo divertido?
- [ ] ¿Hay lag al entrar (más de 5 s cargando, menos de 30 fps)?
- [ ] ¿Se pide algo en la puerta (like, favorito, unirse al grupo)?

## Diseño y tutorial

- [ ] **Promesa cumplida**: lo que muestran el ícono y el título (freír y vender buñuelos) es lo primero que se hace.
- [ ] **Pop-ups al entrar: 0.** Máximo uno en todo el tutorial.
- [ ] **Una mecánica a la vez**: no se enseña lo siguiente hasta que se usó lo anterior al menos una vez.
- [ ] Ningún texto en la esquina de arriba a la izquierda. Si hay texto, es corto y va en el centro junto a la acción.
- [ ] Probar con **todo el texto oculto**: ¿alguien que nunca lo vio sabe qué hacer?
- [ ] Toda flecha o brillo lleva a algo alcanzable, no atraviesa paredes y desaparece al cumplir el paso.
- [ ] Solo brillan los botones del loop. Nada de resaltar compras con Robux.
- [ ] Nada depende del sonido para entenderse.
- [ ] El jugador sabe **por qué** juega: completar "el jugador fríe buñuelos porque...".
- [ ] El tutorial **no explica** lo que está a más de 10 minutos (raids, skins, rebirth). Se ve que existe, con candado o "?".
- [ ] El tutorial nunca pide algo imposible (comprar sin plata, quedarse quieto).
- [ ] Nada se ve "roto" para un niño: lo que se compra aparece donde se espera, los botones responden al primer toque, "Presiona" no exige mantener.
- [ ] La primera mejora se puede pagar en menos de 2 minutos (máximo 5).
- [ ] La barra de progreso después del tutorial no empieza en 0.

## Celular y consola

- [ ] El botón de freír y el de comprar se tocan fácil con el pulgar.
- [ ] Ningún texto dice "presiona E" o "haz clic"; en celular y consola se entiende igual.
- [ ] La cámara se mueve libre desde el primer segundo.
- [ ] Con control: se puede freír, comprar y colocar la freidora sin mouse.

## Rendimiento

- [ ] Entrar al juego tarda menos de 5 s en el Android barato.
- [ ] El celular no se calienta en 5 minutos.
- [ ] En Studio, **Ctrl+Shift+F2**: revisar draw calls, memoria y microprofiler.
- [ ] No se cargan al inicio niveles ni skins que el jugador todavía no tiene.

## Test de Jimmy

Jimmy tiene 7 años, juega en el iPad y la mamá lo está llamando a comer.

1. [ ] Jugar como Jimmy: cada vez que piensas "¿y ahora qué?", anotar el segundo.
2. [ ] Que juegue un niño de la familia. **No explicarle nada**, callarse y mirar.
3. [ ] Si para que entienda hay que explicarle por llamada, el tutorial está mal.
4. [ ] Después de publicar: buscar el juego en YouTube ordenado por "hoy" y mirar dónde se traban los niños.

## Métricas a revisar después de publicar

| Métrica | Dónde | Meta inicial (referencia, no regla) |
| --- | --- | --- |
| PTR (de los que lo ven en Home, cuántos entran) | Analytics → Acquisition → Home recommendations | Comparar con juegos similares |
| Bounce rate 0-60 s y 61-180 s | Analytics → Acquisition → Home recommendations | Menos de 10% |
| Retención de la primera sesión (30 s / 1 min / 5 min) | Analytics → Engagement | Más de 90% / 90% / 65% |
| Funnel del tutorial | Analytics → Funnels → Onboarding | Ver el paso con la caída más grande |
| D1, D7, D28 y minutos por sesión | Analytics → Retention / Engagement | Subir semana a semana |

- [ ] Filtrar todo por **dispositivo** (celular, PC, consola, tablet) y por fuente de tráfico.
- [ ] Caída fuerte en el primer minuto: revisar **rendimiento** primero.
- [ ] Caída a los pocos minutos: revisar el **tutorial**.
- [ ] Buena primera sesión pero D1 malo: revisar el **loop principal**.
- [ ] Si hay una caída en un segundo exacto (ej. 2:30), jugar con cronómetro y ver qué pasa justo ahí.
- [ ] Un cambio a la vez, mirar el funnel al día siguiente y volver atrás si no mejora.

Pasos del funnel que registra el juego (`Inicio.legacy.luau`):

1. Entró
2. Frió su primer buñuelo
3. Primer cliente pagó
4. Recibió el aceite turbo
5. Compró su segunda freidora

## Juegos de referencia del video

| Juego | Qué copiar (el sistema, no el juego) |
| --- | --- |
| Grow a Garden | Plantas en el primer segundo; solo 3 botones arriba; aprendes viendo crecer la zanahoria, sin texto. |
| Steal a Brainrot | Robas en tu primer spawn: el verbo del título de una. |
| Pet Simulator | Primer huevo enseguida; premios por tiempo jugado (2, 3, 4, 10, 30 min, 1 h). |
| Catch and Tame | El mejor tutorial contextual: "¡Nueva mascota descubierta!" y el aviso "ya te alcanza el segundo lazo". |
| Sell Lemons | Nada de UI durante el tutorial. |
| My Animal Farm | La UI aparece paso a paso; un botón "Ascender" sin explicar que da curiosidad. |
| Cut a Gem | Recompensa diaria solo después del tutorial; no todo se enseña. |
| Lowball / Drive-Through Rush | Los clientes NPC son amigos del jugador: "¡yo conozco a ese!". |
| Stack a Donut Tower | Un donut gigante cae del cielo: momento wow que da ganas de más. |
| Roll a Cookie Ball | Ritmo bueno: premio y huevo rápido. |
| Draw Spells / Grow or Get Eaten | El primer combate es contra bots. |
| Asylum Life | Lección de rendimiento: limpiar assets subió D1 de 7% a 11% y los jugadores de 2.000 a 8.000. |
| Be a Termite | Lo que no hay que hacer: un paso obliga a quedarse quieto y solo 26% termina el tutorial. |
| Spawn a Sword | Lo que no hay que hacer: 2 minutos de texto antes de jugar. |
