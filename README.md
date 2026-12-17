# Buñuelos

Juego de Roblox en el que cada jugador tiene su propio negocio de buñuelos.

## Estructura

| Carpeta | Contenido |
|---|---|
| `src/server` | Scripts de servidor (Luau). `Negocio/` está conectada a Studio con Script Sync; `Negocio/CopiasNegocio.legacy.luau` crea un negocio por jugador. |
| `src/client` | Scripts de cliente (Luau). |
| `src/shared` | Módulos compartidos (Luau). |
| `art/blender` | Archivos fuente de Blender (`.blend`). |
| `art/export` | Modelos exportados para Roblox (`.fbx`). |
| `art/referencias` | Imágenes de referencia. |
| `art/renders` | Renders generados (no se versiona). |
| `tools` | Scripts de Blender que generan los modelos. |
| `docs` | Diseño, decisiones y tareas. |
| `.ai` | Prompts y notas para asistentes de IA (`.ai/notas` no se versiona). |

## Requisitos

- [Git LFS](https://git-lfs.com/): los `.blend`, `.fbx`, `.png`, `.jpg` y `.jpeg` se guardan con LFS.
  Después de clonar, ejecuta `git lfs install` una vez si no lo habías hecho.
- Blender (para los scripts de `tools/`).
- Roblox Studio.

## Regenerar los modelos

Los scripts usan rutas relativas a la raíz del repo, así que se pueden ejecutar desde cualquier carpeta:

```
blender -b -P tools/generar_negocio.py
blender -b -P tools/generar_bunuelos.py -- 100 48
```

`generar_bunuelos.py` acepta dos argumentos opcionales: porcentaje de resolución (100 por defecto) y samples (48 por defecto).

Los dos sobrescriben `art/blender/*.blend` y `generar_negocio.py` también `art/export/negocio.fbx`.

## Montar el juego en Roblox Studio

1. Importa `art/export/negocio.fbx` y deja el Model con el nombre `Negocio` dentro de `ServerStorage`.
2. Conecta la carpeta `src/server/Negocio` con Script Sync. Ahí está `CopiasNegocio.legacy.luau`, un Script con RunContext Legacy. Los cambios en esa carpeta se reflejan solos en Studio; para que lleguen a los jugadores hay que publicar (File → Publish to Roblox).
3. Opcional: crea `workspace.Lotes` con partes llamadas `1`, `2`, `3`... para fijar dónde aparece cada negocio.

Las reglas de trabajo están en [AGENTS.md](AGENTS.md).
