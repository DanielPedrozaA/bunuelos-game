"""Freidora nivel 3: "La freidora doble". Diseño v1 (18 dic 2026).

Igual que freidora_n1.py y freidora_n2.py: corre en Blender abierto o con
el módulo bpy y arma la colección "Freidora_N3" con animación en bucle.
Los grupos FX* son solo vista previa (en Roblox son partículas).
"""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix

random.seed(7)
NOMBRE = 'Freidora_N3'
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
 'LlamaGas':'3FA9FF','LlamaGasCentro':'C8F0FF','Pipeta':'FFC928','Raro':'22D33F','Brillo':'B9FF7A','RaroAzul':'2F8BFF','BrilloAzul':'9FE0FF','LuzVerde':'3CFF6A','LuzRoja':'FF3B3B','Humo':'F4F4F4',
}
EMITE = {'Fuego':6.0,'FuegoCentro':8.0,'Aceite':0.35,'LlamaGas':6.0,'LlamaGasCentro':8.0,'Raro':0.5,'Brillo':3.0,'RaroAzul':0.6,'BrilloAzul':3.0,'LuzVerde':5.0,'LuzRoja':5.0}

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
# Freidora nivel 3: "La freidora doble". La primera máquina de verdad:
# gabinete de acero con dos pozos de aceite, canastas que suben y bajan
# solas, campana con chimenea que echa humo, rampa que deja caer los
# buñuelos en una bandeja, bombillos, y aparece el buñuelo raro (azul).
# =====================================================================
def bunuelo(nombre, pos, r=0.11, grupo='Bunuelo', tapa='BunueloTop'):
    bm = bmesh.new(); esfera(bm, M_trs(s=(r,r,r*0.92)), 2)
    for f in bm.faces:
        if f.calc_center_median().z > r*0.45: f.material_index = 1
    o = obj(f'{grupo}__'+nombre, bm); o.location = pos
    o.data.materials.append(mat(tapa))
    return o

W, P, H = 2.2, 1.1, 1.0     # ancho, fondo y alto del gabinete
# ---------- 1. GABINETE ----------
bm = bmesh.new(); caja(bm, M_trs((0,0,H/2+0.12),s=(W,P,H)), bevel=0.06); obj('Aluminio__gabinete', bm)
bm = bmesh.new(); caja(bm, M_trs((0,-P/2-0.005,0.55),s=(W-0.16,0.04,0.62)), bevel=0.03); obj('Estufa__frente', bm)
bm = bmesh.new()
caja(bm, M_trs((0,-P/2-0.03,0.9),s=(W+0.02,0.05,0.09)), bevel=0.02)
caja(bm, M_trs((0,-P/2-0.03,0.2),s=(W+0.02,0.05,0.07)), bevel=0.02)
obj('Pipeta__franjas', bm)
bm = bmesh.new()
for x in (-W/2+0.15, W/2-0.15):
    for y in (-P/2+0.15, P/2-0.15): cono(bm, M_trs((x,y,0.06)), 0.07, 0.09, 0.12, 8)
obj('Negro__patas', bm)
# dos perillas grandes y un bombillo por pozo
bm = bmesh.new()
for x in (-0.55, 0.55):
    cono(bm, M_trs((x,-P/2-0.08,0.6),(math.pi/2,0,0)), 0.12, 0.1, 0.1, 10)
obj('Pipeta__perillas', bm)
bm = bmesh.new()
for x in (-0.55, 0.55): caja(bm, M_trs((x,-P/2-0.14,0.6),s=(0.04,0.04,0.18)))
obj('Negro__marcas', bm)
luces = []
for i,x in enumerate((-0.2, 0.2)):
    bm = bmesh.new(); esfera(bm, M_trs(s=(0.06,0.06,0.06)), 1)
    o = obj(f'LuzVerde__bombillo{i}', bm); o.location = (x,-P/2-0.06,0.72); luces.append(o)
# pozos de aceite
Z0 = H + 0.12
pozos = (-0.52, 0.52)
bm = bmesh.new()
for x in pozos: caja(bm, M_trs((x,-0.05,Z0-0.02),s=(0.9,0.78,0.06)))
obj('Negro__pozos', bm)
bm = bmesh.new()
for x in pozos: caja(bm, M_trs((x,-0.05,Z0+0.005),s=(0.84,0.72,0.03)))
obj('Aceite__superficie', bm)
burbujas = []
for i in range(12):
    x = random.choice(pozos)+random.uniform(-0.35,0.35); y = random.uniform(-0.38,0.28)
    bm = bmesh.new(); esfera(bm, M_trs(s=(1,1,0.7)), 1)
    o = obj(f'FXBurbuja__b{i}', bm); o.location = (x,y,Z0+0.02)
    o.scale = (0.05,)*3; o['fase'] = random.random(); burbujas.append(o)

# ---------- 2. CANASTAS que suben y bajan (con buñuelos adentro) ----------
canastas = []
for i,x in enumerate(pozos):
    bm = bmesh.new()
    x0,x1,y0,y1,h = -0.32,0.32,-0.25,0.25,0.22
    caja(bm, M_trs((0,0,0),s=(x1-x0,y1-y0,0.03)))
    for y in (y0,y1): caja(bm, M_trs((0,y,h/2),s=(x1-x0,0.03,h)))
    for xx in (x0,x1): caja(bm, M_trs((xx,0,h/2),s=(0.03,y1-y0,h)))
    caja(bm, M_trs((0,y0-0.25,h),s=(0.05,0.5,0.05)))         # mango
    obj(f'Aluminio__canasta{i}', bm)
    c = colec.objects[f'Aluminio__canasta{i}']
    bm = bmesh.new(); caja(bm, M_trs((0,y0-0.48,h),s=(0.09,0.16,0.09)), bevel=0.02)
    m = obj(f'Estufa__mango{i}', bm); m.parent = c
    for k,(bx,by) in enumerate(((-0.15,-0.1),(0.0,0.08),(0.15,-0.1),(-0.12,0.1),(0.14,0.1))):
        b = bunuelo(f'canasta{i}_{k}', (bx,by,0.1), 0.1); b.parent = c
    c.location = (x,-0.05,Z0-0.12); c['fase'] = i*0.5; canastas.append(c)
# el buñuelo raro: azul, en la canasta derecha, con anillo de brillo
raro = bunuelo('raro', (0.0,0.0,0.16), 0.13, 'RaroAzul', 'RaroAzul'); raro.parent = canastas[1]
bm = bmesh.new(); torno(bm, [(0.19+0.025*math.cos(t), 0.025*math.sin(t)) for t in [k*math.tau/5 for k in range(6)]], 12)
halo = obj('FXBrilloAzul__halo', bm); halo.parent = raro
chispas = []
for i in range(4):
    bm = bmesh.new()
    for ax in ((1,0.2,0.2),(0.2,1,0.2),(0.2,0.2,1)): caja(bm, M_trs(s=(ax[0]*0.12,ax[1]*0.12,ax[2]*0.12)))
    o = obj(f'FXBrilloAzul__chispa{i}', bm, False); o['fase'] = i/4; o.parent = raro; chispas.append(o)

# ---------- 3. ESPALDAR, CAMPANA y CHIMENEA ----------
bm = bmesh.new(); caja(bm, M_trs((0,P/2-0.05,Z0+0.45),s=(W,0.1,0.9)), bevel=0.03); obj('Aluminio__espaldar', bm)
bm = bmesh.new()
M = Matrix.Translation((0,0.0,Z0+1.12)) @ Matrix.Diagonal((1.0,0.5,1,1)) @ Matrix.Rotation(math.pi/4,4,'Z')
cono(bm, M, 1.62, 0.42, 0.46, 4)
obj('Estufa__campana', bm)
bm = bmesh.new(); caja(bm, M_trs((0,0.0,Z0+0.87),s=(2.32,1.18,0.08)), bevel=0.03); obj('Pipeta__borde', bm)
bm = bmesh.new()
cono(bm, M_trs((0,0.0,Z0+1.6)), 0.24, 0.24, 0.6, 10)
cono(bm, M_trs((0,0.0,Z0+1.95)), 0.36, 0.2, 0.12, 10)
obj('AluminioOsc__chimenea', bm)
# letrero de la campana: buñuelo pintado en un círculo (sin texto)
bm = bmesh.new(); cono(bm, M_trs((0,-0.4,Z0+1.13),(math.radians(62),0,0)), 0.24, 0.24, 0.05, 14); obj('Pipeta__medalla', bm)
bunuelo('medalla', (0,-0.45,Z0+1.16), 0.14)

# ---------- 4. RAMPA y BANDEJA de salida ----------
bm = bmesh.new()
caja(bm, M_trs((W/2+0.42,-0.05,Z0-0.18),(0,math.radians(28),0),(0.9,0.5,0.04)))
for y in (-0.3,0.2): caja(bm, M_trs((W/2+0.42,y,Z0-0.12),(0,math.radians(28),0),(0.9,0.04,0.14)))
obj('Aluminio__rampa', bm)
bm = bmesh.new(); caja(bm, M_trs((W/2+0.95,-0.05,0.4),s=(0.7,0.8,0.8)), bevel=0.04); obj('Estufa__mesa', bm)
bm = bmesh.new(); caja(bm, M_trs((W/2+0.95,-0.05,0.83),s=(0.66,0.76,0.06))); obj('Aluminio__bandeja', bm)
k = 0
for capa,(nx,ny,z) in enumerate(((3,3,0.95),(2,2,1.1),(1,1,1.25))):
    for ix in range(nx):
        for iy in range(ny):
            x = W/2+0.95 + (ix-(nx-1)/2)*0.19; y = -0.05 + (iy-(ny-1)/2)*0.19
            bunuelo(f'bandeja{k}', (x,y,z), 0.1); k += 1
rodando = []
for i in range(2):
    b = bunuelo(f'rueda{i}', (0,0,0), 0.1); b['fase'] = i/2; rodando.append(b)

# ---------- 5. HUMO de la chimenea ----------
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
    for f, s in ((0,0.0),(10,0.05),(16,0.075),(17,0.0)):
        key(o, 1+(f0+f)%LOOP, scale=(s,s,s*0.8))
for c in canastas:      # baja al aceite, fríe, sube y escurre
    x,y,z = c.location; f0 = int(c['fase']*LOOP)
    for f,dz in ((0,0.0),(8,0.0),(16,0.38),(30,0.38),(38,0.0)):
        key(c, 1+(f0+f)%LOOP, location=(x,y,z+dz))
for i,o in enumerate(luces):
    for f in range(0, LOOP+1, 12):
        s = 1.0 if (f//12+i)%2==0 else 0.6
        key(o, 1+f, scale=(0.06*s/0.06,)*3)
for o in chispas:
    for f in range(0, LOOP+1, 6):
        t = f/LOOP*math.tau + o['fase']*math.tau
        s = 0.5+0.5*abs(math.sin(t*1.5))
        key(o, 1+f, location=(0.24*math.cos(t), 0.24*math.sin(t), 0.18+0.07*math.sin(2*t)), scale=(s,s,s), rotation_euler=(0,0,t))
a = Vector((W/2+0.05,-0.05,Z0-0.0)); b = Vector((W/2+0.8,-0.05,Z0-0.38+0.05))
for o in rodando:
    f0 = int(o['fase']*LOOP)
    for f in range(0, 25, 6):
        t = f/24; p = a.lerp(b, t)
        key(o, 1+(f0+f)%LOOP, location=tuple(p), rotation_euler=(0,t*6,0), scale=(1,1,1))
    key(o, 1+(f0+25)%LOOP, scale=(0,0,0))
for o in vapores:
    f0 = int(o['fase']*LOOP)
    for f,(z,s) in ((0,(Z0+2.0,0.08)),(14,(Z0+2.4,0.16)),(32,(Z0+2.9,0.2)),(47,(Z0+3.3,0.0))):
        key(o, 1+(f0+f)%LOOP, location=(0.05*math.sin(f0),0.05,z), scale=(s,s,s))

tris = sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in colec.objects if not o.name.startswith('FX'))
print(f'{NOMBRE}: {len(colec.objects)} piezas, {tris} triángulos (sin FX)')
