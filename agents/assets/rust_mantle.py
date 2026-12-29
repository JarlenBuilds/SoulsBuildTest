"""blender -b -t 2 -P agents/assets/rust_mantle.py (static costume study, metres, +Y front)."""
import bpy as b, random
from math import sin,cos,pi
from pathlib import Path
from mathutils import Vector
b.ops.wm.read_factory_settings(use_empty=True)
r=random.Random(71)
V=[]; F=[]; C=[]; glow=[]
rust='a04930'; edge='c4794c'; wool='89725a'; mud='493932'; leather='593a2c'; dark='221c1d'; flax='d3ae79'
def vertex(p,col,v=1):
    V.append(p)
    C.append(tuple((x/255)**2.2*v for x in bytes.fromhex(col))+(1,))
def sheet(n,m,point,col,closed=True):
    base=len(V)
    for j in range(m):
        for i in range(n):
            p=point(i/(n if closed else n-1),j/(m-1))
            vertex(p,col,r.uniform(.78,1.14))
            if j and (i or closed):
                a=base+j*n+i; d=base+j*n+(i-1)%n
                F.append((d-n,a-n,a,d))
def loft(col,rows,fold=0,n=24):
    def point(u,t):
        z,x,y,w,h=rows[round(t*(len(rows)-1))]; a=2*pi*u
        q=1+fold*(sin(9*a+3*t)+.55*sin(6*a-4*t)+.36*cos(15*a+t))
        return x+w*sin(a)*q,y-h*cos(a)*q,z+fold*.13*sin(4*a+t*7)
    k=len(V); sheet(n,len(rows),point,col)
    F.extend([tuple(reversed(range(k,k+n))),tuple(range(len(V)-n,len(V)))])
def bead(col,x,y,z,w,h,l,n=12,tilt=0):
    start=len(F)
    def point(u,t):
        a=u*2*pi; v=(t-.5)*3.13; dx=w*sin(a)*cos(v)
        return x+dx,y-h*cos(a)*cos(v),z+l*sin(v)+dx*tilt
    sheet(n,9,point,col)
    if col in ['b9faf4','ffd3ab']: glow.extend(range(start,len(F)))
def thread(col,p,q,w):
    p=Vector(p); q=Vector(q); d=(q-p).normalized(); h=d.orthogonal().normalized(); k=d.cross(h)
    sheet(6,2,lambda u,t:p.lerp(q,t)+w*(h*cos(2*pi*u)+k*sin(2*pi*u)),col)
for s in [-1,1]:
    x=s*.116
    loft(mud,[(z,s*a,y,w,h) for z,a,y,w,h in [(.18,.116,0,.048,.055),(.4,.12,-.016,.068,.078),(.48,.12,.02,.064,.073),(.51,.119,.022,.078,.085),(.54,.119,.02,.069,.076),(.61,.115,.01,.082,.09),(.78,.094,0,.095,.105),(.94,.078,0,.092,.105)]],.046)
    for i in range(7):
        z=.195+i*.032; w=.061+.008*sin(i*.65)
        loft(['705748','826951','665043'][i%3],[(z,x,-.01,w,.084),(z+.043,x,-.01,w+.004,.086)],.052)
    for z,w,h,col in [(0,.072,.146,dark),(.032,.069,.143,leather)]:
        loft(col,[(z,x,.061,w,h),(z+.024,x,.061,w,h),(z+.045,x,.06,w*.91,h*.95)])
    loft(leather,[(.066,x,.06,.067,.136),(.093,x,.053,.065,.129),(.14,x,.008,.059,.078),(.19,x,0,.066,.075),(.226,x,0,.07,.086)],.035)
    loft(mud,[(z,s*a,y,w,h) for z,a,y,w,h in [(.865,.313,.05,.04,.046),(1.03,.3,.022,.059,.062),(1.112,.28,0,.058,.06),(1.135,.28,0,.075,.076),(1.18,.27,0,.069,.074),(1.325,.222,0,.086,.095),(1.416,.19,0,.069,.079)]],.06)
    for i in range(5):
        z=.886+.036*i; w=.049+i*.004
        loft(['957b60','b0926d','80634d'][i%3],[(z,s*(.316-i*.006),.05-i*.009,w,w),(z+.045,s*(.31-i*.006),.042-i*.009,w+.005,w+.006)],.048)
    bead(leather,.319*s,.055,.834,.039,.054,.073)
    for i in range(4): bead(mud,.313*s,.014+i*.026,.78,.026,.015,.044-.003*abs(i-2))
    bead(leather,.294*s,.098,.819,.019,.022,.047)
loft(wool,[(z,0,0,w,h) for z,w,h in [(.702,.239,.157),(.82,.212,.142),(.97,.174,.121),(1.036,.169,.114),(1.076,.188,.127),(1.105,.17,.117),(1.3,.222,.139),(1.395,.241,.112),(1.46,.083,.08)]],.065,64)
loft(leather,[(.97,0,0,.192,.138),(1.046,0,0,.186,.134)],.027,48)
for z in [.977,1.04]: thread('95704f',(-.043,.143,z),(.043,.143,z),.006)
for x in [-.043,.043]: thread('95704f',(x,.143,.977),(x,.143,1.04),.006)
bead(leather,-.161,.101,.938,.068,.052,.082); bead('744732',-.161,.126,.968,.069,.041,.044); bead(flax,-.16,.166,.954,.009,.006,.009)
# Blanket: short at the chest, long over one arm and across the back.
rag=[r.random()**4*.087 for i in range(144)]
def mantle(u,t):
    a=u*2*pi; f=cos(a); x=sin(a); z=.975-.275*f-.26*x+.037*sin(5*a)+rag[round(u*144)%144]
    pleat=.019*sin(12*a+t*3)+.009*sin(21*a-t*4)+.013*sin(7*a+5*t)
    w=.104+.222*min(1,t*4)**.62+.06*t+pleat
    h=.106+.063*min(1,t*4)+.098*t+pleat
    return w*x,-h*f-.052*t*t,1.51+(z-1.51)*t**1.46+.011*sin(8*a+t*4)
sheet(144,32,lambda u,t:mantle(u,1-t),rust)
for i in range(144):
    p=mantle(i/144,1); thread(edge if i%4==0 else '773525',p,(p[0]+.006,p[1],p[2]-r.uniform(.008,.056)),.0018)
# Darned patch follows the actual blanket grid.
def patch(i,j):
    x,y,z=mantle(i/144,j/31); return x*1.022,y*1.03,z
sheet(11,6,lambda u,t:patch(4+u*10,21+t*5),'724337',False)
for i in range(4,15):
    for j in [21,26]: thread(flax,patch(i,j-.22),patch(i+.24,j+.23),.0016)
# Hollow hood opening, rolled lip and black inner lining.
def hood(u,t):
    a=2*pi*u; y,w,h,z=[(-.182,.016,.024,1.617),(-.128,.107,.121,1.637),(-.045,.144,.165,1.636),(.055,.141,.161,1.64),(.135,.125,.136,1.633),(.159,.109,.115,1.621),(.15,.095,.103,1.62),(.083,.087,.098,1.62)][round(t*7)]
    q=1+.058*sin(7*a+t*3)+.045*sin(4*a-t*3)
    return w*sin(a)*q,y+.026*t*cos(a)+.009*sin(3*a),z+h*cos(a)*q
sheet(64,8,hood,rust)
for i in range(64): thread(edge,hood(i/64,5/7),hood((i+.62)/64,5/7),.002)
bead('180f11',0,.069,1.608,.111,.064,.132,32)
for s,col in [(-1,'b9faf4'),(1,'ffd3ab')]:
    bead(col,.033*s,.132,1.624,.016,.005,.0055,16,.17*s)
    bead('352023',.034*s,.126,1.642,.032,.009,.008,16,.22*s)
for i in range(4):
    z=1.409+.036*i; w=.222-.022*i
    loft(['6d2c20','923a26','b45131','843522'][i],[(z,0,.01,w,.18),(z+.022,0,.01,w+.008,.191),(z+.051,0,.01,w-.009,.172)],.054,64)
mesh=b.data.meshes.new('Blanket and travel clothes'); mesh.from_pydata(V,[],F); mesh.update()
obj=b.data.objects.new('Rust Mantle',mesh); b.context.collection.objects.link(obj)
attr=mesh.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
for c,val in zip(attr.data,C): c.color=val
for name in ['Worn cloth','Rylm mark']:
    mat=b.data.materials.new(name); mat.use_nodes=True; nodes=mat.node_tree.nodes; shader=nodes.get('Principled BSDF'); shader.inputs['Roughness'].default_value=.89
    if name=='Rylm mark': shader.inputs['Emission Color'].default_value=(.29,.27,.31,1)
    obj.data.materials.append(mat)
for p in mesh.polygons: p.use_smooth=True
for i in glow: mesh.polygons[i].material_index=1
print('Triangles',sum(len(f)-2 for f in F))
b.ops.export_scene.gltf(filepath=str(Path(__file__).with_suffix('.glb')),export_vertex_color='ACTIVE',export_yup=True)
