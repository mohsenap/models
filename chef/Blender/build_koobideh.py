"""Blender, metres. Coordinates below are Godot X, Y (height), Z."""
import bpy as b, math, random, pathlib
from math import sin,cos,pi
random.seed(47)
out=pathlib.Path(__file__).parent
if out.name=='Blender': out=out.parent
b.ops.wm.read_factory_settings(use_empty=True)
def mat(name,h,metal=0,rough=.42):
    m=b.data.materials.new(name)
    m.use_nodes=True
    p=m.node_tree.nodes.get('Principled BSDF')
    p.inputs['Base Color'].default_value=tuple((v/255)**2.2 for v in bytes.fromhex(h))+(1,)
    p.inputs['Metallic'].default_value=metal
    p.inputs['Roughness'].default_value=rough
    return m
steel=mat('Satin steel','ccd6df',.64,.26)
dark=mat('Graphite','23343f',.28)
cream=mat('Ivory enamel','f4eddd',.08)
teal=mat('Petrol enamel','157678',.18)
fat=mat('Lamb fat','f7cfad')
meat=mat('Lamb','a93843')
pink=mat('Muscle','cf5654')
gold=mat('Butter','ffdb78')
linen=mat('Muslin','fff7e2',0,.87)
def part(name,p,d,m,kind='box',bev=.003):
    if kind=='box': b.ops.mesh.primitive_cube_add(size=1)
    elif kind=='cyl': b.ops.mesh.primitive_cylinder_add(vertices=32,radius=.5,depth=1)
    else:b.ops.mesh.primitive_uv_sphere_add(segments=16,ring_count=10,radius=.5)
    o=b.context.object
    o.name=name
    o.location=p[0],-p[2],p[1]
    o.scale=d[0],d[2],d[1]
    o.data.materials.append(m)
    b.ops.object.transform_apply(location=False,rotation=False,scale=True)
    if kind=='ball':b.ops.object.shade_smooth()
    elif bev:
        mod=o.modifiers.new('Rolled edge','BEVEL')
        mod.width=bev
        mod.segments=3
        b.ops.object.modifier_apply(modifier=mod.name)
        o.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return o
def front(n,p,r,length,m):
    o=part(n,p,(r,length,r),m,'cyl',.001)
    o.rotation_euler.x=pi/2
def export(key):
    folder=out/'foodmodels'/key
    folder.parent.mkdir(exist_ok=True,parents=True)
    b.ops.object.select_all(action='DESELECT')
    for o in b.context.scene.objects:
        if not o.get('done'):
            o.select_set(True)
            o['done']=True
    b.ops.export_scene.gltf(filepath=str(folder)+'.glb',use_selection=True,export_apply=True,export_format='GLB')
    for o in b.context.selected_objects:o.location.x+=sum(1 for _ in out.glob('foodmodels/*/*.glb'))*.65
part('Rubber base',(0,.009,0),(.19,.018,.235),dark)
part('Motor housing',(0,.083,-.025),(.182,.148,.176),teal,bev=.027)
part('Enamel cap',(0,.148,-.025),(.18,.036,.172),cream,bev=.016)
for i in range(7):part('Vent',(-.091,.055+i*.009,-.047),(.003,.004,.079),dark)
front('Drive',(0,.12,.105),.085,.134,steel)
front('Collar',(0,.12,.163),.10,.021,dark)
front('Die',(0,.12,.176),.085,.009,steel)
for i in range(3):
    for k in range(6*(i+1)):
        a=k*2*pi/(6*(i+1))
        front('Perforation',(.011*(i+1)*cos(a),.12+.011*(i+1)*sin(a),.181),.006,.002,dark)
front('Button',(-.063,.055,.064),.024,.012,gold)
part('Feed tube',(0,.192,.117),(.065,.106,.065),steel,'cyl')
part('Hopper',(0,.245,.097),(.19,.012,.14),steel)
part('Opening',(0,.252,.117),(.054,.002,.054),dark,'cyl')
for s in [-1,1]:
    part('Rim',(s*.092,.255,.097),(.006,.018,.14),steel)
    part('Rim',(0,.255,.097+s*.067),(.18,.018,.006),steel)
export('Tools/MeatGrinder')
part('Foot',(0,.006,0),(.111,.012,.087),teal)
part('Grater',(0,.088,0),(.105,.16,.08),steel)
for s in [-1,1]:part('Grip support',(s*.04,.18,0),(.009,.034,.02),steel)
part('Grip',(0,.196,0),(.097,.019,.027),teal,bev=.008)
for i in range(9):
    for j in range(6):
        x=(j-2.5)*.015
        y=.022+i*.016
        part('Tooth',(x,y,.04),(.012,.009,.007),steel,'ball')
        part('Slot',(x,y-.001,.043),(.009,.005,.002),dark,'ball')
export('Tools/BoxGrater')
part('Cloth',(0,.003,0),(.238,.005,.224),linen)
for i in [-1,1]:
    for j in range(2):part('Woven stripe',(i*(.099+j*.006),.0056,0),(.003,.001,.22),teal)
export('Tools/OnionCloth')
part('Serving surface',(0,.004,0),(.378,.008,.452),steel)
for s in [-1,1]:
    part('Rim',(s*.186,.015,0),(.008,.025,.45),steel)
    part('Rim',(0,.015,s*.222),(.38,.025,.008),steel)
    part('Handle',(s*.202,.024,0),(.032,.016,.105),teal)
export('Tools/KebabTray')
part('Butter pat',(0,.016,0),(.076,.032,.048),gold,bev=.006)
export('Materials/KebabButter')
# Cross sections from the shoulder blade down the shank, in millimetres.
bone=mat('Bone','fff0cd')
deep=mat('Lean','8e2533')
def muscle(name,sections,material,phase):
    verts=[]; faces=[]
    n=48
    for i,(x,y,z,ry,rz) in enumerate(sections):
        for j in range(n):
            t=2*pi*j/n
            r=1+.052*sin(3*t+phase+i*.33)+.025*cos(7*t+i*.45)+.012*sin(13*t+phase)
            verts.append((x*.001,-(z+rz*r*cos(t))*.001,max(1,y+ry*r*sin(t))*.001))
            k=i*n+j;l=i*n+(j+1)%n
            if i:faces.append((k-n,k,l,l-n))
    faces.extend([tuple(range(n)),tuple(reversed(range(len(verts)-n,len(verts))))])
    mesh=b.data.meshes.new(name)
    mesh.from_pydata(verts,[],faces)
    obj=b.data.objects.new(name,mesh)
    b.context.collection.objects.link(obj)
    mesh.materials.append(material)
    for f in mesh.polygons:f.use_smooth=len(f.vertices)==4
muscle('Shoulder',[(-128,39,0,26,47),(-119,43,0,38,78),(-90,48,0,49,89),(-47,51,0,51,87),(-15,46,2,47,78),(21,43,5,39,63),(56,36,9,36,41),(99,29,18,26,29),(119,29,19,19,22)],meat,1)
muscle('Triceps',[(-120,49,33,23,33),(-96,58,40,38,46),(-54,56,40,42,49),(-17,58,36,34,42),(36,48,28,21,26),(83,42,23,8,12)],pink,2)
muscle('Blade',[(-124,51,-35,19,29),(-89,64,-39,33,46),(-55,64,-40,38,50),(-13,61,-36,31,42),(28,50,-29,22,30),(62,41,-12,8,15)],deep,4)
muscle('Fat mantle',[(-125,67,-19,7,32),(-100,88,-22,13,48),(-68,94,-22,14,52),(-43,96,-16,11,45),(-25,95,-5,8,27),(2,89,6,6,14),(55,68,11,2,6)],fat,2)
muscle('Shank bone',[(87,32,19,11,11),(121,30,17,12,13),(134,31,17,17,17),(143,31,17,16,16)],bone,1)
muscle('Marrow',[(142,31,17,10,9),(144,31,17,9,8)],pink,0)
for i in range(14):
    sign=(-1)**i
    x=random.uniform(-103,-47)
    muscle('Seam',[(x+j*12,94-abs(x+j*12+49)*.16+3*sin(j+i),sign*(36+i*1.65+5*sin(j*.7+i)),(1+sin(j*pi/5))*1.6,1+2*sin(j*pi/5)) for j in range(6)],fat if i%3 else meat,i)
export('Materials/LambShoulder')
b.ops.wm.save_as_mainfile(filepath=str(pathlib.Path(__file__).with_name('Koobideh.blend')))
