# Tareas

## Pendientes

- [ ] Probar cada versión en un Android viejo y comparar versiones (`docs/pruebas-android.md`).
- [ ] Subir los modelos de freidora y vitrina (niveles 1 a 5) a Roblox y usarlos en el juego.
- [ ] Probar el primer minuto en Studio y en un celular con `docs/pruebas-primer-minuto.md`.
- [ ] Saltar el tutorial para quien ya lo completó (cuando exista el DataStore).
- [x] Cada nivel de freidora se compra aparte, con bodega, y se pone donde el jugador quiera; solo producen las puestas (`docs/balance.md`).
- [ ] Las dos mejoras de una máquina: producir más y producir más rápido (precios por decidir).
- [x] Subir los dibujos del libro (`art/libro`) y los íconos de freidoras 1 a 3, y poner sus ids en `IMAGENES`.
- [ ] Dibujar y subir los íconos de las freidoras 4 y 5 (mientras tanto el libro usa su modelo 3D).
- [x] Freidoras generadoras (+X por segundo con animación y numerito, sin banda) y colocación libre con fantasma e imán suave: hecha en el PR #33 (falta probar con control físico y celular real).
- [ ] Quitar el "Freír" a mano y ajustar el tutorial a producción automática. En pausa.
- [ ] Diseñar el stand de los buñuelos raros (cuántos, de qué tamaño, según el rediseño del local) y la bitácora de rarezas.
- [ ] Diseñar la combinación de raros para subir de rareza y las recompensas por venderlos o cambiarlos.
- [ ] Pensar los edificios de producción y bufos (como el horno grande afuera) como segunda mejora.
- [ ] Definir cada buñuelo raro y su uso (combate, producción, etc.), uno por uno.
- [ ] Imán entre máquinas para hacer filas rectas (centro o borde alineado con la vecina): hecho en el PR #33, falta verlo con el fantasma en pantalla.
- [ ] Todo lo que hay dentro del local se puede mover o guardar, menos paredes y estructura: sacar la colocación de "freidoras" y volverla genérica por objeto (huella, apoyo, bodega).
- [ ] Varias cajas automáticas: unas más rápidas y poder tener más de una en el local (se compran y se colocan como las freidoras).
- [ ] Clientes que ocupan asientos o piden para llevar (más adelante).
- [x] La caja cobra sola desde el primer cliente, sin pagar los 3.000: PR #35 (falta probar en Studio).
- [x] Local nuevo de 16 × 18 m con cocina al fondo, estilo panadería de barrio y puertas libres para los clientes: PR #34 (falta medir en Android y la ronda completa del probador).
- [ ] Diseñar niveles distintos de vitrina (hilo de diseño).
- [ ] Pasar las siete rarezas y sus probabilidades a `Balance.luau` cuando se construyan.
- [ ] Sonidos de fritura y de caja (sin depender de ellos para entender).

- [ ] Ejecutar `tools/generar_negocio.py` y `tools/generar_bunuelos.py` en
      Blender para comprobar las rutas nuevas.
- [ ] Resolver las preguntas abiertas de `docs/diseno.md`.
- [ ] Guardar el progreso del jugador (DataStore).
- [ ] Importar freidora_nN.fbx y vitrina_nN.fbx en Studio y conectar los niveles con la plata.

- [ ] Elegir y hacer el primer buñuelo (común) y el segundo (raro con brillo) siguiendo `docs/desarrollo-bunuelos.md`.
- [ ] Medir en un Android el costo de un buñuelo común y de uno raro, y fijar los presupuestos de triángulos.

## Hechas

- [x] Estructura inicial del repo.
- [x] Definir el bucle principal del juego (ver `docs/diseno.md`).
