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
