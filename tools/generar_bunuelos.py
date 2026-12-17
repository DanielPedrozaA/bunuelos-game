"""Genera la pila de buñuelos, guarda el .blend y hace un render.

Uso (desde cualquier carpeta; los dos argumentos son opcionales):
    blender -b -P tools/generar_bunuelos.py -- [porcentaje_resolucion] [samples]
    python tools/generar_bunuelos.py [porcentaje_resolucion] [samples]   # con el módulo bpy
Por defecto: porcentaje_resolucion=100, samples=48.

Salidas, relativas a la raíz del repo:
    art/blender/bunuelos.blend
    art/renders/render.png
"""
import bpy, bmesh, math, random, sys
from pathlib import Path
from mathutils import Vector, noise, Matrix

RAIZ = Path(__file__).resolve().parents[1]  # tools/ está un nivel bajo la raíz
DIR_BLENDER = RAIZ / 'art' / 'blender'
DIR_RENDERS = RAIZ / 'art' / 'renders'
for d in (DIR_BLENDER, DIR_RENDERS):
    d.mkdir(parents=True, exist_ok=True)

# Con "blender ... -- a b" los argumentos del script van después de "--";
# con el módulo bpy en Python van directo en sys.argv[1:].
ARGS = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]
PORCENTAJE = int(ARGS[0]) if len(ARGS) > 0 else 100
SAMPLES = int(ARGS[1]) if len(ARGS) > 1 else 48

random.seed(7)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

def lin(h):
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((x/12.92 if x<=0.04045 else ((x+0.055)/1.055)**2.4) for x in c)+(1,)

def material(name, stops, noise_scale, bump, rough, speck=None, sss=0.0):
    m=bpy.data.materials.new(name); m.use_nodes=True
    nt=m.node_tree; N=nt.nodes; L=nt.links
    bsdf=N['Principled BSDF']
    tc=N.new('ShaderNodeTexCoord')
    def tex(s,d=8,r=0.6):
        t=N.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value=s
        t.inputs['Detail'].default_value=d; t.inputs['Roughness'].default_value=r
        L.new(tc.outputs['Object'],t.inputs['Vector']); return t
    def ramp(src, pts):
        r=N.new('ShaderNodeValToRGB'); e=r.color_ramp.elements
        e[0].position,e[0].color=pts[0]; e[1].position,e[1].color=pts[-1]
        for p,c in pts[1:-1]:
            x=e.new(p); x.color=c
        L.new(src,r.inputs['Fac']); return r
    big=tex(noise_scale)
    col=ramp(big.outputs['Fac'],stops).outputs['Color']
    def mix(a,color,fac):
        x=N.new('ShaderNodeMix'); x.data_type='RGBA'
        L.new(fac,x.inputs[0]); L.new(a,x.inputs[6]); x.inputs[7].default_value=color
        return x.outputs[2]
    if speck:
        fine=tex(22,3)
        col=mix(col,lin('D98A3C'),ramp(fine.outputs['Fac'],[(0.55,(0,0,0,1)),(0.72,(.6,.6,.6,1))]).outputs['Color'])
        dots=tex(9,2,0.4)
        col=mix(col,speck,ramp(dots.outputs['Fac'],[(0.69,(0,0,0,1)),(0.74,(1,1,1,1))]).outputs['Color'])
    L.new(col,bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value=rough
    if sss:
        bsdf.inputs['Subsurface Weight'].default_value=sss
        bsdf.inputs['Subsurface Scale'].default_value=0.08
    b1=N.new('ShaderNodeBump'); b1.inputs['Strength'].default_value=bump; b1.inputs['Distance'].default_value=0.03
    L.new(tex(28,4).outputs['Fac'],b1.inputs['Height'])
    L.new(b1.outputs['Normal'],bsdf.inputs['Normal'])
    return m

crust=material('Corteza',[(0.32,lin('9A4A14')),(0.50,lin('BC6420')),(0.68,lin('D07C2C'))],2.2,0.75,0.58,speck=lin('4A2008'),sss=0.05)
crumb=material('Miga',[(0.35,lin('EFCB72')),(0.55,lin('F8E3A0')),(0.7,lin('FFF0C4'))],6,1.0,0.7,sss=0.3)

def obj(name,bm,mats,loc):
    me=bpy.data.meshes.new(name); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth=True
    for m in mats: me.materials.append(m)
    o=bpy.data.objects.new(name,me); sc.collection.objects.link(o); o.location=loc
    return o

def lumpy(v, seed, amp):
    d=v.normalized(); off=Vector((seed*3.1,seed*1.7,seed*5.3))
    return 1+amp*noise.noise(d*1.6+off)+amp*0.25*noise.noise(d*7+off)+0.004*noise.noise(d*22+off)

def whole(name,loc,r,seed):
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=6,radius=1)
    for v in bm.verts: v.co*=r*lumpy(v.co,seed,0.035)
    o=obj(name,bm,[crust],loc)
    o.rotation_euler=[random.uniform(0,6.3) for _ in range(3)]
    return o

def half(name,loc,r,seed,axis,hollow):
    """Medio buñuelo: la cara cortada mira hacia 'axis'."""
    bm=bmesh.new(); bmesh.ops.create_icosphere(bm,subdivisions=6,radius=1)
    bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,0),plane_no=(0,0,1),clear_outer=True)
    rim=[e for e in bm.edges if e.is_boundary]
    for v in bm.verts: v.co*=r*lumpy(v.co,seed,0.05)
    # cara cortada en anillos concentricos
    prev=rim; n=36
    for i in range(1,n+1):
        res=bmesh.ops.extrude_edge_only(bm,edges=prev)
        vs=[g for g in res['geom'] if isinstance(g,bmesh.types.BMVert)]
        prev=[g for g in res['geom'] if isinstance(g,bmesh.types.BMEdge)]
        k=(n+1-i)/(n+1-i+1)
        t=i/(n+1)
        for v in vs:
            p=Vector((v.co.x*k,v.co.y*k,0))
            depth = -r*0.55*min(1,(t/0.75))**0.8*(1 if t>0.14 else t/0.14*0.4) if hollow and t>0.08 else 0
            jag=noise.noise(p*7/r+Vector((seed,0,0)))*0.07*r+noise.noise(p*19/r)*0.03*r
            v.co=Vector((p.x,p.y,depth+jag*min(1,t*6)))
        for f in {f for e in prev for f in e.link_faces}: f.material_index=1
    bmesh.ops.pointmerge(bm,verts=list({v for e in prev for v in e.verts}),
        merge_co=(0,0,(-r*0.55 if hollow else 0)))
    bmesh.ops.recalc_face_normals(bm,faces=bm.faces)
    o=obj(name,bm,[crust,crumb],loc)
    o.rotation_euler=Vector(axis).normalized().to_track_quat('Z','Y').to_euler()
    return o

# pila (x derecha, y fondo, z arriba)
whole('Bunuelo_frente',(0.0,0.0,1.95),1.08,1)
whole('Bunuelo_abajo',(0.0,-1.15,0.60),1.02,2)
whole('Bunuelo_derecha',(1.05,0.25,0.72),0.98,3)
whole('Bunuelo_izq',(-1.15,0.1,0.70),1.00,4)
whole('Bunuelo_der_atras',(1.75,1.35,1.05),0.98,5)
whole('Bunuelo_izq_atras',(-1.35,1.55,1.15),0.95,6)
whole('Bunuelo_centro',(0.15,1.3,0.75),0.95,8)
whole('Bunuelo_fondo',(-2.6,2.6,0.9),0.95,9)
half('Partido_miga',(-0.95,3.0,2.75),1.02,11,(0.75,-0.35,0.55),False)
half('Partido_hueco',(1.0,3.2,2.9),1.08,12,(-0.75,-0.55,0.3),True)
whole('Apoyo_1',(-0.9,3.6,1.0),1.0,13); whole('Apoyo_2',(1.1,3.8,1.1),1.0,14)

# servilleta arrugada
bm=bmesh.new(); bmesh.ops.create_grid(bm,x_segments=200,y_segments=200,size=9)
for v in bm.verts:
    d=math.hypot(v.co.x,v.co.y-1)
    edge=max(0,d-3.0)
    v.co.z=-0.38+0.16*noise.noise(v.co*0.9)+0.04*noise.noise(v.co*3.5)+min(edge*0.45,1.3)*(0.7+0.5*noise.noise(v.co*0.55))
paper=material('Servilleta',[(0.3,lin('E9E4DC')),(0.7,lin('F6F3EE'))],3,0.4,0.9)
obj('Servilleta',bm,[paper],(0,0,0))

w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']; bg.inputs['Color'].default_value=(0.92,0.93,0.96,1); bg.inputs['Strength'].default_value=0.8
def area(name,loc,e,size,color):
    l=bpy.data.lights.new(name,'AREA'); l.energy=e; l.size=size; l.color=color
    o=bpy.data.objects.new(name,l); sc.collection.objects.link(o); o.location=loc
    o.rotation_euler=(Vector((0,0.5,1))-Vector(loc)).to_track_quat('-Z','Y').to_euler()
area('Key',(6,-4,7),750,3,(1,0.93,0.82))
area('Fill',(-7,-3,3),140,5,(0.9,0.93,1))
area('Rim',(-2,7,6),350,3,(1,0.96,0.9))

cam=bpy.data.cameras.new('cam'); cam.lens=85
co=bpy.data.objects.new('Camara',cam); sc.collection.objects.link(co); sc.camera=co
co.location=(0.2,-13.2,8.0)
co.rotation_euler=(Vector((0.0,0.6,1.35))-co.location).to_track_quat('-Z','Y').to_euler()
f=bpy.data.objects.new('Foco',None); sc.collection.objects.link(f); f.location=(0,-0.9,2.1)
cam.dof.use_dof=True; cam.dof.focus_object=f; cam.dof.aperture_fstop=0.25

sc.render.engine='CYCLES'
sc.cycles.samples=SAMPLES; sc.cycles.use_denoising=True
sc.render.resolution_x=1000; sc.render.resolution_y=1500
sc.render.resolution_percentage=PORCENTAJE
sc.view_settings.view_transform='Standard'
sc.view_settings.exposure=-0.1
sc.render.filepath=str(DIR_RENDERS/'render.png')
bpy.ops.wm.save_as_mainfile(filepath=str(DIR_BLENDER/'bunuelos.blend'))
bpy.ops.render.render(write_still=True)
