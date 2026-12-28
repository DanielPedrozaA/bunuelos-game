"""Genera el negocio de buñuelos: exporta el FBX, guarda el .blend y hace tres renders.

Versión 2 ("Juguete de panadería"): panadería de barrio colombiana, crema, amarillo,
rojo panadería y madera tostada. Salón al frente y cocina grande al fondo, separados
por un muro con ventana de pase y dos puertas a los lados del mostrador.

Uso (desde cualquier carpeta):
    blender -b -P tools/generar_negocio.py

Salidas, relativas a la raíz del repo:
    art/export/negocio.fbx
    art/blender/negocio.blend
    art/renders/exterior.png, art/renders/interior.png, art/renders/cocina.png

Los colores y materiales de cada grupo (lo que va antes de "__") los pone el juego en
src/server/Negocio/CopiasNegocio.legacy.luau (COLORES, MATERIALES): si cambias un grupo
o su color aquí, cámbialo allá. Las huellas de los muebles que estorban al colocar
freidoras están en src/server/Negocio/ColisionFreidora.luau (MUEBLES): si mueves un
mueble, actualiza esa lista.
"""
import bpy, bmesh, math, random
from pathlib import Path
from mathutils import Vector, Matrix

RAIZ = Path(__file__).resolve().parents[1]  # tools/ está un nivel bajo la raíz
DIR_BLENDER = RAIZ / 'art' / 'blender'
DIR_EXPORT = RAIZ / 'art' / 'export'
DIR_RENDERS = RAIZ / 'art' / 'renders'
for d in (DIR_BLENDER, DIR_EXPORT, DIR_RENDERS):
    d.mkdir(parents=True, exist_ok=True)

random.seed(3)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
S=3.0  # studs por metro

# Paleta limitada: crema, amarillo cálido, rojo panadería y madera tostada.
COL={'Pared':'F6E7C8','Zocalo':'B8372B','Acento':'C4252C','Oscuro':'3A2E28','Madera':'9A6234','Mesa':'6A3F22',
'Amarillo':'F2B632','Piso':'EAD9B2','Baldosa':'E5AE45','BaldosaB':'E3C27A','Piedra':'8B867D','Verde':'5E8C35',
'Seto':'7FA33B','Metal':'B9BDC1','Vidrio':'BFE3EA','Letrero':'C4252C','Insignia':'F2B632','Techo':'E8DCC0',
'Lampara':'FFF1C9','Pantalla':'F4E7A8','Bunuelo':'C9711F','Pan':'E0A653','Bandeja':'CDD0D3','Anden':'B0705A',
'Toldo':'B8372B','ToldoCrema':'F6E7C8','Harina':'F1E6CF','Foto':'D8BE8C','Retrato':'6B4A2F'}

B={}
def bm_of(n):
    if n not in B: B[n]=bmesh.new()
    return B[n]
def add(n,fn):
    bm=bm_of(n); r=fn(bm); return r['verts']
def box(n,x0,x1,y0,y1,z0,z1,rz=0):
    c=Vector(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2))
    M=Matrix.Translation(c)@Matrix.Rotation(rz,4,'Z')@Matrix.Diagonal((x1-x0,y1-y0,z1-z0,1))
    add(n,lambda bm: bmesh.ops.create_cube(bm,size=1,matrix=M))
def slab(n,x0,x1,y0,y1,z0,z1,tilt):
    """Caja inclinada alrededor de X (toldos): con tilt > 0 el borde de y menor queda más bajo."""
    c=Vector(((x0+x1)/2,(y0+y1)/2,(z0+z1)/2))
    M=Matrix.Translation(c)@Matrix.Rotation(tilt,4,'X')@Matrix.Diagonal((x1-x0,y1-y0,z1-z0,1))
    add(n,lambda bm: bmesh.ops.create_cube(bm,size=1,matrix=M))
def quad(n,x0,x1,y0,y1,z):
    """Un solo rectángulo mirando hacia arriba (baldosas: 2 triángulos cada una)."""
    bm=bm_of(n)
    bm.faces.new([bm.verts.new(p) for p in ((x0,y0,z),(x1,y0,z),(x1,y1,z),(x0,y1,z))])
def cyl(n,x,y,z0,z1,r,seg=16,r2=None,axis=None):
    M=Matrix.Translation((x,y,(z0+z1)/2))
    if axis=='Y': M=Matrix.Translation((x,y,z0))@Matrix.Rotation(math.pi/2,4,'X'); z1=z0+z1
    if axis=='X': M=Matrix.Translation((x,y,z0))@Matrix.Rotation(math.pi/2,4,'Y'); z1=z0+z1
    d=z1-z0
    add(n,lambda bm: bmesh.ops.create_cone(bm,cap_ends=True,segments=seg,radius1=r,radius2=r if r2 is None else r2,depth=d,matrix=M))
def ball(n,x,y,z,r,sub=2,sz=1):
    M=Matrix.Translation((x,y,z))@Matrix.Diagonal((1,1,sz,1))
    add(n,lambda bm: bmesh.ops.create_icosphere(bm,subdivisions=sub,radius=r,matrix=M))

# ---------- base ----------
# W x D metros (x 3 studs). Salón al frente (y 0 a DIV), cocina al fondo (DIV a D).
W,D=16.0,18.0; F=0.75; H=4.6; T=0.25
DIV=9.4          # y del muro que separa salón y cocina
ZC=F+1.1         # altura del zócalo pintado (abajo rojo, arriba crema)
box('Piso__base',0,W,0,D,0,F)

def wall(name,axis,pos,a,b,openings):
    """Muro con vanos [(ini,fin,z_bajo,z_alto)] (en orden), cada tramo es una caja aparte.
    Abajo va el zócalo (grupo Zocalo, rojo) y arriba la pared (grupo Pared, crema)."""
    k=[0]
    def put(g,u0,u1,z0,z1):
        k[0]+=1; n=f'{g}__{name}{k[0]}'
        if axis=='X': box(n,u0,u1,pos,pos+T,z0,z1)
        else: box(n,pos,pos+T,u0,u1,z0,z1)
    def seg(u0,u1,z0,z1):
        if u1-u0<0.01 or z1-z0<0.01: return
        if z1<=ZC: put('Zocalo',u0,u1,z0,z1)
        elif z0>=ZC: put('Pared',u0,u1,z0,z1)
        else:
            put('Zocalo',u0,u1,z0,ZC); put('Pared',u0,u1,ZC,z1)
    u=a
    for o0,o1,zb,zt in openings:
        seg(u,o0,F,H); seg(o0,o1,F,zb); seg(o0,o1,zt,H); u=o1
    seg(u,b,F,H)
def window(axis,pos,u0,u1,z0,z1,glass=True):
    def b(n,a,c,d0,d1,za,zb):
        if axis=='X': box(n,a,c,pos+d0,pos+d1,za,zb)
        else: box(n,pos+d0,pos+d1,a,c,za,zb)
    if glass: b('Vidrio__v%s%d_%d_%d'%(axis,int(pos*10),int(u0*10),int(z0*10)),u0,u1,0.10,0.14,z0,z1)
    n=max(1,round((u1-u0)/1.2))
    for i in range(n+1):
        u=u0+(u1-u0)*i/n; b('Madera__marcos',u-0.04,u+0.04,0.05,0.19,z0,z1)
    for z in (z0,z1,z1-0.45): b('Madera__marcos',u0,u1,0.05,0.19,z-0.04,z+0.04)

front=[(1.0,3.3,F,3.2),(4.6,7.9,F+0.55,3.2),(11.8,14.4,F+0.55,3.2)]
wall('frente','X',0,0,W,front)
window('X',0,1.0,3.3,2.75,3.2)  # puerta libre: solo vidrio arriba (el paso mide 2,3 m = 7 studs)
box('Madera__marcopuerta',1.0,3.3,0.05,0.19,3.14,3.22)
for o in front[1:]:
    window('X',0,o[0],o[1],o[2],o[3])
    box('Metal__franja',o[0],o[1],0.07,0.10,F+1.0,F+1.25)
# lado derecho: entrada, ventana y ventana de la cocina
side=[(1.4,4.4,F,3.4),(6.2,8.8,F+0.5,3.4),(11.5,14.0,F+0.9,3.4)]
wall('derecha','Y',W-T,T,D,side)
window('Y',W-T,6.2,8.8,F+0.5,3.4)
window('Y',W-T,1.4,4.4,2.85,3.4)  # puerta libre: solo vidrio arriba (3 m = 9 studs)
window('Y',W-T,11.5,14.0,F+0.9,3.4)
box('Madera__marcoentrada',W-T+0.05,W-T+0.19,1.4,4.4,3.0,3.08)
# fondo: ventana sobre la mesa de trabajo
wall('fondo','X',D-T,0,W-T,[(4.4,6.6,F+1.35,3.4)])
window('X',D-T,4.4,6.6,F+1.35,3.4)
# lado izquierdo: puerta, y ventana de la cocina
wall('izquierda','Y',0,T,D-T,[(1.0,2.6,F,3.1),(11.5,14.0,F+0.9,3.2)])
window('Y',0,1.0,2.6,F,3.1)
window('Y',0,11.5,14.0,F+0.9,3.2)
for x in (3.9,8.6,11.0): box('Pared__pilastra%d'%int(x),x,x+0.35,-0.12,0,F,H)

# muro entre salón y cocina: dos puertas a los lados del mostrador y una ventana de pase
div=[(0.5,2.5,F,F+2.5),(3.0,13.0,F+1.1,F+2.3),(13.5,15.5,F,F+2.5)]
wall('division','X',DIV,T,W-T,div)
box('Madera__marcopase',3.0,13.0,DIV-0.10,DIV+T+0.10,F+1.04,F+1.12)       # repisa de pase
box('Madera__marcopase',3.0,13.0,DIV-0.06,DIV+T+0.06,F+2.30,F+2.38)       # dintel
for x0,x1 in ((0.5,2.5),(13.5,15.5)): box('Madera__marcopase',x0,x1,DIV-0.06,DIV+T+0.06,F+2.5,F+2.58)

# techo (ocultable), cornisa y moldura de madera arriba de las paredes
box('Techo__losa',-0.05,W+0.05,-0.05,D+0.05,H,H+0.2)
box('Techo__antepecho_f',0,W,0,0.2,H+0.2,H+0.6); box('Techo__antepecho_d',W-0.2,W,0.2,D,H+0.2,H+0.6)
box('Techo__antepecho_i',0,0.2,0.2,D,H+0.2,H+0.6); box('Techo__antepecho_b',0.2,W-0.2,D-0.2,D,H+0.2,H+0.6)
box('Madera__moldura',T,W-T,T,T+0.09,H-0.14,H); box('Madera__moldura',T,W-T,D-T-0.09,D-T,H-0.14,H)
box('Madera__moldura',T,T+0.09,T,D-T,H-0.14,H); box('Madera__moldura',W-T-0.09,W-T,T,D-T,H-0.14,H)

# ---------- letreros en blanco ----------
def badge_front(x,z):
    box('Insignia__f%d'%int(x),x,x+1.1,-0.30,-0.12,z,z+1.05)
    cyl('Pared__logo_vacio',x+0.55,-0.30,z+0.52,0.04,0.40,24,axis='Y')
box('Letrero__frente',7.2,13.4,-0.28,-0.12,4.0,5.05)
badge_front(6.1,4.0); badge_front(13.4,4.0)
box('Letrero__entrada',W+0.12,W+0.28,1.7,5.9,3.65,4.6)
for y in (0.6,5.9):
    box('Insignia__e%d'%int(y),W+0.12,W+0.30,y,y+1.1,3.6,4.65)
    cyl('Pared__logo_vacio',W+0.30,y+0.55,4.12,0.04,0.40,24,axis='X')
box('Letrero__chico',1.0,3.2,-0.20,-0.02,3.55,4.0)

# ---------- toldo rayado de la fachada ----------
def toldo(x0,x1,ancho,y0,y1,z0,z1,tilt,g1,g2):
    n=max(1,round((x1-x0)/ancho)); w=(x1-x0)/n
    for i in range(n):
        slab(g1 if i%2==0 else g2,x0+i*w,x0+(i+1)*w,y0,y1,z0,z1,tilt)
toldo(4.2,14.8,0.7,-1.0,0.0,3.30,3.37,0.36,'Toldo__fachada','ToldoCrema__fachada')
n=15; w=10.6/n
for i in range(n):  # faldón del toldo, mismas rayas
    box('Toldo__fachada' if i%2==0 else 'ToldoCrema__fachada',4.2+i*w,4.2+(i+1)*w,-1.04,-0.97,2.80,3.05)

# ---------- escaleras ----------
def stairs(n,axis,edge,u0,u1):
    for i in range(4):
        h=F*(4-i)/4; a=i*0.36
        if axis=='X': box(f'Piedra__{n}{i}',edge+a,edge+a+0.36,u0,u1,0,h)
        else: box(f'Piedra__{n}{i}',u0,u1,edge-a-0.36,edge-a,0,h)
stairs('escder','X',W,0.6,5.4)
stairs('escfre','Y',0,0.6,3.6)
# baranda
for i in range(5):
    x=W+i*0.36; z=F-i*F/4
    cyl('Madera__baranda',x,5.3,max(z,0),max(z,0)+0.9,0.045,6)
L=math.hypot(1.44,F)
add('Madera__baranda',lambda bm: bmesh.ops.create_cube(bm,size=1,matrix=Matrix.Translation((W+0.72,5.3,F/2+0.9))@Matrix.Rotation(math.atan2(F,1.44),4,'Y')@Matrix.Diagonal((L,0.08,0.08,1))))

# ---------- jardinera frontal ----------
box('Piedra__muro',4.0,W,-1.45,-1.2,0,0.6)
box('Piedra__lado',4.0,4.25,-1.2,0,0,0.6); box('Piedra__lado2',W-0.25,W,-1.2,0,0,0.6)
x=4.6
while x<15.5:
    ball('Seto__arbustos',x,-0.7,0.72,0.42+random.random()*0.07,1,0.75); x+=0.62
for x,s in ((4.6,0.45),(9.8,0.75),(14.9,0.4)):
    cyl('Verde__topiarios',x,-0.55,0.6,0.9+s*2,s,10,0.05)
    ball('Verde__topiarios',x,-0.55,0.9+s*0.6,s*0.95,1)
box('Anden__acera',-0.5,W+2,-3.0,-1.45,-0.08,0)

# ---------- piso: baldosas del salón y de la cocina (un rectángulo por baldosa) ----------
zt=F+0.02
t=0.8; nx,ny=19,11
for i in range(nx):
    for j in range(ny):
        if (i+j)%2==0: quad('Baldosa__salon',0.30+i*t,0.30+(i+1)*t,0.30+j*t,0.30+(j+1)*t,zt)
t=1.0
for i in range(15):
    for j in range(7):
        if (i+j)%2==0: quad('BaldosaB__cocina',0.30+i*t,0.30+(i+1)*t,DIV+0.55+j*t,DIV+0.55+(j+1)*t,zt)

# ---------- interior: salón ----------
def table(x,y):
    box('Mesa__tableros',x-0.45,x+0.45,y-0.4,y+0.4,F+0.74,F+0.80)
    cyl('Metal__patas',x,y,F,F+0.74,0.05,6); cyl('Metal__patas',x,y,F,F+0.04,0.28,10)
def chair(n,x,y,face):
    c,s=math.cos(face),math.sin(face)
    def part(lx,ly,sx,sy,z0,z1,m):
        cx,cy=x+lx*c-ly*s,y+lx*s+ly*c
        box(m,cx-sx/2,cx+sx/2,cy-sy/2,cy+sy/2,z0,z1,face)
    part(0,0,0.45,0.45,F+0.43,F+0.49,n)
    for lx in (-0.19,0.19):
        for ly in (-0.19,0.19): part(lx,ly,0.045,0.045,F,F+0.43,n)
    for lx in (-0.19,-0.095,0,0.095,0.19): part(lx,-0.20,0.05,0.04,F+0.49,F+0.86,n)
    part(0,-0.20,0.45,0.05,F+0.86,F+0.94,n)
def armchair(x,y,face):
    c,s=math.cos(face),math.sin(face)
    def part(lx,ly,sx,sy,z0,z1,m='Amarillo__poltronas'):
        cx,cy=x+lx*c-ly*s,y+lx*s+ly*c
        box(m,cx-sx/2,cx+sx/2,cy-sy/2,cy+sy/2,z0,z1,face)
    part(0,0,0.55,0.55,F+0.28,F+0.48); part(0,-0.24,0.55,0.12,F+0.48,F+0.95)
    for lx in (-0.29,0.29): part(lx,0,0.09,0.55,F+0.28,F+0.68)
    for lx in (-0.22,0.22):
        for ly in (-0.22,0.22): part(lx,ly,0.05,0.05,F,F+0.28,'Madera__patas')
def canasta(x,y,z,n_panes=2):
    cyl('Madera__canastas',x,y,z,z+0.14,0.27,8,0.22)
    for k in range(n_panes):
        ball('Pan__panes',x-0.08+k*0.16,y+(0.03 if k else -0.03),z+0.17,0.10,1,0.8)
for x in (2.0,5.6,7.4,12.6):
    table(x,1.5); chair('Acento__sillas',x-0.75,1.5,-math.pi/2); chair('Acento__sillas',x+0.75,1.5,math.pi/2)
for x in (2.4,5.2):
    table(x,3.8); chair('Madera__sillas',x-0.75,3.8,-math.pi/2); chair('Madera__sillas',x+0.75,3.8,math.pi/2)
for x in (9.3,10.2):
    table(x,3.4); armchair(x,2.65,0); armchair(x,4.15,math.pi)
canasta(5.6,1.5,F+0.80); canasta(2.4,3.8,F+0.80)

# mostrador y vitrinas (en la mitad del local; atrás va el pasillo del cajero)
box('Madera__mostrador',2.5,7.0,7.0,7.8,F,F+1.0)
box('Metal__tope',2.45,7.05,6.95,7.85,F+1.0,F+1.06)
box('Oscuro__caja',3.0,3.45,7.2,7.55,F+1.06,F+1.38); box('Oscuro__caja',5.6,6.05,7.2,7.55,F+1.06,F+1.38)
canasta(4.3,7.45,F+1.06,3)
box('Madera__base_vitrina',7.4,13.4,7.0,7.9,F,F+0.55)
for i,z in enumerate((F+0.62,F+1.0,F+1.38)):
    box(f'Bandeja__{i+1}',7.55,13.25,7.1,7.8,z,z+0.04)
box('Vidrio__vitrina',7.4,13.4,6.99,7.02,F+0.55,F+1.75)
box('Metal__tope_vitrina',7.4,13.4,7.0,7.9,F+1.75,F+1.80)
for x in (7.4,9.4,11.4,13.36): box('Metal__marco_vitrina',x,x+0.04,6.98,7.04,F+0.55,F+1.8)
# toldo rayado de adentro, sobre el mostrador y la vitrina
toldo(2.5,13.4,0.545,5.75,7.0,F+2.55,F+2.62,-0.2,'Toldo__mostrador','ToldoCrema__mostrador')
for x in (3.9,7.2,13.6): box('Madera__columnas',x,x+0.18,6.3,6.48,F,F+2.7)
# menús en el muro de la cocina (lado del salón) y retrato del abuelo
for i in range(4):
    x=3.3+i*2.4
    box('Oscuro__menu',x-0.04,x+1.0,DIV-0.06,DIV,F+2.45,F+3.2)
    box('Pantalla__menu',x,x+0.96,DIV-0.09,DIV-0.06,F+2.49,F+3.16)
box('Madera__marco_foto',T,T+0.09,3.5,4.5,F+1.5,F+2.7)
box('Foto__abuelo',T+0.09,T+0.11,3.62,4.38,F+1.62,F+2.58)
ball('Retrato__abuelo',T+0.11,4.0,F+2.12,0.13,1,1.25)
box('Retrato__abuelo',T+0.11,T+0.13,3.72,4.28,F+1.68,F+1.98)
box('Oscuro__tv',0.25,0.32,5.0,6.6,2.7,3.6)

# ---------- cocina (al fondo): el centro queda libre para poner máquinas ----------
P=D-11.0         # lo que se corrió hacia el fondo lo que ya estaba en la pared del fondo
for x in (8.2,9.7):  # hornos
    box('Metal__hornos',x,x+1.3,D-T-0.9,D-T,F,F+2.1)
    box('Oscuro__hornos',x+0.12,x+0.95,D-T-0.93,D-T-0.9,F+0.6,F+1.5)
box('Metal__campana',8.0,11.2,D-T-1.1,D-T,F+2.45,F+2.8)   # campana y chimenea
box('Metal__campana',9.0,10.2,D-T-0.8,D-T-0.2,F+2.8,H)
for x in (11.6,12.5):  # escabiladeros
    for px in (x,x+0.65):
        for py in (9.6+P,10.3+P): box('Metal__racks',px,px+0.04,py,py+0.04,F,F+1.9)
    for k in range(7): box('Metal__racks',x,x+0.69,9.6+P,10.34+P,F+0.25+k*0.25,F+0.27+k*0.25)
for i,x in enumerate((0.45,1.25)):  # neveras
    box('Acento__neveras',x,x+0.75,D-T-0.7,D-T,F,F+2.0)
    box('Vidrio__nevera%d'%i,x+0.08,x+0.67,D-T-0.74,D-T-0.7,F+0.3,F+1.75)
for k in range(4):  # estante de pan
    z=F+0.4+k*0.45; box('Madera__estante',W-T-0.45,W-T,9.0+P,10.6+P,z,z+0.04)
    for y in (9.3+P,9.8+P,10.3+P): ball('Pan__panes',W-T-0.23,y,z+0.16,0.14,1,0.75)
box('Acento__friso',T,W-T,D-T-0.3,D-T,3.95,4.45)
# mesa de trabajo de acero contra la pared del fondo, con canasta y costales de harina
box('Metal__mesa_trabajo',3.6,6.6,D-T-0.85,D-T-0.15,F+0.92,F+1.0)
for px in (3.65,6.45):
    for py in (D-T-0.8,D-T-0.2): box('Metal__mesa_trabajo',px,px+0.06,py,py+0.06,F,F+0.92)
canasta(4.4,D-T-0.5,F+1.0,3); canasta(5.6,D-T-0.5,F+1.0,2)
box('Harina__costales',2.4,2.95,D-T-0.6,D-T-0.05,F,F+0.72)
box('Harina__costales',2.98,3.5,D-T-0.58,D-T-0.05,F,F+0.68)
box('Harina__costales',2.65,3.2,D-T-0.55,D-T-0.08,F+0.72,F+1.38,0.12)
box('Madera__marco_pizarra',13.2,14.8,D-T-0.05,D-T,2.9,4.0)   # tablero de la cocina, en blanco
box('Pared__pizarra',13.3,14.7,D-T-0.07,D-T-0.05,3.0,3.9)
# lámparas amarillas colgantes
def lampara(x,y,largo=0.55):
    cyl('Oscuro__cables',x,y,H-largo,H,0.015,4); cyl('Amarillo__lamparas',x,y,H-largo-0.35,H-largo,0.36,12,0.10)
for x,y in ((2.0,2.0),(6.4,3.2),(13.2,3.0),(4.8,5.6),(8.2,5.6),(11.8,5.6)): lampara(x,y)
for x in (9.0,9.75,10.5): cyl('Oscuro__cables',x,3.4,H-0.6,H,0.012,4); cyl('Amarillo__lamparas',x,3.4,H-1.1,H-0.6,0.2,10,0.07)
for x,y in ((4.0,13.0),(8.0,13.0),(12.0,13.0),(6.0,15.4)): lampara(x,y,0.8)

# plantilla de bunuelo (se clona en Roblox)
ball('Bunuelo__plantilla',8.0,7.45,F+0.77,0.13,3)

# ---------- bordes suaves en lo que más se ve ----------
BISEL=('Madera__mostrador','Mesa__tableros','Madera__base_vitrina','Metal__tope',
       'Toldo__mostrador','ToldoCrema__mostrador','Harina__costales')
for n in BISEL:
    if n in B: bmesh.ops.bevel(B[n],geom=B[n].edges[:],offset=0.03,segments=1,profile=0.5,affect='EDGES')

# ---------- crear objetos ----------
def lin(h):
    c=[int(h[i:i+2],16)/255 for i in (0,2,4)]
    return tuple((v/12.92 if v<=0.04045 else ((v+0.055)/1.055)**2.4) for v in c)+(1,)
MAT={}
for k,h in COL.items():
    m=bpy.data.materials.new(k); m.use_nodes=True; p=m.node_tree.nodes['Principled BSDF']
    p.inputs['Base Color'].default_value=lin(h); p.inputs['Roughness'].default_value=0.6
    m.diffuse_color=lin(h)
    if k=='Vidrio': p.inputs['Alpha'].default_value=0.22; p.inputs['Roughness'].default_value=0.05
    if k in('Lampara','Pantalla'):
        p.inputs['Emission Color'].default_value=lin(h); p.inputs['Emission Strength'].default_value=1.5 if k=='Lampara' else .5
    if k=='Amarillo': p.inputs['Emission Color'].default_value=lin(h); p.inputs['Emission Strength'].default_value=0.15
    if k=='Metal': p.inputs['Metallic'].default_value=0.7; p.inputs['Roughness'].default_value=0.35
    MAT[k]=m
root=bpy.data.objects.new('Negocio',None); sc.collection.objects.link(root)
tris=[]
for n,bm in B.items():
    bmesh.ops.scale(bm,vec=(S,S,S),verts=bm.verts)
    bmesh.ops.triangulate(bm,faces=bm.faces)
    co=[v.co for v in bm.verts]
    c=Vector([(min(p[i] for p in co)+max(p[i] for p in co))/2 for i in range(3)])
    bmesh.ops.translate(bm,vec=-c,verts=bm.verts)
    me=bpy.data.meshes.new(n); bm.to_mesh(me); tris.append((len(me.polygons),n)); bm.free()
    me.materials.append(MAT[n.split('__')[0]])
    o=bpy.data.objects.new(n,me); o.location=c; o.parent=root; sc.collection.objects.link(o)
    for poly in me.polygons: poly.use_smooth=False
print('OBJETOS',len(tris),'TRIS',sum(t for t,_ in tris),'MAX',sorted(tris)[-6:])

bpy.ops.export_scene.fbx(filepath=str(DIR_EXPORT/'negocio.fbx'),object_types={'EMPTY','MESH'},axis_forward='-Z',axis_up='Y')

# ---------- camaras y renders ----------
w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True
bg=w.node_tree.nodes['Background']; bg.inputs['Color'].default_value=(0.62,0.74,0.9,1); bg.inputs['Strength'].default_value=0.8
sun=bpy.data.lights.new('sol','SUN'); sun.energy=3.0; sun.angle=0.1
so=bpy.data.objects.new('sol',sun); so.rotation_euler=(math.radians(50),0,math.radians(35)); sc.collection.objects.link(so)
def cam(n,loc,target,lens):
    c=bpy.data.cameras.new(n); c.lens=lens; o=bpy.data.objects.new(n,c); sc.collection.objects.link(o)
    o.location=Vector(loc)*S; o.rotation_euler=(Vector(target)*S-o.location).to_track_quat('-Z','Y').to_euler(); c.clip_end=2000
    return o
ext=cam('cam_exterior',(38,-27,13),(8.3,7,2.1),50)
inte=cam('cam_interior',(19,-9,29),(8,8,0.6),50)
coc=cam('cam_cocina',(8,26,15),(8,13,0.8),45)
bpy.ops.wm.save_as_mainfile(filepath=str(DIR_BLENDER/'negocio.blend'))
sc.render.engine='CYCLES'; sc.cycles.samples=32; sc.cycles.use_denoising=True
sc.view_settings.view_transform='Standard'; sc.view_settings.exposure=-0.15
sc.render.resolution_x,sc.render.resolution_y=1400,900
sc.camera=ext; sc.render.filepath=str(DIR_RENDERS/'exterior.png'); bpy.ops.render.render(write_still=True)
for o in root.children:
    if o.name.startswith('Techo') or o.name.startswith('Lampara') or o.name.startswith('Oscuro__cables') or '__lamparas' in o.name: o.hide_render=True
sc.camera=inte; sc.render.filepath=str(DIR_RENDERS/'interior.png'); bpy.ops.render.render(write_still=True)
sc.camera=coc; sc.render.filepath=str(DIR_RENDERS/'cocina.png'); bpy.ops.render.render(write_still=True)
