# Dibujos del libro

`dibujo.html` dibuja el libro gastado y `capturar.sh` lo guarda como PNG (usa Chrome, no Blender):

    sh art/libro/capturar.sh

- `libro_tapa.png`: tapa de cuero, cantoneras y canto de las hojas.
- `libro_hojas.png`: las dos páginas (mitad izquierda y mitad derecha).
- `libro_piezas.png`: marcos, botones, cintas, foto, pestañas, íconos y el libro cerrado.
  El lugar de cada pieza está en la tabla `PIEZAS` de `src/client/Negocio/Libro.local.luau`:
  si mueves una aquí, cámbiala allá.

Ya están subidos a Roblox (24 de diciembre de 2026) y sus ids están en `IMAGENES`, en el mismo
script. Si cambias un dibujo hay que subirlo otra vez (se pregunta antes) y poner el id nuevo.
Sin ids, el libro usa cajas de color y modelos 3D.
