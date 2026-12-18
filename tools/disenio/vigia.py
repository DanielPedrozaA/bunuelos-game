"""Vigía: recarga los scripts de diseño cuando cambian en disco.
Se corre una vez en la consola de Blender:
exec(open('/Users/pablomartinez/Dev/personal/bunuelos-game/.ai/notas/vigia.py').read())
Mira la carpeta .ai/notas/ y ejecuta cualquier *.py nuevo o modificado
(menos este). Así el diseñador actualiza el modelo sin tocar tu teclado.
"""
import bpy, os, traceback
CARPETA = '/Users/pablomartinez/Dev/personal/bunuelos-game/.ai/notas'
_vistos = {}
def _revisar():
    try:
        for n in sorted(os.listdir(CARPETA)):
            if not n.endswith('.py') or n == 'vigia.py': continue
            p = os.path.join(CARPETA, n); m = os.path.getmtime(p)
            if _vistos.get(p) is None:
                _vistos[p] = m; continue          # al arrancar no re-ejecuta lo viejo
            if m != _vistos[p]:
                _vistos[p] = m
                print('[vigia] ejecutando', n)
                try: exec(compile(open(p).read(), p, 'exec'), {'__name__':'__main__'})
                except Exception: traceback.print_exc()
    except Exception: traceback.print_exc()
    return 1.0
if getattr(bpy.app, '_vigia', None) and bpy.app.timers.is_registered(bpy.app._vigia):
    bpy.app.timers.unregister(bpy.app._vigia)
bpy.app.timers.register(_revisar, first_interval=1.0, persistent=True)
try: bpy.app._vigia = _revisar
except Exception: pass
print('[vigia] listo, mirando', CARPETA)
