"""Freidora nivel 1: "La paila del abuelo". Rediseño v2 (18 dic 2026): menos triángulos.
Los grupos FX (burbujas, vapor, llamas) son solo vista previa: en Roblox
se hacen con partículas y no cuentan en el presupuesto.

Funciona igual en Blender abierto (Scripting > Run) y en el módulo bpy.
Crea la colección "Freidora_N1" (la borra y la rehace si ya existe) con
una animación en bucle de 48 cuadros: aceite que burbujea, llamas, vapor
y buñuelos que flotan. Piezas nombradas Grupo__nombre (el grupo = material).
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix

random.seed(7)
NOMBRE = 'Freidora_N1'
LOOP = 48

# ---------- paleta (saturada, estilo top Roblox) ----------
COL = {
 'Ladrillo':'D9542B','LadrilloOsc':'A8381F','Mortero':'F2D3A4',
 'Barro':'E8783A','BarroOsc':'B9532A','Franja':'FFC928','Punto':'E0262E',
 'Aceite':'FFB81F','Burbuja':'FFE680','Bunuelo':'D98A2B','BunueloTop':'F2B04A',
 'Madera':'8A5432','MaderaClara':'C48A55','Fuego':'FF6A00','FuegoCentro':'FFE04A',
 'Vapor':'FFFFFF','Metal':'C9D2DA','Tela':'E0262E','TelaBlanca':'FFF6E5',
 'Plato':'FFF6E5','Ceniza':'4A3B36',
}
EMITE = {'Fuego':6.0,'FuegoCentro':8.0,'Aceite':0.35}

def hexc(h): return tuple(int(h[i:i+2],16)/255 for i in (0,2,4))
def mat(g):
    g = g[2:] if g.startswith('FX') else g
    m = bpy.data.materials.get('M_'+g)
    if m: return m
    m = bpy.data.materials.new('M_'+g); m.use_nodes = True
    p = m.node_tree.nodes['Principled BSDF']
    c = hexc(COL[g]); lin = tuple(x**2.2 for x in c)+(1,)
    p.inputs['Base Color'].default_value = lin
    p.inputs['Roughness'].default_value = 0.35 if g in ('Aceite','Burbuja','Metal') else 0.6
    if g in EMITE:
        p.inputs['Emission Color'].default_value = lin
        p.inputs['Emission Strength'].default_value = EMITE[g]
    if g == 'Vapor':
        p.inputs['Alpha'].default_value = 0.85
    m.diffuse_color = lin
    return m

# ---------- colección limpia ----------
old = bpy.data.collections.get(NOMBRE)
if old:
    for o in list(old.objects): bpy.data.objects.remove(o, do_unlink=True)
    bpy.data.collections.remove(old)
colec = bpy.data.collections.new(NOMBRE)
bpy.context.scene.collection.children.link(colec)

def obj(nombre, bm, smooth=True, origin=None):
    me = bpy.data.meshes.new(nombre)
    if origin is not None:
        bmesh.ops.translate(bm, verts=bm.verts, vec=-Vector(origin))
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = smooth
    o = bpy.data.objects.new(nombre, me)
    if origin is not None: o.location = origin
    o.data.materials.append(mat(nombre.split('__')[0]))
    colec.objects.link(o)
    return o

def M_trs(t=(0,0,0), r=(0,0,0), s=(1,1,1)):
    R = Matrix.Rotation(r[2],4,'Z')@Matrix.Rotation(r[1],4,'Y')@Matrix.Rotation(r[0],4,'X')
    return Matrix.Translation(t)@R@Matrix.Diagonal((*s,1))

def caja(bm, M, bevel=0.0):
    g = bmesh.ops.create_cube(bm, size=1, matrix=M)
    if bevel:
        bmesh.ops.bevel(bm, geom=list({e for v in g['verts'] for e in v.link_edges}),
                        offset=bevel, segments=1, affect='EDGES')
def esfera(bm, M, sub=2):
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1, matrix=M)
def cono(bm, M, r1, r2, h, seg=10):
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r1, radius2=r2, depth=h, matrix=M)
def torno(bm, perfil, seg=16, z_rot=0.0):
    """Gira un perfil [(r,z),...] alrededor de Z (como un torno de alfarero)."""
    vs = [bm.verts.new((r*math.cos(z_rot), r*math.sin(z_rot), z)) for r,z in perfil]
    es = [bm.edges.new((vs[i],vs[i+1])) for i in range(len(vs)-1)]
    bmesh.ops.spin(bm, geom=vs+es, cent=(0,0,0), axis=(0,0,1), angle=math.tau, steps=seg, use_merge=True)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)

# =====================================================================
# 1. FOGÓN de ladrillos (anillo de 2 hileras, boca al frente con fuego)
# =====================================================================
R_F = 0.62
for fila, (z0, desf) in enumerate(((0.0, 0.0), (0.2, 0.5))):
    for grupo in ('Ladrillo','LadrilloOsc'):
        bm = bmesh.new(); n = 9
        for i in range(n):
            a = (i + desf) * math.tau / n
            if abs(math.atan2(math.sin(a+math.pi/2), math.cos(a+math.pi/2))) < 0.45: continue  # boca (frente = -Y)
            if (i + fila) % 3 == 0 and grupo != 'LadrilloOsc': continue
            if (i + fila) % 3 != 0 and grupo == 'LadrilloOsc': continue
            caja(bm, M_trs((R_F*math.cos(a), R_F*math.sin(a), z0+0.1+random.uniform(-0.01,0.01)), (random.uniform(-0.06,0.06),0,a+math.pi/2+random.uniform(-0.08,0.08)), (0.44,0.22,0.19)), bevel=0.03)
        obj(f'{grupo}__fogon{fila}', bm)
bm = bmesh.new(); cono(bm, M_trs((0,0,0.01)), 0.75, 0.75, 0.02, 16); obj('Mortero__base', bm, False)
bm = bmesh.new(); cono(bm, M_trs((0,0,0.03)), 0.5, 0.5, 0.03, 12); obj('Ceniza__brasas', bm, False)

# leña cruzada que asoma por la boca
bm = bmesh.new()
for a, dx in ((0.25, 0.08), (-0.3, -0.1), (1.4, 0.0)):
    cono(bm, M_trs((dx, -0.15, 0.1), (math.pi/2, 0, a)), 0.065, 0.065, 1.0, 7)
obj('Madera__lena', bm)
bm = bmesh.new()
for a, dx in ((0.25, 0.08), (-0.3, -0.1)):
    v = Vector((math.sin(a), -math.cos(a), 0))*0.5 + Vector((dx,-0.15,0.1))
    cono(bm, M_trs(tuple(v), (math.pi/2,0,a)), 0.067, 0.067, 0.02, 7)
obj('MaderaClara__cortes', bm, False)

# llamas: 5 lenguas, cada una objeto propio (para animarlas)
llamas = []
for i,(x,y,h) in enumerate(((0,-0.05,0.55),(0.18,0.05,0.42),(-0.18,0.02,0.45),(0.05,-0.3,0.35),(-0.1,-0.28,0.3))):
    bm = bmesh.new(); cono(bm, M_trs((0,0,h/2)), 0.13, 0.0, h, 6)
    o = obj(f'FXFuego__llama{i}', bm, False); o.location = (x,y,0.08); llamas.append(o)
    bm = bmesh.new(); cono(bm, M_trs((0,0,h*0.3)), 0.07, 0.0, h*0.55, 5)
    c = obj(f'FXFuegoCentro__llama{i}', bm, False); c.parent = o; c.location = (0,-0.02,0.0)

# =====================================================================
# 2. PAILA de barro: gordita, borde grueso, franja amarilla con puntos rojos
# =====================================================================
Z0 = 0.36
perfil = [(0.0,Z0),(0.28,Z0+0.01),(0.5,Z0+0.08),(0.66,Z0+0.2),(0.74,Z0+0.34),(0.76,Z0+0.44),
          (0.84,Z0+0.48),(0.86,Z0+0.54),(0.8,Z0+0.58),(0.7,Z0+0.56),(0.68,Z0+0.5)]
bm = bmesh.new(); torno(bm, perfil, 16); obj('Barro__paila', bm)
# franja (anillo un pelo más grande, solo la banda media)
bm = bmesh.new(); torno(bm, [(0.715,Z0+0.27),(0.755,Z0+0.33),(0.77,Z0+0.39)], 16); obj('Franja__banda', bm)
bm = bmesh.new()
for i in range(8):
    a = i*math.tau/8 + 0.39
    cono(bm, M_trs((0.765*math.cos(a), 0.765*math.sin(a), Z0+0.33), (0,math.pi/2,a), (1,0.8,1.3)), 0.05, 0.05, 0.03, 4)
obj('Punto__puntos', bm)
# asas de oreja
bm = bmesh.new()
for s in (1,-1):
    bmesh.ops.create_cone  # noqa
    g = bmesh.ops.create_circle(bm, cap_ends=False, segments=10, radius=0.1)
    # toro simple: lo armamos con torno en un objeto aparte
bm.free()
for s,nm in ((1,'der'),(-1,'izq')):
    bm = bmesh.new()
    # toro: perfil circular girado
    perfil_t = [(0.1+0.035*math.cos(t), 0.035*math.sin(t)) for t in [k*math.tau/6 for k in range(5)]]
    torno(bm, perfil_t, 8)
    bmesh.ops.transform(bm, verts=bm.verts, matrix=M_trs((s*0.86,0,Z0+0.42),(math.pi/2,0,0),(1,1,1)))
    obj(f'BarroOsc__asa_{nm}', bm)

# aceite dorado (un disco con leve domo) y burbujas
bm = bmesh.new(); torno(bm, [(0.0,Z0+0.505),(0.4,Z0+0.5),(0.7,Z0+0.49)], 16); obj('Aceite__superficie', bm)
burbujas = []
for i in range(9):
    a = random.uniform(0, math.tau); r = random.uniform(0.15, 0.6)
    bm = bmesh.new(); esfera(bm, M_trs(s=(1,1,0.7)), 1)
    o = obj(f'FXBurbuja__b{i}', bm); o.location = (r*math.cos(a), r*math.sin(a), Z0+0.5)
    o.scale = (0.045,)*3; o['fase'] = random.random(); burbujas.append(o)

# =====================================================================
# 3. BUÑUELOS: bolitas gorditas con "tapa" más clara (se ven doraditos)
# =====================================================================
def bunuelo(nombre, pos, r=0.11):
    bm = bmesh.new(); esfera(bm, M_trs(s=(r,r,r*0.92)), 2)
    for f in bm.faces:            # la tapa de arriba, más doradita
        if f.calc_center_median().z > r*0.45: f.material_index = 1
    o = obj('Bunuelo__'+nombre, bm); o.location = pos
    o.data.materials.append(mat('BunueloTop'))
    return o
flotan = [bunuelo(f'aceite{i}', (x,y,Z0+0.52)) for i,(x,y) in enumerate(((0.25,0.12),(-0.22,0.2),(0.02,-0.28),(-0.3,-0.12),(0.12,0.4)))]
for i,o in enumerate(flotan): o['fase'] = i/len(flotan)

# =====================================================================
# 4. ESPUMADERA de madera metida en la paila
# =====================================================================
bm = bmesh.new()
cono(bm, M_trs((0.55,-0.2,1.15),(0.0,-0.55,0.35)), 0.035, 0.03, 0.95, 8)
obj('MaderaClara__mango', bm)
bm = bmesh.new(); cono(bm, M_trs((0.38,-0.12,Z0+0.56),(0,0.25,0)), 0.17, 0.17, 0.025, 12); obj('Metal__espumadera', bm)

# =====================================================================
# 5. MESITA con plato de buñuelos en pirámide + trapo rojo
# =====================================================================
bm = bmesh.new()
caja(bm, M_trs((1.25,0.15,0.5),(0,0,0.2),(0.6,0.5,0.07)), bevel=0.02)
for dx,dy in ((-0.24,-0.19),(0.24,-0.19),(-0.24,0.19),(0.24,0.19)):
    p = M_trs((1.25,0.15,0),(0,0,0.2)) @ Vector((dx,dy,0.23))
    caja(bm, M_trs(tuple(p),(0,0,0.2),(0.07,0.07,0.46)))
obj('Madera__mesita', bm)
bm = bmesh.new(); cono(bm, M_trs((1.25,0.15,0.555)), 0.22, 0.26, 0.04, 14); obj('Plato__plato', bm)
k = 0
for capa,(n,rr,z) in enumerate(((3,0.1,0.66),(1,0.0,0.82))):
    for i in range(n):
        a = i*math.tau/max(n,1) + capa*0.5
        bunuelo(f'plato{k}', (1.25+rr*math.cos(a), 0.15+rr*math.sin(a), z), 0.1); k += 1
bm = bmesh.new(); caja(bm, M_trs((1.0,-0.12,0.48),(0,0.0,0.2),(0.3,0.25,0.2)), bevel=0.04); obj('Tela__trapo', bm)

# =====================================================================
# 6. VAPOR: tres nubecitas que suben en bucle
# =====================================================================
vapores = []
for i in range(3):
    bm = bmesh.new(); esfera(bm, M_trs(), 1)
    for j,(dx,dz,r) in enumerate(((0.12,0.05,0.7),(-0.1,0.02,0.6))):
        esfera(bm, M_trs((dx,0,dz),s=(r,r,r)), 1)
    o = obj(f'FXVapor__nube{i}', bm); o['fase'] = i/3; vapores.append(o)

# =====================================================================
# ANIMACIÓN (bucle de 48 cuadros)
# =====================================================================
sc = bpy.context.scene
sc.frame_start, sc.frame_end = 1, LOOP
def key(o, f, **kw):
    for k,v in kw.items(): setattr(o, k, v); o.keyframe_insert(k, frame=f)
for o in burbujas:
    f0 = int(o['fase']*LOOP)
    for f, s in ((0,0.0),(10,0.05),(16,0.075),(17,0.0)):
        key(o, 1+(f0+f)%LOOP, scale=(s,s,s*0.8))
for i,o in enumerate(llamas):
    for f in range(0, LOOP+1, 6):
        s = 1 + 0.25*math.sin(f/LOOP*math.tau*2 + i*1.7)
        key(o, 1+f, scale=(1/ math.sqrt(s), 1/math.sqrt(s), s))
for o in flotan:
    x,y,z = o.location
    for f in range(0, LOOP+1, 8):
        t = f/LOOP*math.tau + o['fase']*math.tau
        key(o, 1+f, location=(x,y,z+0.025*math.sin(t)), rotation_euler=(0.08*math.sin(t),0.08*math.cos(t),t*0.25))
for o in vapores:
    f0 = int(o['fase']*LOOP)
    for f,(z,s) in ((0,(Z0+0.65,0.05)),(12,(Z0+0.95,0.14)),(30,(Z0+1.4,0.18)),(47,(Z0+1.8,0.0))):
        key(o, 1+(f0+f)%LOOP, location=(0.05*math.sin(f0),0.1,z), scale=(s,s,s))
for o in colec.objects:
    if o.animation_data and o.animation_data.action:
        try:
            for fc in o.animation_data.action.fcurves:
                fc.modifiers.new('CYCLES')
        except Exception: pass

tris = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in colec.objects if not o.name.startswith('FX'))
print(f'{NOMBRE}: {len(colec.objects)} piezas, {tris} triángulos (sin FX)')
