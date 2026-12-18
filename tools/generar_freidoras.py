"""Genera la freidora de buñuelos en 5 niveles (mejoras estilo Clash of Clans).

Uso (desde cualquier carpeta):
    blender -b -P tools/generar_freidoras.py            # con Blender
    python3 tools/generar_freidoras.py                  # con el módulo bpy de pip
    ... -- norender                                     # salta el render

Salidas, relativas a la raíz del repo:
    art/blender/freidoras.blend
    art/export/freidora_n1.fbx ... freidora_n5.fbx   (cada una centrada en el origen)
    art/renders/freidoras_niveles.png

Piezas nombradas Grupo__nombre; el grupo decide el material (ver COL).
Nivel 1 paila de barro en fogón de leña, 2 paila de aluminio en estufa de gas,
3 freidora doble de acero con campana, 4 freidora industrial con banda,
5 mega freidora dorada con tanque y chimenea.
"""
import bpy, bmesh, math, sys
from pathlib import Path
from mathutils import Vector, Matrix

ARGS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
RENDER = 'norender' not in ARGS

RAIZ = Path(__file__).resolve().parents[1]
DIR_BLENDER = RAIZ/'art'/'blender'; DIR_EXPORT = RAIZ/'art'/'export'; DIR_RENDERS = RAIZ/'art'/'renders'
for d in (DIR_BLENDER, DIR_EXPORT, DIR_RENDERS): d.mkdir(parents=True, exist_ok=True)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
S = 3.0  # studs por metro

COL = {'Barro':'B5653A','Piedra':'8B867D','Madera':'6B432E','Fuego':'FF7A1A','Aceite':'E0A32E',
'Bunuelo':'C9711F','Aluminio':'9EA4AA','Acero':'C9CDD1','Oscuro':'33302F','Acento':'C4252C',
'Gas':'3E78B2','Llama':'5AB0FF','Piloto':'3CFF6A','Oro':'F2B632','Humo':'EEEEEE','Insignia':'C4252C',
'Pantalla':'F4E7A8','Banda':'2A2A2A'}
EMITE = {'Fuego':3.0,'Llama':3.0,'Piloto':4.0,'Pantalla':0.6}

B = {}
def add(n, fn):
    if n not in B: B[n] = bmesh.new()
    fn(B[n])
def box(n,x0,x1,y0,y1,z0,z1,rz=0):
    c=Vector(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2))
    M=Matrix.Translation(c)@Matrix.Rotation(rz,4,'Z')@Matrix.Diagonal((x1-x0,y1-y0,z1-z0,1))
    add(n,lambda bm: bmesh.ops.create_cube(bm,size=1,matrix=M))
def cyl(n,x,y,z0,z1,r,seg=12,r2=None,rot=None):
    """Cilindro/cono vertical de z0 a z1; rot=('X'|'Y',ang) lo gira alrededor de su centro."""
    c=Vector((x,y,(z0+z1)/2)); M=Matrix.Translation(c)
    if rot: M=M@Matrix.Rotation(rot[1],4,rot[0])
    add(n,lambda bm: bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,
        radius2=r if r2 is None else r2,depth=z1-z0,matrix=M))
def ball(n,x,y,z,r,sub=1,sz=1):
    M=Matrix.Translation((x,y,z))@Matrix.Diagonal((1,1,sz,1))
    add(n,lambda bm: bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r,matrix=M))
def bunuelos(pts,r=0.09):
    for x,y,z in pts: ball('Bunuelo__b',x,y,z,r,2)

# ---------- nivel 1: paila de barro en fogón de leña ----------
def nivel1():
    for i in range(8):
        a=i*math.tau/8; ball('Piedra__fogon',0.5*math.cos(a),0.5*math.sin(a),0.1,0.14,1,0.8)
    for a in (0.3,-0.5,1.6):
        M=Matrix.Translation((0,0,0.08))@Matrix.Rotation(a,4,'Z')@Matrix.Rotation(math.pi/2,4,'Y')
        add('Madera__lena',lambda bm,M=M: bmesh.ops.create_cone(bm,cap_ends=True,segments=6,radius1=0.05,radius2=0.05,depth=0.95,matrix=M))
    for x,y,h in ((0.08,0,0.32),(-0.1,0.08,0.25),(0,-0.1,0.22)): cyl('Fuego__llamas',x,y,0.1,0.1+h,0.09,5,r2=0)
    cyl('Barro__paila',0,0,0.24,0.56,0.32,12,r2=0.52)
    cyl('Barro__borde',0,0,0.54,0.6,0.55,12)
    for s in (1,-1): box('Barro__asa',s*0.55,s*0.68,-0.08,0.08,0.5,0.58)
    cyl('Aceite__superficie',0,0,0.55,0.585,0.49,12)
    bunuelos([(0.15,0.1,0.62),(-0.16,0.05,0.62),(0.02,-0.18,0.62)])

# ---------- nivel 2: paila de aluminio en estufa de gas ----------
def nivel2():
    for x in (-0.45,0.45):  # dos patas en A
        box('Oscuro__pata',x-0.04,x+0.04,-0.35,-0.29,0,0.6); box('Oscuro__pata',x-0.04,x+0.04,0.29,0.35,0,0.6)
        box('Oscuro__travesano',x-0.03,x+0.03,-0.33,0.33,0.15,0.2)
    box('Oscuro__estufa',-0.55,0.55,-0.4,0.4,0.6,0.7)
    for x in (-0.45,0.45): box('Acero__perilla',x-0.04,x+0.04,-0.45,-0.4,0.62,0.68)
    for i in range(6): cyl('Llama__fuego',0.12*math.cos(i*1.05),0.12*math.sin(i*1.05),0.7,0.8,0.035,4,r2=0)
    cyl('Aluminio__paila',0,0,0.74,0.98,0.4,14,r2=0.62)
    cyl('Aluminio__borde',0,0,0.96,1.0,0.64,14)
    for s in (1,-1): box('Aluminio__asa',s*0.62,s*0.78,-0.06,0.06,0.94,0.98)
    cyl('Aceite__superficie',0,0,0.96,0.985,0.59,14)
    bunuelos([(0.2,0.12,1.02),(-0.22,0.1,1.02),(0.0,-0.25,1.02),(-0.05,0.05,1.02)])
    # canastilla escurridora colgada a la derecha
    x0,x1,y0,y1,z0,z1=0.66,1.0,-0.2,0.2,0.62,0.86
    box('Aluminio__canastilla',x0,x1,y0,y1,z0,z0+0.02)
    for y in (y0,y1): box('Aluminio__canastilla',x0,x1,y-0.01,y+0.01,z0,z1)
    for x in (x0,x1): box('Aluminio__canastilla',x-0.01,x+0.01,y0,y1,z0,z1)
    for x in (0.75,0.84,0.93): box('Aluminio__canastilla',x-0.008,x+0.008,y0,y1,z0,z1)
    box('Madera__mango',0.55,0.7,-0.02,0.02,0.84,0.88)
    bunuelos([(0.78,-0.08,0.71),(0.9,0.08,0.71)],0.08)
    # pipeta de gas
    cyl('Gas__pipeta',-0.85,0.15,0,0.6,0.16,10); cyl('Gas__pipeta',-0.85,0.15,0.6,0.7,0.16,10,r2=0.06)
    cyl('Oscuro__valvula',-0.85,0.15,0.7,0.78,0.04,6)

# ---------- nivel 3: freidora doble de acero con campana ----------
def nivel3():
    for x in (-0.75,0.75):
        for y in (-0.38,0.38): cyl('Oscuro__pata',x,y,0,0.12,0.05,6)
    box('Acero__cuerpo',-0.85,0.85,-0.45,0.45,0.12,0.95)
    box('Acento__franja',-0.86,0.86,-0.46,-0.44,0.75,0.82)
    for x in (-0.42,0.42):
        box('Oscuro__pozo',x-0.34,x+0.34,-0.32,0.28,0.9,0.96)
        box('Aceite__superficie',x-0.32,x+0.32,-0.3,0.26,0.93,0.965)
        bunuelos([(x-0.15,-0.1,0.99),(x+0.12,0.08,0.99),(x+0.02,-0.18,0.99)])
        cyl('Oscuro__perilla',x,-0.48,0.45,0.55,0.06,8,rot=('X',math.pi/2))
    # canastas colgadas atrás
    for x in (-0.42,0.42):
        box('Acero__canasta',x-0.25,x+0.25,0.28,0.4,1.05,1.3)
        box('Oscuro__mango',x-0.03,x+0.03,0.1,0.3,1.25,1.29)
    box('Acero__espaldar',-0.85,0.85,0.4,0.45,0.95,1.75)
    for x in (-0.82,0.82): box('Acero__poste',x-0.03,x+0.03,0.15,0.45,1.75,1.8)
    # campana: pirámide truncada (cono de 4 lados)
    M=Matrix.Translation((0,0.15,2.0))@Matrix.Rotation(math.pi/4,4,'Z')
    add('Acero__campana',lambda bm: bmesh.ops.create_cone(bm,cap_ends=True,segments=4,radius1=1.25,radius2=0.45,depth=0.4,matrix=M))
    box('Acero__ducto',-0.2,0.2,-0.05,0.35,2.2,2.6)
    box('Acento__letrero',-0.4,0.4,-0.68,-0.62,1.82,1.98)

# ---------- nivel 4: freidora industrial con banda ----------
def nivel4():
    for x in (-1.0,0.2,1.2):
        for y in (-0.4,0.4): box('Oscuro__pata',x-0.05,x+0.05,y-0.05,y+0.05,0,0.3)
    box('Acero__cuerpo',-1.15,0.35,-0.5,0.5,0.3,1.1)
    box('Acento__franja',-1.16,0.36,-0.51,-0.49,0.9,1.0)
    box('Acero__borde',-1.15,0.35,-0.5,0.5,1.1,1.18); box('Aceite__superficie',-1.05,0.25,-0.4,0.4,1.1,1.19)
    bunuelos([(x,y,1.24) for x,y in ((-0.8,-0.2),(-0.5,0.15),(-0.2,-0.1),(0.05,0.2),(-0.65,0.25))])
    # banda transportadora inclinada que saca los buñuelos
    a=math.radians(-14); M=Matrix.Translation((0.85,0,1.03))@Matrix.Rotation(a,4,'Y')@Matrix.Diagonal((1.1,0.55,0.06,1))
    add('Banda__cinta',lambda bm: bmesh.ops.create_cube(bm,size=1,matrix=M))
    for y in (-0.3,0.3):
        M=Matrix.Translation((0.85,y,1.08))@Matrix.Rotation(a,4,'Y')@Matrix.Diagonal((1.15,0.04,0.12,1))
        add('Acero__baranda',lambda bm,M=M: bmesh.ops.create_cube(bm,size=1,matrix=M))
    box('Acero__soporte',1.3,1.38,-0.3,0.3,0,0.95)
    for t in (-0.3,0.05,0.35):
        x=0.85+t*math.cos(a); z=1.03-t*math.sin(a)+0.08
        ball('Bunuelo__b',x,0,z+0.02,0.08,2)
    # bandeja de salida
    box('Acero__mesa',1.35,1.95,-0.4,0.4,0.0,0.75); box('Acero__bandeja',1.4,1.9,-0.35,0.35,0.75,0.8)
    bunuelos([(1.5,-0.15,0.86),(1.7,0.1,0.86),(1.8,-0.2,0.86),(1.55,0.18,0.86),(1.65,-0.02,0.94)])
    # tablero de control y luz piloto
    box('Oscuro__tablero',-1.3,-1.15,-0.3,0.3,0.6,1.3); box('Pantalla__pantalla',-1.31,-1.3,-0.2,0.2,1.0,1.2)
    cyl('Oscuro__poste',-1.22,0.4,1.1,1.75,0.03,6); ball('Piloto__luz',-1.22,0.4,1.8,0.08,1)
    box('Acero__chimenea',-0.6,-0.3,0.3,0.5,1.18,1.6)

# ---------- nivel 5: mega freidora dorada ----------
def nivel5():
    cyl('Piedra__base',0,0,0,0.22,1.35,8); cyl('Oro__borde',0,0,0.22,0.3,1.3,8,r2=1.2)
    # insignia al frente
    M=Matrix.Translation((0,-1.28,0.18))@Matrix.Rotation(math.pi/2,4,'X')
    add('Insignia__escudo',lambda bm: bmesh.ops.create_cone(bm,cap_ends=True,segments=5,radius1=0.22,radius2=0.22,depth=0.06,matrix=M))
    M=Matrix.Translation((0,-1.32,0.18))@Matrix.Rotation(math.pi/2,4,'X')
    add('Oro__estrella',lambda bm: bmesh.ops.create_cone(bm,cap_ends=True,segments=5,radius1=0.12,radius2=0.12,depth=0.04,matrix=M))
    # caldero principal
    cyl('Oro__caldero',0,0,0.3,1.25,0.85,16,r2=1.05)
    cyl('Acento__aro',0,0,0.7,0.82,0.98,16)
    cyl('Oro__borde',0,0,1.22,1.32,1.1,16)
    cyl('Aceite__superficie',0,0,1.22,1.3,1.0,16)
    for x,y in ((0.0,-0.95),(0.82,-0.48),(-0.82,-0.48)): cyl('Oro__garra',x,y,0.3,0.55,0.12,6,r2=0.06)
    # buñuelos flotando por encima del aceite
    bunuelos([(0.35,0.2,1.42),(-0.4,0.1,1.42),(0.0,-0.45,1.42),(0.5,-0.35,1.6),(-0.25,-0.2,1.75),(0.1,0.4,1.9),(-0.5,0.45,1.55)],0.12)
    # tanque de aceite lateral con tubo
    cyl('Acento__tanque',1.25,0.55,0.3,1.4,0.32,12)
    cyl('Oro__tapa',1.25,0.55,1.4,1.55,0.32,12,r2=0.15)
    box('Oro__tubo',0.8,1.25,0.48,0.62,1.1,1.2)
    box('Aceite__etiqueta',1.0,1.5,0.21,0.23,0.7,0.95)
    # chimenea con humo
    cyl('Oscuro__chimenea',-0.85,0.6,0.3,2.6,0.16,8)
    cyl('Oro__sombrero',-0.85,0.6,2.6,2.75,0.32,8,r2=0.05)
    for i,(dz,r) in enumerate(((2.95,0.16),(3.2,0.2),(3.5,0.24))): ball('Humo__nube',-0.85+0.12*i,0.6,dz,r,1)

NIVELES = [nivel1,nivel2,nivel3,nivel4,nivel5]

# ---------- materiales ----------
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((v/12.92 if v<=0.04045 else ((v+0.055)/1.055)**2.4) for v in c)+(1,)
MAT={}
for k,h in COL.items():
    m=bpy.data.materials.new(k); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=lin(h); p.inputs['Roughness'].default_value=0.6; m.diffuse_color=lin(h)
    if k in EMITE: p.inputs['Emission Color'].default_value=lin(h); p.inputs['Emission Strength'].default_value=EMITE[k]
    if k in ('Acero','Aluminio','Oro'): p.inputs['Metallic'].default_value=0.75; p.inputs['Roughness'].default_value=0.35
    if k=='Aceite': p.inputs['Roughness'].default_value=0.15
    MAT[k]=m

# ---------- construir cada nivel ----------
roots=[]; resumen=[]
for i,fn in enumerate(NIVELES,1):
    B.clear(); fn()
    root=bpy.data.objects.new(f'Freidora_N{i}',None); sc.collection.objects.link(root)
    tri=0
    for n,bm in B.items():
        bmesh.ops.scale(bm,vec=(S,S,S),verts=bm.verts)
        bmesh.ops.triangulate(bm,faces=bm.faces)
        co=[v.co for v in bm.verts]
        c=Vector([(min(p[j] for p in co)+max(p[j] for p in co))/2 for j in range(3)])
        bmesh.ops.translate(bm,vec=-c,verts=bm.verts)
        me=bpy.data.meshes.new(n); bm.to_mesh(me); tri+=len(me.polygons); bm.free()
        me.materials.append(MAT[n.split('__')[0]])
        o=bpy.data.objects.new(n,me); o.location=c; o.parent=root; sc.collection.objects.link(o)
    # centrar el nivel en X/Y (la base queda en z=0)
    pts=[o.matrix_world@Vector(v) for o in root.children for v in o.bound_box]
    cx=(min(p.x for p in pts)+max(p.x for p in pts))/2; cy=(min(p.y for p in pts)+max(p.y for p in pts))/2
    for o in root.children: o.location.x-=cx; o.location.y-=cy
    roots.append(root); resumen.append((i,tri))
    # exportar este nivel solo, centrado en el origen
    for o in sc.objects: o.select_set(False)
    root.select_set(True)
    for o in root.children: o.select_set(True)
    if i not in (1, 2, 3):  # Los niveles 1 a 3 ahora salen de tools/disenio/
        bpy.ops.export_scene.fbx(filepath=str(DIR_EXPORT/f'freidora_n{i}.fbx'),use_selection=True,
            object_types={'EMPTY','MESH'},axis_forward='-Z',axis_up='Y')
for i,t in resumen: print(f'NIVEL {i} TRIS {t}')

# ---------- fila para el render ----------
X=[-15.5,-9.5,-2.5,5.5,15.0]
for r,x in zip(roots,X): r.location.x=x
for i,x in enumerate(X,1):
    t=bpy.data.curves.new(f'txt{i}','FONT'); t.body=f'Nivel {i}'; t.align_x='CENTER'; t.size=1.1
    o=bpy.data.objects.new(f'Etiqueta_N{i}',t); o.location=(x,-5.2,0.02); sc.collection.objects.link(o)
    o.data.materials.append(MAT['Oscuro'])
piso=bpy.data.meshes.new('piso'); bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=1,y_segments=1,size=60); bm.to_mesh(piso)
pm=bpy.data.materials.new('PisoRender'); pm.use_nodes=True; pm.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=lin('F3E3C2')
piso.materials.append(pm); sc.collection.objects.link(bpy.data.objects.new('Piso_render',piso))

w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']; bg.inputs['Color'].default_value=(0.75,0.82,0.95,1); bg.inputs['Strength'].default_value=0.8
sun=bpy.data.lights.new('sol','SUN'); sun.energy=3.0; sun.angle=0.15
so=bpy.data.objects.new('sol',sun); so.rotation_euler=(math.radians(50),0,math.radians(25)); sc.collection.objects.link(so)
cd=bpy.data.cameras.new('cam'); cd.lens=35; cam=bpy.data.objects.new('cam',cd); sc.collection.objects.link(cam)
cam.location=Vector((0,-40,14)); cam.rotation_euler=(Vector((0,0,2.6))-cam.location).to_track_quat('-Z','Y').to_euler()
sc.camera=cam
bpy.ops.wm.save_as_mainfile(filepath=str(DIR_BLENDER/'freidoras.blend'))
if RENDER:
    sc.render.engine='CYCLES'; sc.cycles.samples=16; sc.cycles.use_denoising=True
    sc.view_settings.view_transform='Standard'
    sc.render.resolution_x,sc.render.resolution_y=1600,700
    sc.render.filepath=str(DIR_RENDERS/'freidoras_niveles.png'); bpy.ops.render.render(write_still=True)
