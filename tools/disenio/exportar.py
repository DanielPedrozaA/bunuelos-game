"""Construye una pieza de diseño, guarda su .blend y exporta el FBX para Roblox.

Uso:  python3 exportar.py <script_pieza.py> <salida_dir> <Nombre>
      (o blender -b -P exportar.py -- <script> <salida_dir> <Nombre>)
- <Nombre>.blend: la pieza animada tal cual se diseñó (colección <Nombre>).
- <nombre>.fbx: piezas fusionadas por grupo (Grupo__nombre), escala en studs
  (x3), centrada en X/Y con la base en z=0, bajo un Empty <Nombre>.
  Los grupos FX* (burbujas, vapor, llamas) no se exportan: en Roblox son
  partículas.
"""
import bpy, bmesh, sys, re
from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
script, salida, NOMBRE = A[0], A[1], A[2]
S = 3.0
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(open(script).read(), {'__name__': '__main__'})
sc = bpy.context.scene; sc.frame_set(1)
col = bpy.data.collections[NOMBRE]
bpy.ops.wm.save_as_mainfile(filepath=f'{salida}/{NOMBRE.lower()}.blend', compress=True)

grupos = {}
for o in col.objects:
    if o.name.startswith('FX') or o.type != 'MESH': continue
    base = o.name.split('__')
    for mi, m in enumerate(o.data.materials):
        g = m.name[2:]                              # M_Grupo -> Grupo
        key = f"{g}__{re.sub(r'[0-9]+$', '', base[1])}"
        bm = grupos.setdefault(key, bmesh.new())
        tmp = bmesh.new(); tmp.from_mesh(o.data)
        bmesh.ops.delete(tmp, geom=[f for f in tmp.faces if f.material_index != mi], context='FACES')
        tmp.transform(Matrix.Diagonal((S, S, S, 1)) @ o.matrix_world)
        me = bpy.data.meshes.new('t'); tmp.to_mesh(me); tmp.free(); bm.from_mesh(me); bpy.data.meshes.remove(me)
pts = [v.co for bm in grupos.values() for v in bm.verts]
cx = (min(p.x for p in pts)+max(p.x for p in pts))/2; cy = (min(p.y for p in pts)+max(p.y for p in pts))/2
z0 = min(p.z for p in pts)
for o in col.objects: o.name = 'dis_'+o.name   # libera los nombres para el FBX
exp = bpy.data.collections.new('Export'); sc.collection.children.link(exp)
root = bpy.data.objects.new(NOMBRE, None); exp.objects.link(root)
tris = 0
for key, bm in sorted(grupos.items()):
    bmesh.ops.translate(bm, verts=bm.verts, vec=(-cx, -cy, -z0))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    co = [v.co for v in bm.verts]
    c = Vector([(min(p[j] for p in co)+max(p[j] for p in co))/2 for j in range(3)])
    bmesh.ops.translate(bm, verts=bm.verts, vec=-c)
    me = bpy.data.meshes.new(key); bm.to_mesh(me); bm.free(); tris += len(me.polygons)
    for p in me.polygons: p.use_smooth = True
    me.materials.append(bpy.data.materials['M_'+key.split('__')[0]])
    o = bpy.data.objects.new(key, me); o.location = c; o.parent = root; exp.objects.link(o)
for o in sc.objects: o.select_set(o.users_collection[0] == exp)
bpy.ops.export_scene.fbx(filepath=f'{salida}/{NOMBRE.lower()}.fbx', use_selection=True,
    object_types={'EMPTY','MESH'}, axis_forward='-Z', axis_up='Y')
print(f'EXPORT {NOMBRE}: {len(grupos)} piezas, {tris} triangulos')
