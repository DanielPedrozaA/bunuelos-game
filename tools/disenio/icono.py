import bpy, sys, math
from mathutils import Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
exec(open(sys.argv[1]).read())
out=sys.argv[2]; sc=bpy.context.scene; sc.frame_set(20)
col=bpy.data.collections[sys.argv[3] if len(sys.argv)>3 else 'Freidora_N1']
for o in col.objects:
    n=o.name
    if n.startswith('FXVapor') or 'plato' in n or 'letrero' in n or n.split('__')[0] in ('Letrero','LetreroBorde','Tela') or n in ('Madera__mesita','Madera__palo'): o.hide_render=True
sc.render.engine='CYCLES'; sc.cycles.samples=64; sc.cycles.use_denoising=True
sc.render.resolution_x=sc.render.resolution_y=1024; sc.render.film_transparent=True
sc.view_settings.view_transform='Standard'; sc.view_settings.look='None'
w=bpy.data.worlds.new('W'); sc.world=w; w.use_nodes=True
w.node_tree.nodes['Background'].inputs[0].default_value=(1,0.97,0.9,1); w.node_tree.nodes['Background'].inputs[1].default_value=1.1
sun=bpy.data.lights.new('sol','SUN'); sun.energy=2.6; sun.angle=0.3
so=bpy.data.objects.new('sol',sun); so.rotation_euler=(math.radians(40),0,math.radians(-30)); sc.collection.objects.link(so)
pts=[o.matrix_world@Vector(c) for o in col.objects if not o.hide_render for c in o.bound_box]
mn=Vector([min(p[i] for p in pts) for i in range(3)]); mx=Vector([max(p[i] for p in pts) for i in range(3)])
ctr=(mn+mx)/2
c=bpy.data.cameras.new('c'); c.type='ORTHO'; o=bpy.data.objects.new('c',c); sc.collection.objects.link(o)
d=Vector((0.45,-1,0.62)).normalized(); o.location=ctr+d*10
o.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); sc.camera=o
bpy.context.view_layer.update()
# fit ortho scale
import bpy_extras
cam_inv=o.matrix_world.inverted()
xs=[(cam_inv@p) for p in pts]; span=max(max(v.x for v in xs)-min(v.x for v in xs), max(v.y for v in xs)-min(v.y for v in xs))
c.ortho_scale=span*1.12
cx=(max(v.x for v in xs)+min(v.x for v in xs))/2; cy=(max(v.y for v in xs)+min(v.y for v in xs))/2
o.location=o.matrix_world@Vector((cx,cy,0))
sc.render.filepath=out; bpy.ops.render.render(write_still=True)
