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
glass=mat('Panoramic glass',(.055,.38,.55),.18,.12,.16)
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
wood=mat('Honey oak',(.54,.235,.085),.02,.52)
teal=mat('Lagoon weave',(.025,.24,.29),0,.8)
linen=mat('Ivory linen',(.88,.77,.59),0,.85)
fog=mat('Privacy glass',(.31,.52,.57),.04,.55,.88)
deck=mat('Mineral composite',(.32,.37,.42),.12,.52)
lime=mat('Leaves',(.08,.31,.14),0,.6)
screen=mat('Display',(.014,.13,.24),.12,.23,1,.65)
def plant(x,y,z):
 shell(white,[(.19,0+z),(.28,z+.46),(.23,z+.46),(.15,z+.03)],x,y,20)
 disc(black,.23,z+.42,.05,x,y)
 for i in range(13):
  a=i*2.4;h=.55+.19*(i%4);r=.14+.095*(i%5)
  tip=(x+r*cos(a),y+r*sin(a),z+h+.45)
  rod(lime,(x,y,z+.38),tip,.014)
  mid=Vector(tip)-Vector((r*cos(a)*.34,r*sin(a)*.34,.22))
  side=Vector((-.093*sin(a),.093*cos(a),0))
  v=[Vector(tip),mid+side,2*mid-Vector(tip),mid-side]
  prism(lime,v,[p+Vector((0,0,.012)) for p in v])
group('01 | Glass envelope')
disc(deck,10.38,-.105,.21)
for z in [3.8,7.86]:
 ring(white,10.58,z,.38,.8)
 ring(black,10.61,z-.065,.12,.1)
 ring(led,10.62,z-.06,.032,.04)
 ring(orange,10.59,z+.15,.06,.12)
ring(steel,10.39,-.08,.14,.12)
for i in range(32):
 a=i*tau/32
 for z in [0,4]:
  if not z and 22<=i<26:continue
  ring(glass,10,z+1.82,3.64,.025,n=4,start=a,end=a+tau/32)
  radial(steel,a,10,z+1.82,.22,.115,3.64)
  radial(gray,a,9.86,z+1.82,.07,.07,3.64)
  if i%4==0:radial(led,a,9.81,z+1.85,.024,.035,2.95)
radial(steel,22*tau/32,10,1.82,.28,.22,3.64)
box(steel,0,-9.25,3.35,7.9,.35,.48)
label('A R I N    /    0 1',0,-9.44,3.34,.33,white)
for s in [-1,1]:
 box(orange,s*3.76,-9.22,1.57,.22,.36,3.14)
 box(led,s*3.76,-9.415,1.6,.045,.02,2.78)
# Flush approach ramp
prism(deck,[(-3.65,-11.7,-.21),(3.65,-11.7,-.21),(3.65,-9.16,-.21),(-3.65,-9.16,-.21)],[(-3.65,-11.7,-.20),(3.65,-11.7,-.20),(3.65,-9.16,.009),(-3.65,-9.16,.009)])
group('02 | Parking')
for x in [-5.1,-1.7,1.7,5.1]:
 for s in [-1,1]:
  box(white,x+s*1.57,3.9,.009,.075,5.7,.018)
  box(gold,x+s*.84,6.1,.09,1,.24,.18)
 box(white,x,6.72,.009,3.15,.085,.018)
 box(orange,x,1.1,.01,1.32,.11,.02)
for x in [-3.3,3.3]:
 for i in range(6):box(gold,x,-8.6+1.45*i,.01,.095,.8,.02)
for x in [-4.7,0,4.7]:
 for y in [-4,0,4]:
  box(steel,x,y,3.54,2.8,.26,.1)
  box(led,x,y,3.48,2.6,.16,.03)
group('03 | Upper deck with lift opening')
# Project rays from the square lift well onto the circular slab edge
cx,cy=6.7,-1.3
def edge(i,z,out):
 a=i*tau/160;u=cos(a);v=sin(a);k=cx*u+cy*v
 r=(-k+math.sqrt(k*k+100-cx*cx-cy*cy)) if out else 1.35/max(abs(u),abs(v))
 return (cx+r*u,cy+r*v,z)
for i in range(160):
 def quad(z):return [edge(i,z,0),edge(i,z,1),edge(i+1,z,1),edge(i+1,z,0)]
 mesh(deck,quad(3.6)+quad(4),[(3,2,1,0),(4,5,6,7),(1,2,6,5),(3,0,4,7)])
group('04 | Glass lift shaft')
for s in [-1,1]:
 for t in [-1,1]:box(steel,cx+s*1.29,cy+t*1.29,3.8,.12,.12,7.6)
 box(clear,cx,cy+s*1.29,3.8,2.5,.04,7.6)
 box(gray,cx,cy+s*1.21,3.8,.14,.1,7.6)
 box(led,cx-1.36,cy+s*1.22,3.8,.035,.04,7.6)
box(clear,cx+1.3,cy,3.8,.04,2.5,7.6)
for z in [0,4]:
 box(steel,cx-1.29,cy,z+2.7,.18,2.62,.35)
 label('LIFT    0'+str(1+z//4),cx-1.39,cy,z+2.69,.2,white,-pi/2)
 box(clear,cx-1.29,cy,z+3.26,.04,2.5,.75)
 for s in [-1,1]:box(clear,cx-1.29,cy+s*1.06,z+1.26,.04,.48,2.52)
 box(orange,cx-1.4,cy-1.14,z+1.13,.09,.19,.4)
 box(led,cx-1.45,cy-1.14,z+1.13,.02,.08,.08)
group('05 | Lift cabin',(cx,cy,4))
box(steel,0,0,-.08,2.34,2.34,.16)
box(white,0,0,2.47,2.34,2.34,.11)
box(led,0,0,2.4,1.6,.25,.03)
for s in [-1,1]:
 box(clear,0,s*1.14,1.21,2.28,.03,2.42)
 box(gray,0,s*1.06,1,2.22,.05,.06)
 for t in [-1,1]:box(orange,s*1.14,t*1.14,1.21,.06,.06,2.42)
box(clear,1.14,0,1.21,.03,2.28,2.42)
group('06 | Roof and halo lights')
disc(white,10.25,7.77,.28)
disc(steel,10.12,7.99,.15)
for r in [1.32,5.35,9.42]:
 ring(black,r,7.46,.17,.22)
 ring(led,r-.035,7.36,.055,.15)
disc(blue,1.21,7.5,.2)
for i in range(32):
 a=i*tau/32
 radial(gray,a,5.5,7.57,8.6,.12,.16)
 if i%2==0:radial(led,a,7.5,7.47,2.5,.045,.04)
group('07 | Room dividers')
for s in [-1,1]:
 box(fog,s*2.35,6.06,5.8,.075,7.16,3.6)
 box(wood,s*2.35,2.52,5.8,.17,.18,3.6)
for x,w,name in [(-5.95,7.2,'REST'),(0,4.7,'BATH'),(5.95,7.2,'STUDIO')]:
 for s in [-1,1]:
  box(fog if x==0 else glass,x+s*(w/4+.4),2.5,5.8,w/2-.8,.055,3.6)
  box(steel,x+s*.8,2.5,5.8,.09,.16,3.6)
  box(wood,x+s*(w/4+.4),2.5,4.22,w/2-.8,.13,.44)
 box(steel,x,2.5,6.65,1.66,.15,.41)
 box(clear,x,2.5,7.23,1.6,.06,.75)
 label(name,x,2.41,6.65,.21,white)
box(fog,0,2.5,5.21,1.5,.05,2.42)
box(gray,.61,2.42,5.1,.04,.08,.42)
group('08 | Lounge')
disc(teal,3.4,4.02,.04,-1,-2.8)
ring(linen,3.22,4.044,.01,.04,x=-1,y=-2.8)
for i in range(5):
 x=-3+i
 box(wood,x,-4.58,4.2,1.01,1.19,.25)
 box(linen,x,-4.51,4.47,.986,1,.29)
 box(teal,x,-5,4.79,.995,.28,.84)
for x in [-3.52,1.52]:
 box(teal,x,-4.55,4.56,.23,1.21,.74)
 box(orange,x+(.51 if x<0 else -.51),-4.72,4.87,.58,.23,.54)
for x,y in [(-1.35,-2.6),(-.14,-2.34)]:
 r=.85 if x<-1 else .53
 disc(steel,r*.48,4.24,.4,x,y)
 disc(wood,r,4.5 if r>.6 else 4.4,.09,x,y)
plant(-1.44,-2.63,4.55)
for x,y in [(-7,1),(3.3,1.8),(4,-6),(-6,-5)]:plant(x,y,4)
box(wood,-4.7,.53,4.32,3.4,.59,.56)
box(black,-4.7,.53,5.52,3.25,.12,1.85)
box(screen,-4.7,.457,5.52,3.12,.025,1.72)
rod(orange,(-4.65,.42,5.55),(-4.65,.44,5.55),.55,48)
box(led,-4.7,.39,5.49,2.63,.02,.023)
group('09 | Sleeping quarters')
box(wood,-5,6.48,4.84,3,.18,1.68)
box(wood,-5,5.25,4.23,2.6,2.54,.42)
box(linen,-5,5.25,4.57,2.49,2.4,.31)
box(teal,-5,4.85,4.76,2.55,1.65,.17)
box(orange,-5,4.34,4.86,2.56,.32,.045)
for s in [-1,1]:
 box(white,-5+s*.58,6,4.84,1.04,.59,.24)
 x=-5+s*1.72
 box(wood,x,6,4.34,.66,.68,.68)
 disc(gray,.13,4.86,.36,x,6)
 disc(led,.2,5.07,.26,x,6)
box(wood,-2.89,4.72,5.23,.86,2.22,2.46)
for y in [4.19,5.25]:box(linen,-3.34,y,5.24,.05,1.02,2.31)
group('10 | Studio')
box(wood,5.33,5.93,4.78,3.54,1,.1)
for x in [3.77,6.88]:box(steel,x,5.93,4.37,.13,.87,.74)
for x in [4.67,5.85]:
 box(gray,x,6.07,5.1,.09,.12,.58)
 box(black,x,6,5.4,1.17,.085,.73)
 box(screen,x,5.95,5.4,1.1,.02,.66)
 for i in range(6):box(led,x-.21+.025*i,5.93,5.6-i*.075,.42+.05*i,.01,.014)
box(steel,6.72,5.95,5.22,.39,.69,.78)
for z in [5.06,5.39]:rod(led,(6.72,5.59,z),(6.72,5.61,z),.129,24)
box(black,5.24,5.62,4.856,.83,.26,.05)
for i in range(4):
 for j in range(12):box(gray,4.89+j*.063,5.53+i*.055,4.89,.054,.044,.02)
disc(black,.07,4.86,.06,5.87,5.62)
disc(gray,.07,4.27,.5,5.25,4.68)
for i in range(5):
 a=tau*i/5;x=5.25+.41*cos(a);y=4.68+.41*sin(a)
 rod(gray,(5.25,4.68,4.16),(x,y,4.11),.04)
 disc(black,.067,4.07,.13,x,y)
box(teal,5.25,4.68,4.54,.73,.68,.15)
box(teal,5.25,4.36,5.04,.72,.14,1.07)
for x in [4.87,5.63]:box(black,x,4.65,4.8,.09,.5,.08)
plant(3.21,6.6,4)
group('11 | Bath and WC')
# freestanding tub
shell(white,[(.67,4),(.85,4.72),(.75,4.74),(.6,4.17)],0,7.65)
disc(white,.65,4.16,.11,0,7.65)
rod(gray,(1,7.65,4),(1,7.65,4.99),.042)
rod(gray,(1,7.65,4.99),(.57,7.65,4.99),.04)
box(wood,-1.89,4.38,4.46,.79,2,.81)
box(white,-1.89,4.38,4.9,.86,2.1,.11)
ring(white,.34,5.04,.19,.05,x=-1.85,y=4.38)
box(blue,-2.28,4.38,5.67,.04,1.52,1.12)
box(white,1.91,5.34,4.51,.27,.68,.96)
disc(white,.29,4.23,.46,1.49,5.34)
ring(white,.36,4.49,.12,.095,x=1.49,y=5.34)
disc(blue,.25,4.469,.02,1.49,5.34)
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
bpy.ops.export_scene.gltf(filepath=str(base/'export/Home.glb'),use_selection=True,export_apply=True,export_yup=True)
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
hero=camera('HomeExterior',(18,-35,12),(0,0,3.54),59)
inside=camera('HomeLounge',(-6.8,-6.45,5.75),(.2,1.3,5.61),17)
lift=camera('HomePlan',(0,-7,31),(0,0,4),38)
garage=camera('HomeParking',(-3,-8.5,1.64),(2,1.5,1.61),18)
for z in [3.39,7.23]:
 for x,y in [(0,0),(-5,5),(5,5),(0,6),(-4,-5),(4,-5)]:
  d=bpy.data.lights.new('Softbox','AREA');d.energy=175;d.size=4;d.color=(.88,.94,1)
  o=bpy.data.objects.new('Downlight',d);S.collection.objects.link(o);o.location=(x,y,z)
S.camera=hero
S.render.engine='CYCLES';S.cycles.samples=4;S.cycles.transparent_max_bounces=20;S.cycles.use_denoising=True
S.render.resolution_percentage=100
S.render.resolution_x=1120;S.render.resolution_y=1000
S.view_settings.look='AgX - Medium High Contrast'
bpy.ops.object.select_all(action='DESELECT')
for area in bpy.context.screen.areas:
 if area.type=='VIEW_3D':
  sp=area.spaces.active;sp.region_3d.view_perspective='CAMERA';sp.overlay.show_overlays=False;sp.shading.color_type='MATERIAL';sp.clip_end=2000
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(base/'Blender/Home.blend'))
bpy.ops.mesh.primitive_plane_add(size=3000,location=(0,0,-.208))
bpy.context.object.data.materials.append(mat('Preview ground',(.046,.079,.12),.12,.64))
for cam,w,h in [(hero,960,600),(inside,900,520),(garage,800,460),(lift,860,860)]:
 if cam==lift:
  for ob in S.objects:
   if ob.parent and ob.parent.name.startswith('06'):ob.hide_render=True
 S.camera=cam;S.render.resolution_x=w;S.render.resolution_y=h
 S.render.filepath=str(base/'Blender'/(cam.name+'.png'))
 bpy.ops.render.render(write_still=True)
