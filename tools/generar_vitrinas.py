"""Genera la vitrina de buñuelos en 5 niveles (estilo Clash of Clans).

Uso (desde cualquier carpeta):
    blender -b -P tools/generar_vitrinas.py
    blender -b -P tools/generar_vitrinas.py -- 50 8     (resolución % y samples)
    python3 tools/generar_vitrinas.py                   (con el módulo bpy de pip)

Salidas, relativas a la raíz del repo:
    art/export/vitrina_n1.fbx ... vitrina_n5.fbx   (cada nivel centrado en el origen)
    art/blender/vitrinas.blend
    art/renders/vitrinas_niveles.png

Niveles:
    1  Bandeja metálica sobre mesa de madera con trapo de cuadros.
    2  Vitrina pequeña de vidrio recto sobre mostrador, un piso.
    3  Vitrina de vidrio curvo con luz cálida, dos pisos de bandejas.
    4  Vitrina larga de tres pisos con marco de color y letrero de precios.
    5  Vitrina gigante dorada con cúpula de vidrio y bandeja giratoria central.

Cada pieza se llama Grupo__nombre. Las bandejas son Bandeja__1, Bandeja__2...
dentro de cada nivel. En el .blend Blender agrega .001, .002 a los nombres
repetidos de los niveles 2 a 5; los FBX salen con los nombres limpios porque
cada nivel se exporta antes de crear el siguiente.
"""
import bpy, bmesh, math, random, sys
from pathlib import Path
from mathutils import Vector, Matrix

RAIZ = Path(__file__).resolve().parents[1]
DIR_BLENDER = RAIZ / 'art' / 'blender'
DIR_EXPORT = RAIZ / 'art' / 'export'
DIR_RENDERS = RAIZ / 'art' / 'renders'
for d in (DIR_BLENDER, DIR_EXPORT, DIR_RENDERS):
    d.mkdir(parents=True, exist_ok=True)

argv = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
RES = int(argv[0]) if len(argv) > 0 else 100
SAMPLES = int(argv[1]) if len(argv) > 1 else 16

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
S = 3.0  # studs por metro

COL = {'Madera':'6B432E','Mesa':'4A2E22','TrapoRojo':'C4252C','TrapoBlanco':'F2EEE6',
'Bandeja':'CDD0D3','Metal':'B9BDC1','Vidrio':'BFE3EA','Oscuro':'33302F','Pared':'E9E7E2',
'Acento':'C4252C','Oro':'F2B632','Lampara':'FFF1C9','Letrero':'C4252C','Pantalla':'F4E7A8',
'Bunuelo':'C9711F','Piso':'D8CDBB'}

def lin(h):
    c = [int(h[i:i+2], 16)/255 for i in (0, 2, 4)]
    return tuple((v/12.92 if v <= 0.04045 else ((v+0.055)/1.055)**2.4) for v in c)+(1,)
MAT = {}
for k, h in COL.items():
    m = bpy.data.materials.new(k); m.use_nodes = True; p = m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value = lin(h); p.inputs['Roughness'].default_value = 0.6
    m.diffuse_color = lin(h)
    if k == 'Vidrio':
        p.inputs['Alpha'].default_value = 0.1; p.inputs['Roughness'].default_value = 0.0
        m.diffuse_color = lin(h)[:3]+(0.1,)
    if k in ('Lampara', 'Pantalla'):
        p.inputs['Emission Color'].default_value = lin(h)
        p.inputs['Emission Strength'].default_value = 3.0 if k == 'Lampara' else 0.6
    if k in ('Metal', 'Bandeja'): p.inputs['Metallic'].default_value = 0.6; p.inputs['Roughness'].default_value = 0.35
    if k == 'Oro': p.inputs['Metallic'].default_value = 0.8; p.inputs['Roughness'].default_value = 0.3
    MAT[k] = m

B = {}
def add(n, fn):
    if n not in B: B[n] = bmesh.new()
    fn(B[n])
def box(n, x0, x1, y0, y1, z0, z1, rx=0):
    c = Vector(((x0+x1)/2, (y0+y1)/2, (z0+z1)/2))
    M = Matrix.Translation(c)@Matrix.Rotation(rx, 4, 'X')@Matrix.Diagonal((x1-x0, y1-y0, z1-z0, 1))
    add(n, lambda bm: bmesh.ops.create_cube(bm, size=1, matrix=M))
def cyl(n, x, y, z0, z1, r, seg=16, r2=None):
    M = Matrix.Translation((x, y, (z0+z1)/2))
    add(n, lambda bm: bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r,
        radius2=r if r2 is None else r2, depth=z1-z0, matrix=M))
def ball(n, x, y, z, r, sub=1, sz=1):
    M = Matrix.Translation((x, y, z))@Matrix.Diagonal((1, 1, sz, 1))
    add(n, lambda bm: bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r, matrix=M))

R = 0.08  # radio de un buñuelo en metros
def pila(x0, x1, y0, y1, z, cuantos, nombre='Bunuelo__pila'):
    """Reparte buñuelos parejo sobre una bandeja; si sobran, arma capas más chicas encima."""
    hechos, capa = 0, 0
    while hechos < cuantos and capa < 5:
        m = capa*R
        xs, xe, ys, ye = x0+R+m, x1-R-m, y0+R+m, y1-R-m
        if xs > xe: xs = xe = (x0+x1)/2
        if ys > ye: ys = ye = (y0+y1)/2
        nx = int((xe-xs)/(2*R))+1; ny = int((ye-ys)/(2*R))+1
        pos = [(xs+(xe-xs)*(i/(nx-1) if nx > 1 else 0.5), ys+(ye-ys)*(j/(ny-1) if ny > 1 else 0.5))
               for i in range(nx) for j in range(ny)]
        falta = cuantos-hechos
        if len(pos) > falta: pos = [pos[int(i*len(pos)/falta)] for i in range(falta)]
        for x, y in pos:
            ball(nombre, x+random.uniform(-.015, .015), y+random.uniform(-.015, .015),
                 z+R*0.85+capa*R*1.45, R, 1, 0.85)
        hechos += len(pos); capa += 1
def bandeja(k, x0, x1, y0, y1, z, borde=0.03):
    n = 'Bandeja__%d' % k
    box(n, x0, x1, y0, y1, z, z+0.02)
    box(n, x0, x1, y0, y0+0.015, z, z+borde); box(n, x0, x1, y1-0.015, y1, z, z+borde)
    box(n, x0, x0+0.015, y0, y1, z, z+borde); box(n, x1-0.015, x1, y0, y1, z, z+borde)
    return z+0.02

def cristal(x0, x1, y0, y1, z0, z1, marco='Oscuro', t=0.03):
    """Caja de vidrio recta con aristas de marco."""
    box('Vidrio__frente', x0, x1, y0, y0+0.01, z0, z1); box('Vidrio__atras', x0, x1, y1-0.01, y1, z0, z1)
    box('Vidrio__lados', x0, x0+0.01, y0, y1, z0, z1); box('Vidrio__lados', x1-0.01, x1, y0, y1, z0, z1)
    box('Vidrio__techo', x0, x1, y0, y1, z1-0.01, z1)
    g = marco+'__marco'
    for x in (x0, x1-t):
        for y in (y0, y1-t): box(g, x, x+t, y, y+t, z0, z1)
    for z in (z0, z1-t):
        box(g, x0, x1, y0, y0+t, z, z+t); box(g, x0, x1, y1-t, y1, z, z+t)
        box(g, x0, x0+t, y0, y1, z, z+t); box(g, x1-t, x1, y0, y1, z, z+t)

# ---------- niveles ----------
def nivel1():
    W, D, H = 1.0, 0.6, 0.75
    for x in (-W/2+0.04, W/2-0.1):
        for y in (-D/2+0.04, D/2-0.1): box('Madera__patas', x, x+0.06, y, y+0.06, 0, H-0.05)
    box('Madera__tablero', -W/2, W/2, -D/2, D/2, H-0.05, H)
    nx, ny = 5, 3
    for i in range(nx):
        for j in range(ny):
            g = 'TrapoRojo__trapo' if (i+j) % 2 == 0 else 'TrapoBlanco__trapo'
            box(g, -W/2+0.05+i*(W-0.1)/nx, -W/2+0.05+(i+1)*(W-0.1)/nx,
                -D/2+0.05+j*(D-0.1)/ny, -D/2+0.05+(j+1)*(D-0.1)/ny, H, H+0.008)
    z = bandeja(1, -0.3, 0.3, -0.18, 0.18, H+0.008)
    pila(-0.3, 0.3, -0.18, 0.18, z, 8)

def nivel2():
    W, D, H = 1.2, 0.6, 0.9
    box('Pared__mostrador', -W/2, W/2, -D/2, D/2, 0, H-0.05)
    box('Oscuro__zocalo', -W/2+0.02, W/2-0.02, -D/2-0.01, D/2-0.02, 0, 0.1)
    box('Madera__cubierta', -W/2-0.03, W/2+0.03, -D/2-0.03, D/2+0.03, H-0.05, H)
    box('Madera__franja', -W/2, W/2, -D/2-0.012, -D/2, H-0.3, H-0.22)
    cristal(-W/2+0.05, W/2-0.05, -D/2+0.05, D/2-0.05, H, H+0.42)
    z = bandeja(1, -W/2+0.1, W/2-0.1, -D/2+0.1, D/2-0.1, H)
    pila(-W/2+0.1, W/2-0.1, -D/2+0.1, D/2-0.1, z, 14)

def nivel3():
    W, D, H = 1.6, 0.75, 0.9
    box('Pared__mostrador', -W/2, W/2, -D/2, D/2, 0, H-0.05)
    box('Acento__franja', -W/2, W/2, -D/2-0.012, -D/2, 0.1, 0.25)
    box('Madera__cubierta', -W/2-0.03, W/2+0.03, -D/2-0.03, D/2+0.03, H-0.05, H)
    # vidrio curvo: cuarto de cilindro hecho de 6 tiras, frente abajo, sube hacia atrás
    Rv, cy, cz = 0.6, D/2-0.08, H
    seg = 6
    for i in range(seg):
        a0 = math.pi/2*i/seg; a1 = math.pi/2*(i+1)/seg; am = (a0+a1)/2
        y = cy-Rv*math.cos(am); z = cz+Rv*math.sin(am)
        L = 2*Rv*math.sin((a1-a0)/2)
        box('Vidrio__curvo', -W/2+0.06, W/2-0.06, y-0.006, y+0.006, z-L/2, z+L/2, rx=-(math.pi/2-am))
    for x in (-W/2+0.04, W/2-0.08):  # costados con perfil de cuarto de círculo (escalonado)
        for i in range(seg):
            a = math.pi/2*(i+0.5)/seg
            box('Oscuro__costado', x, x+0.04, cy-Rv*math.cos(a), cy, cz+Rv*math.sin(a)-0.04, cz+Rv*math.sin(a))
    box('Vidrio__atras', -W/2+0.06, W/2-0.06, cy, cy+0.01, H, H+Rv)
    box('Oscuro__techo', -W/2+0.04, W/2-0.04, cy-0.05, cy+0.03, H+Rv, H+Rv+0.04)
    box('Lampara__luz', -W/2+0.1, W/2-0.1, cy-0.04, cy-0.01, H+Rv-0.03, H+Rv)
    z = bandeja(1, -W/2+0.1, W/2-0.1, -D/2+0.08, cy-0.02, H)
    pila(-W/2+0.1, W/2-0.1, -D/2+0.08, cy-0.02, z, 14)
    zz = H+0.32
    box('Metal__soporte', -W/2+0.08, -W/2+0.11, cy-0.3, cy-0.27, H, zz)
    box('Metal__soporte', W/2-0.11, W/2-0.08, cy-0.3, cy-0.27, H, zz)
    z = bandeja(2, -W/2+0.1, W/2-0.1, cy-0.32, cy-0.02, zz)
    pila(-W/2+0.1, W/2-0.1, cy-0.32, cy-0.02, z, 9)

def nivel4():
    W, D, H, Hv = 2.6, 0.75, 0.85, 1.0
    box('Acento__mostrador', -W/2, W/2, -D/2, D/2, 0, H-0.05)
    for x in (-W/2+0.4, 0, W/2-0.4): box('Pared__panel', x-0.3, x+0.3, -D/2-0.012, -D/2, 0.15, H-0.15)
    box('Oscuro__cubierta', -W/2-0.03, W/2+0.03, -D/2-0.03, D/2+0.03, H-0.05, H)
    cristal(-W/2+0.03, W/2-0.03, -D/2+0.03, D/2-0.03, H, H+Hv, marco='Acento', t=0.05)
    box('Acento__marco', -0.025, 0.025, -D/2+0.03, -D/2+0.08, H, H+Hv)
    cuantos = (12, 10, 9)
    for k in range(3):
        z0 = H+0.02+k*0.31
        if k: box('Vidrio__repisa', -W/2+0.08, W/2-0.08, -D/2+0.1, D/2-0.08, z0-0.012, z0)
        z = bandeja(k+1, -W/2+0.12, W/2-0.12, -D/2+0.12, D/2-0.1, z0)
        pila(-W/2+0.12, W/2-0.12, -D/2+0.12, D/2-0.1, z, cuantos[k])
    box('Lampara__luz', -W/2+0.1, W/2-0.1, -0.05, 0.05, H+Hv-0.07, H+Hv-0.05)
    # letrero de precios
    zt = H+Hv
    for x in (-W/2+0.3, W/2-0.33): box('Oscuro__poste', x, x+0.03, -0.015, 0.015, zt, zt+0.15)
    box('Letrero__precios', -W/2+0.15, W/2-0.15, -0.04, 0.04, zt+0.15, zt+0.55)
    for i in range(3):
        x = -W/2+0.3+i*(W-0.6)/3
        box('Pantalla__precio', x+0.05, x+(W-0.6)/3-0.05, -0.05, -0.04, zt+0.2, zt+0.5)
        ball('Bunuelo__icono', x+0.18, -0.06, zt+0.35, 0.08, 1, 0.85)

def nivel5():
    Rb = 1.15
    cyl('Oro__base', 0, 0, 0, 0.25, Rb, 12, Rb*0.95)
    cyl('Acento__base', 0, 0, 0.25, 0.6, Rb*0.85, 12)
    cyl('Oro__base', 0, 0, 0.6, 0.75, Rb*0.95, 12, Rb*0.9)
    for i in range(8):  # insignias doradas alrededor
        a = 2*math.pi*i/8
        ball('Oro__insignia', math.cos(a)*Rb*0.86, math.sin(a)*Rb*0.86, 0.42, 0.09, 1)
    cyl('Oscuro__eje', 0, 0, 0.75, 0.85, 0.15, 12)
    zt = 0.85
    cyl('Bandeja__1', 0, 0, zt, zt+0.04, 0.85, 12)
    cyl('Bandeja__1', 0, 0, zt+0.04, zt+0.08, 0.85, 12, 0.85)
    # montaña de buñuelos en anillos
    hechos, capa = 0, 0
    while hechos < 40:
        rr = max(0.0, 0.7-capa*0.16)
        n = max(1, int(2*math.pi*rr/(2*R*0.95))) if rr > 0.05 else 1
        for i in range(n):
            if hechos >= 40: break
            a = 2*math.pi*i/n+capa*0.4
            ball('Bunuelo__montana', math.cos(a)*rr, math.sin(a)*rr, zt+0.04+R*0.85+capa*R*1.4, R, 1, 0.85); hechos += 1
        capa += 1
    # cúpula de vidrio facetada
    z = 0.75
    cyl('Vidrio__cupula', 0, 0, z, z+0.55, 0.98, 12)
    cyl('Vidrio__cupula', 0, 0, z+0.55, z+0.85, 0.98, 12, 0.75)
    cyl('Vidrio__cupula', 0, 0, z+0.85, z+1.05, 0.75, 12, 0.3)
    for i in range(6):  # costillas doradas
        a = 2*math.pi*i/6
        box('Oro__costilla', math.cos(a)*0.97-0.03, math.cos(a)*0.97+0.03, math.sin(a)*0.97-0.03, math.sin(a)*0.97+0.03, z, z+0.55)
    cyl('Oro__aro', 0, 0, z+0.53, z+0.6, 1.0, 12)
    cyl('Oro__remate', 0, 0, z+1.05, z+1.12, 0.32, 12)
    ball('Oro__remate', 0, 0, z+1.25, 0.13, 1)
    ball('Lampara__luz', 0, 0, z+1.0, 0.09, 1)

NIVELES = [nivel1, nivel2, nivel3, nivel4, nivel5]

# ---------- crear, exportar y alinear ----------
def objetos(raiz):
    tris = 0
    for n, bm in B.items():
        bmesh.ops.scale(bm, vec=(S, S, S), verts=bm.verts)
        bmesh.ops.triangulate(bm, faces=bm.faces)
        co = [v.co for v in bm.verts]
        c = Vector([(min(p[i] for p in co)+max(p[i] for p in co))/2 for i in range(3)])
        bmesh.ops.translate(bm, vec=-c, verts=bm.verts)
        me = bpy.data.meshes.new(n); bm.to_mesh(me); tris += len(me.polygons); bm.free()
        me.materials.append(MAT[n.split('__')[0]])
        o = bpy.data.objects.new(n, me); o.location = c; o.parent = raiz; sc.collection.objects.link(o)
    B.clear()
    return tris

raices = []
for k, fn in enumerate(NIVELES, 1):
    raiz = bpy.data.objects.new('Vitrina_N%d' % k, None); sc.collection.objects.link(raiz)
    random.seed(k); fn(); t = objetos(raiz)
    print('NIVEL', k, 'TRIS', t, 'PIEZAS', len(raiz.children))
    for o in sc.objects: o.select_set(False)
    raiz.select_set(True)
    for o in raiz.children: o.select_set(True)
    bpy.ops.export_scene.fbx(filepath=str(DIR_EXPORT/('vitrina_n%d.fbx' % k)), use_selection=True,
                             object_types={'EMPTY', 'MESH'}, axis_forward='-Z', axis_up='Y')
    raices.append(raiz)

# fila de izquierda a derecha, con un poco de aire entre niveles
anchos = [1.0, 1.26, 1.66, 2.66, 2.3]
x = 0
for raiz, w in zip(raices, anchos):
    x += w/2*S; raiz.location.x = x; x += (w/2+0.6)*S
centro = x/2-0.3*S
for raiz in raices: raiz.location.x -= centro

# ---------- escena de render ----------
piso = bpy.data.meshes.new('piso'); bm = bmesh.new()
bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=60); bm.to_mesh(piso); bm.free()
piso.materials.append(MAT['Piso']); po = bpy.data.objects.new('Piso__render', piso); sc.collection.objects.link(po)
for k, raiz in enumerate(raices, 1):
    cu = bpy.data.curves.new('txt%d' % k, 'FONT'); cu.body = 'Nivel %d' % k; cu.align_x = 'CENTER'; cu.size = 0.8
    t = bpy.data.objects.new('Texto_N%d' % k, cu); t.location = (raiz.location.x, -4.3, 0.01)
    t.data.materials.append(MAT['Oscuro']); sc.collection.objects.link(t)

w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = w.node_tree.nodes['Background']; bg.inputs['Color'].default_value = (0.75, 0.82, 0.95, 1); bg.inputs['Strength'].default_value = 0.8
sun = bpy.data.lights.new('sol', 'SUN'); sun.energy = 3.0; sun.angle = 0.15
so = bpy.data.objects.new('sol', sun); so.rotation_euler = (math.radians(50), 0, math.radians(25)); sc.collection.objects.link(so)
cd = bpy.data.cameras.new('cam'); cd.type = 'ORTHO'; cd.ortho_scale = x*1.02; cd.clip_end = 500
co = bpy.data.objects.new('cam', cd); sc.collection.objects.link(co)
co.location = (0, -30, 20); co.rotation_euler = (Vector((0, 0, 3.2))-co.location).to_track_quat('-Z', 'Y').to_euler()
sc.camera = co

bpy.ops.wm.save_as_mainfile(filepath=str(DIR_BLENDER/'vitrinas.blend'))
sc.render.engine = 'CYCLES'; sc.cycles.samples = SAMPLES; sc.cycles.use_denoising = True
sc.view_settings.view_transform = 'Standard'
sc.render.resolution_x, sc.render.resolution_y = 1600, 700
sc.render.resolution_percentage = RES
sc.render.filepath = str(DIR_RENDERS/'vitrinas_niveles.png')
bpy.ops.render.render(write_still=True)
print('LISTO')
