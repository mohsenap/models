import bpy, math, bmesh
from math import sin,cos,pi,tau
from mathutils import Vector
from pathlib import Path
base=Path('D:/Godot/models/smaceman')
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def mat(name,c,metal=0,rough=.38,alpha=1,glow=0):
 m=bpy.data.materials.new(name)
 m.use_nodes=True
 p=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',(*c,1)),('Metallic',metal),('Roughness',rough),('Alpha',alpha),('Emission Color',(*c,1)),('Emission Strength',glow)]:p.inputs[k].default_value=v
 m.diffuse_color=(*c,alpha)
 if alpha<1:m.surface_render_method='BLENDED'
 return m
white=mat('Ceramic | frost',(.79,.85,.89),.21,.29)
gray=mat('Titanium | satin',(.31,.41,.5),.64,.35)
black=mat('Heat shield | graphite',(.022,.038,.06),.32,.46)
steel=mat('Launch steel',(.075,.124,.18),.58,.42)
orange=mat('Vermilion enamel',(.96,.135,.021),.25,.31)
gold=mat('Safety amber',(1,.46,.033),.34)
blue=mat('Flight deck | polarized',(.012,.065,.115),.56,.14)
glass=mat('Panoramic glass',(.055,.38,.55),.18,.12,.32)
clear=mat('Lift glass',(.12,.67,.82),.12,.1,.23)
led=mat('Ice light',(.18,.83,1),0,.23,1,3)
warm=mat('Beacon',(1,.19,.025),0,.24,1,4)
data={}
def group(n,loc=(0,0,0)):
 global g
 g=bpy.data.objects.new(n,None)
 S.collection.objects.link(g)
 g.location=loc
 return g
def mesh(m,vs,fs):
 v,f=data.setdefault((g,m),([],[]))
 n=len(v)
 v.extend(vs)
 f.extend([tuple(i+n for i in face) for face in fs])
def prism(m,a,b):
 n=len(a)
 mesh(m,a+b,[tuple(reversed(range(n))),tuple(range(n,2*n))]+[(i,(i+1)%n,n+(i+1)%n,i+n) for i in range(n)])
def box(m,x,y,z,w,d,h,r=0):
 a=[(x+i*w*cos(r)/2-j*d*sin(r)/2,y+i*w*sin(r)/2+j*d*cos(r)/2,z-h/2) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 prism(m,a,[(x,y,z+h) for x,y,z in a])
def rod(m,a,b,r=.1,n=10):
 t=Vector(b)-Vector(a)
 q=t.to_track_quat('Z','Y')
 vs=[Vector(a)+q@Vector((r*cos(i*tau/n),r*sin(i*tau/n),0)) for i in range(n)]
 prism(m,vs,[v+t for v in vs])
def shell(m,profile,x=0,y=0,n=96,start=0,end=tau):
 vs=[(x+r*cos(start+(end-start)*i/n),y+r*sin(start+(end-start)*i/n),z) for r,z in profile for i in range(n+1)]
 fs=[]
 for j in range(len(profile)):
  for i in range(n):
   a=j*(n+1)+i;b=((j+1)%len(profile))*(n+1)+i
   fs.append((a,a+1,b+1,b))
 if end-start<tau-.001:
  fs.extend([tuple(j*(n+1)+i for j in range(len(profile))) for i in [0,n]])
 mesh(m,vs,fs)
def ring(m,r,z,h,d=.2,**kw):
 shell(m,[(r-d,z-h/2),(r,z-h/2),(r,z+h/2),(r-d,z+h/2)],**kw)
def disc(m,r,z,h,x=0,y=0,n=96):
 rod(m,(x,y,z-h/2),(x,y,z+h/2),r,n)
def radial(m,a,r,z,d,w,h):
 box(m,r*cos(a),r*sin(a),z,d,w,h,a)
def fin(m,poly,y,d):
 prism(m,[(x,y-d/2,z) for x,z in poly],[(x,y+d/2,z) for x,z in poly])
def label(txt,x,y,z,size,m,angle=0):
 cu=bpy.data.curves.new(txt,'FONT')
 cu.body=txt;cu.align_x='CENTER';cu.align_y='CENTER';cu.size=size;cu.extrude=.016
 ob=bpy.data.objects.new(txt,cu);S.collection.objects.link(ob)
 ob.location=(x,y,z);ob.rotation_euler=(pi/2,0,angle);cu.materials.append(m)
 ob.parent=g
 bpy.context.view_layer.objects.active=ob;ob.select_set(True)
 bpy.ops.object.convert(target='MESH');ob.select_set(False)
group('01   ORBITER   /   Arin 01')
shell(white,[(12,13),(15,15),(16,21),(20.8,29),(20.8,31.6),(19.8,31.6),(11,19)])
for z,r in [(15.5,15.2),(19,15.8),(28.9,20.84),(30.9,20.86)]:ring(black,r,z,.19)
ring(orange,20.88,29.8,1)
shell(white,[(20.8,38),(20.8,40),(16.4,45),(14.6,56),(13,64),(10,72),(6,79),(2.3,83),(.25,83.8),(.25,82),(9,70),(13,54),(15,44),(19.8,38)])
shell(black,[(5.99,79),(2.4,83.1),(1,83.68),(.01,83.85),(.01,82),(5.5,78.95)])
for z,r in [(39,20.86),(45,16.46),(55.8,14.7),(64,13.07),(72,10.05)]:
 ring(gray,r,z,.14)
ring(orange,20.87,39.6,.59)
for i in range(24):
 a=i*tau/24
 rod(gray,(16.43*cos(a),16.43*sin(a),45),(14.62*cos(a),14.62*sin(a),56),.048)
 if i%3==0:
  for j in range(5):radial(black,a,16.35-j*.053,45.65+j*.33,.19,2,.18)
for i in range(6):
 a=-pi/2+(i-3)*.29
 shell(black,[(11.94,67.1),(10.1,72.25),(9.8,72.2),(11.6,67.1)],n=8,start=a,end=a+.29)
 shell(blue,[(11.91,67.56),(10.4,71.72),(10.2,71.72),(11.6,67.56)],n=8,start=a+.023,end=a+.267)
for i in [-1,1]:
 # swept delta stabilizers
 def wing(m,coords,thick,y=8):fin(m,[(i*x,z) for x,z in coords],y,thick)
 wing(black,[(10,16),(40,12),(39,16),(23,29),(15,30),(11,26)],2.9)
 wing(white,[(13,17),(39,13),(38,16),(22,28),(15,29)],3.04)
 wing(orange,[(33,14),(39,13),(38,16),(33,21.25)],3.18)
 for j in range(3):wing(gray,[(19+j*4,16),(19.18+j*4,16),(19.18+j*4,27-j*4),(19+j*4,27-j*4)],3.12)
 x=i*25
 for z in [19,26]:box(steel,i*19,8,z,13,3,2)
 shell(white,[(3,10),(4,13),(4,45),(3.5,49),(1.2,55),(.1,56),(.1,54),(3.6,44),(3.6,13)],x,8,48)
 for z in [13,17,23,29,35,41,45]:ring(black,4.06,z,.27,x=x,y=8,n=48)
 ring(orange,4.09,43.7,1.8,x=x,y=8,n=48)
for x,y,r in [(0,0,5)]+[(9*cos(i*tau/6),9*sin(i*tau/6),3.7) for i in range(6)]+[(25,8,3.4),(-25,8,3.4)]:
 disc(steel,r*.8,13,5,x,y,40)
 shell(black,[(r,6),(r*.57,11.5),(r*.44,11.5),(r*.92,6)],x,y,40)
 for z in [6.2,7,9,10,11]:ring(gray,r*(1-(z-6)*.078)+.07,z,.17,x=x,y=y,n=40)
disc(black,12.3,13,.7)
label('A  R  I  N',0,-15.99,49,2.25,black)
label('0 1',0,-15.48,52.3,2.6,orange)
group('02   SALON   /   40 m clear diameter')
disc(steel,20.8,31.77,.38)
deck=mat('Salon | lunar ash',(.34,.42,.49),.17,.54)
disc(deck,20.05,31.98,.04)
disc(white,20.8,38.25,.5)
for r in [4,12,17.8,19.4]:
 ring(black,r,32.008,.016,.085)
 ring(led,r,37.93,.12,.22)
for i in range(24):
 a=i*tau/24
 radial(steel,a,10.9,32.012,17.2,.04,.018)
 radial(gray,a,11,37.85,18,.24,.25)
 if i:
  for m,z,h in [(white,32.43,.86),(white,37.53,.94),(black,32.97,.23),(black,36.98,.21),(glass,34.98,3.8)]:
   ring(m,20.6,z,h,.6 if m!=glass else .055,start=a-pi/24,end=a+pi/24,n=6)
 radial(steel,a+pi/24,20.35,35,.76,.35,6)
 radial(white,a+pi/24,20.74,35,.22,.21,5.9)
 radial(led,a+pi/24,19.93,35,.07,.07,3.5)
ring(black,20.84,37.95,.28)
disc(white,2,37.82,.22)
ring(led,2.04,37.71,.13,.2)
for s in [-1,1]:
 box(orange,20.4,s*2.39,34.9,1,.48,5.8)
 box(led,20.95,s*2.39,34.32,.06,.12,4.4)
box(steel,20.35,0,37.2,1.06,4.8,1.6)
box(led,20.91,0,36.65,.06,4,.09)
group('03   CRADLE   /   launch deck')
disc(steel,34,1,2,n=16)
disc(gray,33.6,2.06,.12,n=16)
disc(black,15,2.14,.12)
for r in [16,26,31.8]:ring(gold,r,2.15,.06,.24)
for i in range(32):
 a=(i+.5)*tau/32
 radial(steel,a,23.5,2.14,16,.09,.04)
 radial(white,a,30,2.16,1.8,.4,.06)
 if i%2:radial(led,a,33.1,2.23,.36,1.25,.16)
for i in range(6):
 a=(i+.5)*tau/6
 for r,z,d,w,h,m in [(20,2.6,9,6,.9,black),(20,3.3,7,5,.65,orange),(20,9,3.2,3.2,11,steel),(20,14.4,4,4,1,orange),(17.8,15.7,6,3,1.7,steel),(15.85,17.1,1.3,3.4,2.6,gold)]:
  radial(m,a,r,z,d,w,h)
 for s in [-1,1]:
  def pt(r,w,z):return (r*cos(a)-w*sin(a),r*sin(a)+w*cos(a),z)
  rod(gray,pt(24,s*2,3),pt(19,s*1.5,14),.44)
  rod(orange,pt(19,s*1.5,8),pt(15.7,s*1.5,15),.29)
 for z in [5,11,13]:radial(gold,a,20,z,3.3,3.3,.24)
group('04   GANTRY   /   lift rails and bridge')
box(steel,38,0,1.06,17,13,2.12)
box(gray,38,0,2.16,17,13,.08)
for s in [-1,1]:
 y=s*3.5
 for x in [35,42]:
  box(steel,x,y,19,.68,.72,34)
  box(orange,x,y,3.8,.87,.92,3.2)
  box(white,x,y,35,.89,.95,1.8)
  disc(warm,.22,37.36,.42,x,y,16)
 for i in range(5):
  z=2.2+i*6.6
  box(gray,38.5,y,z,7,.38,.35)
  rod(steel,(35,y,z),(42,y,z+6.6),.2)
  rod(steel,(42,y,z),(35,y,z+6.6),.2)
  disc(gold,.39,z+3.3,.41,38.5,y,16)
 for x in [36.2,40.8]:
  box(gray,x,s*2.83,19,.25,.32,34)
  box(led,x,s*2.62,19,.09,.09,34)
 box(orange,27.7,s*2.04,31.55,15,.24,.84)
 for i in range(11):
  x=20.7+1.4*i
  box(steel,x,s*2,32.62,.09,.1,1.24)
  box(black,x,0,32.008,.055,3.85,.016)
 for z in [32.55,33.24]:box(gold,27.8,s*2,z,14.8,.11,.105)
 box(led,27.8,s*1.76,32.025,14.8,.065,.03)
 rod(steel,(35,y,24),(24,s*2,31.3),.32)
 rod(gray,(35,y,24),(31,s*2,31.3),.22)
box(steel,27.8,0,31.7,15.6,4,.6)
box(gray,35.42,0,31.86,1.28,4,.28)
box(orange,38.5,0,36.48,8.5,8,1.05)
box(steel,38.5,0,37.08,8.8,8.3,.22)
label('L I F T   /   0 1',38.5,-4.03,36.48,.67,white)
for i in range(11):
 box(gray,46.75+i*.49,0,1.05-i*.1,.5,5,2.1-.2*i)
 for s in [-1,1]:
  if i%2==0:box(steel,46.75+i*.49,s*2.4,2.65-i*.2,.09,.09,1.1)
for s in [-1,1]:rod(gold,(46.75,s*2.4,3.2),(51.65,s*2.4,1.2),.07)
group('05   GLASS LIFT   /   move vertically',(38.5,0,32))
box(black,0,0,-.22,5,5,.44)
box(gray,0,0,-.035,4.92,4.92,.07)
box(steel,0,0,3.63,5,5,.36)
box(led,0,0,3.43,4,.24,.06)
for s in [-1,1]:
 box(clear,0,s*2.39,1.72,4.8,.07,3.45)
 box(gray,0,s*2.22,1.1,4.72,.1,.1)
 box(clear,-2.39,s*1.88,1.72,.07,1,3.45)
 box(led,-2.42,s*1.36,1.72,.08,.08,3.44)
 for t in [-1,1]:
  box(orange,t*2.4,s*2.4,1.72,.18,.18,3.45)
  box(led,0,s*2.51,1.7+t*1.74,4.95,.065,.06)
box(clear,2.39,0,1.72,.07,4.8,3.45)
box(gray,2.39,0,1.72,.11,.08,3.45)
box(steel,-2.22,1.76,1.28,.22,.38,.88)
for z in [1.12,1.43]:box(led,-2.1,1.76,z,.04,.16,.12)
for (parent,m),(vs,fs) in data.items():
 me=bpy.data.meshes.new(m.name)
 me.from_pydata(vs,[],fs);me.update()
 bm=bmesh.new();bm.from_mesh(me)
 bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.0001)
 bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
 bm.to_mesh(me);bm.free()
 o=bpy.data.objects.new(m.name,me);S.collection.objects.link(o);o.parent=parent
 me.materials.append(m)
 if m not in (glass,clear):
  b=o.modifiers.new('Machined edges','BEVEL');b.width=.045;b.segments=2;b.limit_method='ANGLE';b.angle_limit=.5
  o.modifiers.new('Panel normals','WEIGHTED_NORMAL')
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=str(base/'export/Shuttle.glb'),use_selection=True,export_apply=True,export_yup=True)
S.world=bpy.data.worlds.new('Studio')
S.world.use_nodes=True
S.world.node_tree.nodes['Background'].inputs[0].default_value=(.48,.62,.82,1)
S.world.node_tree.nodes['Background'].inputs[1].default_value=.65
def sun(name,v,power,tint):
 d=bpy.data.lights.new(name,'SUN');d.energy=power;d.angle=.16;d.color=tint
 o=bpy.data.objects.new(name,d);S.collection.objects.link(o);o.rotation_euler=Vector(v).to_track_quat('-Z','Y').to_euler()
sun('Key',(-.5,.75,-1),3.7,(1,.91,.79))
sun('Rim',(.4,-1,-.46),2.1,(.68,.83,1))
def camera(name,loc,at,lens):
 d=bpy.data.cameras.new(name);d.lens=lens;d.clip_end=1500
 o=bpy.data.objects.new(name,d);S.collection.objects.link(o);o.location=loc
 o.rotation_euler=(Vector(at)-Vector(loc)).to_track_quat('-Z','Y').to_euler()
 return o
hero=camera('Exterior',(99,-161,91),(6,0,39),60)
inside=camera('Salon',(-13,-7,34.3),(13,1,34.8),18)
lift=camera('Boarding',(51,-17,40),(31,0,31),32)
for i in range(8):
 a=i*tau/8
 d=bpy.data.lights.new('Salon downlight','AREA');d.energy=780;d.size=5;d.color=(.82,.94,1)
 o=bpy.data.objects.new('Downlight',d);S.collection.objects.link(o);o.location=(12*cos(a),12*sin(a),37.55)
S.camera=hero
S.render.engine='CYCLES';S.cycles.samples=4;S.cycles.use_denoising=True
S.render.resolution_percentage=100
S.render.resolution_x=1120;S.render.resolution_y=1000
S.view_settings.look='AgX - Medium High Contrast'
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.clip_end=2000
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/Shuttle.blend'))
bpy.ops.mesh.primitive_plane_add(size=3000,location=(0,0,-.03))
bpy.context.object.data.materials.append(mat('Preview ground',(.046,.079,.12),.12,.64))
for cam,w,h in [(inside,1040,550),(lift,940,640),(hero,1000,900)]:
 S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
 S.render.filepath=str(base/'Blender'/(cam.name+'.png'))
 bpy.ops.render.render(write_still=True)

