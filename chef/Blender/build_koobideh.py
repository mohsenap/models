"""Blender, metres. Coordinates below are Godot X, Y (height), Z."""
import bpy as b, math, random, pathlib
from math import sin,cos,pi
random.seed(47)
out=pathlib.Path(__file__).parent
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
    for o in b.context.selected_objects:o.location.x+=len(list(out.rglob('*.glb')))*.65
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
for flank in (False,True):
    for i in range(5):
        x=(i-2)*.034
        h=.036 if flank else .082-.007*abs(i-1)
        part('Muscle',(x,h*.5,.014*sin(i)),(.074,h,.14+.03*cos(i)),meat if i%2 else pink,'ball')
        part('Fat cap',(x,h*.87,0),(.05 if flank else .022,.011,.11),fat,'ball').rotation_euler.z=.22
        for k in range(5):part('Marbling',(x+random.uniform(-.015,.015),h*.965,random.uniform(-.03,.03)),(.004,.003,.012),fat,'ball').rotation_euler.z=random.random()
    export('Materials/'+('LambFlank' if flank else 'LambShoulder'))
b.ops.wm.save_as_mainfile(filepath=str(out/'Koobideh.blend'))
