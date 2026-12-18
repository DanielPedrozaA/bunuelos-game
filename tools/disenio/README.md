# Diseño pieza por pieza

Cada pieza (freidora, máquina) se diseña aquí, una a la vez, con un script de
Blender que la arma desde cero. Así se puede rehacer y ajustar sin perder nada.

- `freidora_n1.py`: freidora nivel 1, "La paila del abuelo". Arma la colección
  `Freidora_N1` con animación en bucle (aceite que burbujea, llamas, vapor).
- `freidora_n2.py`: freidora nivel 2, "La paila a gas". Arma la colección
  `Freidora_N2`.
- `freidora_n3.py`: freidora nivel 3, "La freidora doble". Arma la colección
  `Freidora_N3`.
- `exportar.py <script> <carpeta> <Nombre>`: guarda `art/blender/<nombre>.blend`
  y `art/export/<nombre>.fbx` (fusionado por grupo, en studs, sin los grupos FX).
- `icono.py` + `contorno.py`: ícono para el libro de la tienda (512 px, fondo
  transparente, contorno café como los íconos del libro) en `art/iconos/`.
- `vigia.py`: se corre una vez en la consola de Blender y vuelve a ejecutar los
  scripts de `.ai/notas/` cuando cambian, para diseñar en vivo.

Reglas: piezas `Grupo__nombre`; los grupos `FX*` (burbujas, vapor, llamas) son
solo vista previa, en Roblox van como partículas y no cuentan en el
presupuesto de triángulos.

Ejemplo, desde la raíz del repo con el módulo `bpy`:

    python3 tools/disenio/exportar.py tools/disenio/freidora_n1.py art/export Freidora_N1
    mv art/export/freidora_n1.blend art/blender/
