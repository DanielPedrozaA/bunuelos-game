"""Freidora nivel 2: "La paila a gas". Diseño v1 (18 dic 2026).

Igual que freidora_n1.py: corre en Blender abierto o con el módulo bpy y
arma la colección "Freidora_N2" con animación en bucle de 48 cuadros.
Los grupos FX* son solo vista previa (en Roblox son partículas).
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix

random.seed(7)
NOMBRE = 'Freidora_N2'
LOOP = 48

# ---------- paleta (saturada, estilo top Roblox) ----------
COL = {
 'Ladrillo':'D9542B','LadrilloOsc':'A8381F','Mortero':'F2D3A4',
 'Barro':'E8783A','BarroOsc':'B9532A','Franja':'FFC928','Punto':'E0262E',
 'Aceite':'FFB81F','Burbuja':'FFE680','Bunuelo':'D98A2B','BunueloTop':'F2B04A',
 'Madera':'8A5432','MaderaClara':'C48A55','Fuego':'FF6A00','FuegoCentro':'FFE04A',
 'Vapor':'FFFFFF','Metal':'C9D2DA','Tela':'E0262E','TelaBlanca':'FFF6E5',
 'Letrero':'FFC928','LetreroBorde':'E0262E','Plato':'FFF6E5','Ceniza':'4A3B36',
 'Aluminio':'D5DEE6','AluminioOsc':'8E9BA8','Estufa':'E0262E','EstufaOsc':'9E1A20','Negro':'2B2522',
 'LlamaGas':'3FA9FF','LlamaGasCentro':'C8F0FF','Pipeta':'FFC928','Raro':'22D33F','Brillo':'B9FF7A',
}
EMITE = {'Fuego':6.0,'FuegoCentro':8.0,'Aceite':0.35,'LlamaGas':6.0,'LlamaGasCentro':8.0,'Raro':0.5,'Brillo':3.0}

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
    if g in ('Aluminio','AluminioOsc'):
        p.inputs['Metallic'].default_value = 0.85; p.inputs['Roughness'].default_value = 0.28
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
# Freidora nivel 2: "La paila a gas". Sube de la leña al gas:
# estufa roja con patas, paila de aluminio grande, pipeta de gas,
# escurridor con buñuelos y el primer buñuelo poco común (verde que brilla).
# =====================================================================
def bunuelo(nombre, pos, r=0.11, grupo='Bunuelo', tapa='BunueloTop'):
    bm = bmesh.new(); esfera(bm, M_trs(s=(r,r,r*0.92)), 2)
    for f in bm.faces:
        if f.calc_center_median().z > r*0.45: f.material_index = 1
    o = obj(f'{grupo}__'+nombre, bm); o.location = pos
    o.data.materials.append(mat(tapa))
    return o

# ---------- 1. ESTUFA: tambor rojo con boca, 3 patas, perilla ----------
ZE = 0.62
bm = bmesh.new(); torno(bm, [(0.0,ZE),(0.62,ZE),(0.66,ZE-0.04),(0.66,0.3),(0.6,0.26),(0.0,0.26)], 12)
obj('Estufa__tambor', bm)
bm = bmesh.new(); torno(bm, [(0.67,ZE-0.12),(0.7,ZE-0.08),(0.67,ZE-0.04)], 12); obj('Pipeta__franja', bm)
bm = bmesh.new(); torno(bm, [(0.6,ZE+0.02),(0.64,ZE+0.05),(0.6,ZE+0.08),(0.3,ZE+0.08),(0.3,ZE+0.02)], 12)
for i in range(4):   # parrilla en cruz
    a = i*math.pi/2 + math.pi/4
    caja(bm, M_trs((0.45*math.cos(a),0.45*math.sin(a),ZE+0.1),(0,0,a),(0.32,0.06,0.06)))
obj('Negro__parrilla', bm)
bm = bmesh.new()
for i in range(3):
    a = i*math.tau/3 + math.pi/2
    x,y = 0.5*math.cos(a), 0.5*math.sin(a)
    cono(bm, M_trs((x,y,0.15),(0.18*math.sin(a),-0.18*math.cos(a),0)), 0.06, 0.08, 0.34, 6)
obj('EstufaOsc__patas', bm)
bm = bmesh.new()
for i in range(3):
    a = i*math.tau/3 + math.pi/2
    esfera(bm, M_trs((0.56*math.cos(a),0.56*math.sin(a),0.03),s=(0.1,0.1,0.05)), 1)
obj('Negro__pies', bm)
# perilla grande al frente
bm = bmesh.new(); cono(bm, M_trs((0.0,-0.68,0.45),(math.pi/2,0,0)), 0.11, 0.09, 0.1, 10); obj('Pipeta__perilla', bm)
bm = bmesh.new(); caja(bm, M_trs((0.0,-0.75,0.45),s=(0.04,0.04,0.17))); obj('Negro__marca', bm)
# anillo de llamas azules (vista previa: partículas en Roblox)
llamas = []
for i in range(8):
    a = i*math.tau/8
    bm = bmesh.new(); cono(bm, M_trs((0,0,0.09)), 0.07, 0.0, 0.18, 5)
    o = obj(f'FXLlamaGas__llama{i}', bm, False); o.location = (0.32*math.cos(a),0.32*math.sin(a),ZE+0.02)
    bm = bmesh.new(); cono(bm, M_trs((0,0,0.05)), 0.035, 0.0, 0.1, 4)
    c = obj(f'FXLlamaGasCentro__llama{i}', bm, False); c.parent = o
    llamas.append(o)

# ---------- 2. PAILA de aluminio grande y brillante ----------
Z0 = ZE + 0.12
perfil = [(0.0,Z0),(0.45,Z0+0.01),(0.72,Z0+0.08),(0.9,Z0+0.22),(0.98,Z0+0.36),(1.0,Z0+0.42),
          (1.06,Z0+0.44),(1.06,Z0+0.5),(0.96,Z0+0.5),(0.94,Z0+0.45)]
bm = bmesh.new(); torno(bm, perfil, 18); obj('Aluminio__paila', bm)
bm = bmesh.new(); torno(bm, [(0.93,Z0+0.27),(0.975,Z0+0.32),(0.99,Z0+0.36)], 18); obj('AluminioOsc__banda', bm)
for s,nm in ((1,'der'),(-1,'izq')):
    bm = bmesh.new()
    caja(bm, M_trs((s*1.12,0,Z0+0.47),s=(0.16,0.1,0.06)), bevel=0.02)
    caja(bm, M_trs((s*1.28,0,Z0+0.5),s=(0.22,0.16,0.1)), bevel=0.04)
    obj(f'Negro__asa_{nm}', bm)
bm = bmesh.new(); torno(bm, [(0.0,Z0+0.445),(0.5,Z0+0.44),(0.94,Z0+0.43)], 18); obj('Aceite__superficie', bm)
burbujas = []
for i in range(11):
    a = random.uniform(0, math.tau); r = random.uniform(0.15, 0.85)
    bm = bmesh.new(); esfera(bm, M_trs(s=(1,1,0.7)), 1)
    o = obj(f'FXBurbuja__b{i}', bm); o.location = (r*math.cos(a), r*math.sin(a), Z0+0.44)
    o.scale = (0.05,)*3; o['fase'] = random.random(); burbujas.append(o)
flotan = []
pos = ((0.35,0.15),(-0.3,0.3),(0.05,-0.4),(-0.45,-0.15),(0.2,0.55),(0.6,-0.2),(-0.1,0.0))
for i,(x,y) in enumerate(pos):
    flotan.append(bunuelo(f'aceite{i}', (x,y,Z0+0.46), 0.12))
# el buñuelo poco común: verde que brilla, con chispitas
raro = bunuelo('raro', (-0.45,-0.35,Z0+0.49), 0.15, 'Raro', 'Raro')
bm = bmesh.new(); torno(bm, [(0.2+0.025*math.cos(t), 0.025*math.sin(t)) for t in [k*math.tau/5 for k in range(6)]], 12)
halo = obj('FXBrillo__halo', bm); halo.parent = raro; halo.location = (0,0,0.02)
flotan.append(raro)
chispas = []
for i in range(3):
    bm = bmesh.new()
    for ax in ((1,0.2,0.2),(0.2,1,0.2),(0.2,0.2,1)):
        caja(bm, M_trs(s=(ax[0]*0.12,ax[1]*0.12,ax[2]*0.12)))
    o = obj(f'FXBrillo__chispa{i}', bm, False); o['fase'] = i/3; chispas.append(o)
for i,o in enumerate(flotan): o['fase'] = i/len(flotan)

# ---------- 3. PIPETA de gas con manguera ----------
bm = bmesh.new()
torno(bm, [(0.0,0.0),(0.26,0.0),(0.3,0.06),(0.3,0.62),(0.24,0.74),(0.1,0.78),(0.0,0.78)], 12)
bmesh.ops.translate(bm, verts=bm.verts, vec=(-1.35,0.45,0))
obj('Pipeta__cilindro', bm)
bm = bmesh.new(); torno(bm, [(0.305,0.3),(0.31,0.34),(0.305,0.42)], 12)
bmesh.ops.translate(bm, verts=bm.verts, vec=(-1.35,0.45,0)); obj('Estufa__franja', bm)
bm = bmesh.new(); cono(bm, M_trs((-1.35,0.45,0.84)), 0.05, 0.05, 0.12, 8)
caja(bm, M_trs((-1.35,0.45,0.92),s=(0.22,0.05,0.05)))
obj('Metal__valvula', bm)
bm = bmesh.new()
puntos = [Vector((-1.35,0.45,0.9)),Vector((-1.15,0.35,0.95)),Vector((-0.95,0.2,0.75)),Vector((-0.8,0.05,0.45)),Vector((-0.64,-0.05,0.45))]
for a,b in zip(puntos, puntos[1:]):
    d = b-a; q = d.to_track_quat('Z','Y')
    M = Matrix.Translation((a+b)/2) @ q.to_matrix().to_4x4()
    cono(bm, M, 0.035, 0.035, d.length+0.03, 6)
obj('Negro__manguera', bm)

# ---------- 4. ESCURRIDOR colgado a la derecha con buñuelos ----------
bm = bmesh.new()
x0,x1,y0,y1,z0,z1 = 1.25,1.75,-0.3,0.3,0.8,1.0
caja(bm, M_trs(((x0+x1)/2,(y0+y1)/2,z0),s=(x1-x0,y1-y0,0.03)))
for y in (y0,y1): caja(bm, M_trs(((x0+x1)/2,y,(z0+z1)/2),s=(x1-x0,0.03,z1-z0)))
for x in (x0,x1): caja(bm, M_trs((x,(y0+y1)/2,(z0+z1)/2),s=(0.03,y1-y0,z1-z0)))
for i in range(2):
    x = x0 + (i+1)*(x1-x0)/3
    caja(bm, M_trs((x,(y0+y1)/2,z0+0.01),s=(0.02,y1-y0,0.02)))
for x in (x0+0.04,x1-0.04):     # patas del escurridor
    for y in (y0+0.04,y1-0.04): caja(bm, M_trs((x,y,z0/2),s=(0.04,0.04,z0)))
obj('Aluminio__escurridor', bm)
k = 0
for x in (1.37,1.5,1.63):
    for y in (-0.15,0.0,0.15):
        bunuelo(f'escurre{k}', (x+random.uniform(-0.02,0.02),y,z0+0.11), 0.09); k += 1
bm = bmesh.new(); cono(bm, M_trs((0.98,-0.05,Z0+0.62),(0.0,math.radians(70),0.0)), 0.03, 0.03, 0.75, 8); obj('Negro__mango', bm)
bm = bmesh.new(); cono(bm, M_trs((0.66,-0.05,Z0+0.5),(0,0.35,0)), 0.2, 0.2, 0.03, 12); obj('Metal__espumadera', bm)

# ---------- 6. VAPOR ----------
vapores = []
for i in range(3):
    bm = bmesh.new(); esfera(bm, M_trs(), 2)
    for (dx,dz,r) in ((0.12,0.05,0.7),(-0.1,0.02,0.6)): esfera(bm, M_trs((dx,0,dz),s=(r,r,r)), 1)
    o = obj(f'FXVapor__nube{i}', bm); o['fase'] = i/3; vapores.append(o)

# ---------- ANIMACIÓN (bucle de 48 cuadros) ----------
sc = bpy.context.scene
sc.frame_start, sc.frame_end = 1, LOOP
def key(o, f, **kw):
    for k_,v in kw.items(): setattr(o, k_, v); o.keyframe_insert(k_, frame=f)
for o in burbujas:
    f0 = int(o['fase']*LOOP)
    for f, s in ((0,0.0),(10,0.055),(16,0.08),(17,0.0)):
        key(o, 1+(f0+f)%LOOP, scale=(s,s,s*0.8))
for i,o in enumerate(llamas):
    for f in range(0, LOOP+1, 6):
        s = 1 + 0.3*math.sin(f/LOOP*math.tau*3 + i*1.3)
        key(o, 1+f, scale=(1/math.sqrt(s), 1/math.sqrt(s), s))
for o in flotan:
    x,y,z = o.location
    for f in range(0, LOOP+1, 8):
        t = f/LOOP*math.tau + o['fase']*math.tau
        key(o, 1+f, location=(x,y,z+0.03*math.sin(t)), rotation_euler=(0.08*math.sin(t),0.08*math.cos(t),t*0.25))
rx,ry,rz = raro.location
for o in chispas:
    for f in range(0, LOOP+1, 6):
        t = f/LOOP*math.tau + o['fase']*math.tau
        s = 0.5+0.5*abs(math.sin(t*1.5))
        key(o, 1+f, location=(rx+0.22*math.cos(t), ry+0.22*math.sin(t), rz+0.2+0.08*math.sin(2*t)), scale=(s,s,s), rotation_euler=(0,0,t))
for o in vapores:
    f0 = int(o['fase']*LOOP)
    for f,(z,s) in ((0,(Z0+0.6,0.04)),(12,(Z0+0.9,0.11)),(30,(Z0+1.3,0.14)),(47,(Z0+1.7,0.0))):
        key(o, 1+(f0+f)%LOOP, location=(0.05*math.sin(f0),0.1,z), scale=(s,s,s))

tris = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in colec.objects if not o.name.startswith('FX'))
print(f'{NOMBRE}: {len(colec.objects)} piezas, {tris} triángulos (sin FX)')
