"""Add the stocked display cooler and produce stand to Restaurant.blend."""
import math
import random
from pathlib import Path

import bpy

folder = Path(__file__).resolve().parent
scene = bpy.context.scene
collection = bpy.data.collections.new("Drinks and produce")
scene.collection.children.link(collection)
rng = random.Random(32)


def material(name, color, metal=0, alpha=1):
    mat = bpy.data.materials.new(name)
    mat.diffuse_color = (*color, alpha)
    mat.use_nodes = True
    shader = mat.node_tree.nodes["Principled BSDF"]
    for key, value in [("Base Color", (*color, 1)), ("Metallic", metal), ("Alpha", alpha)]:
        shader.inputs[key].default_value = value
    return mat


def part(name, pos, size, mat, shape="box"):
    if shape == "box":
        bpy.ops.mesh.primitive_cube_add(size=1)
    elif shape == "round":
        bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=8)
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=24, radius1=.46, radius2=.5, depth=1)
    obj = bpy.context.object
    for owner in list(obj.users_collection):
        owner.objects.unlink(obj)
    collection.objects.link(obj)
    obj.name = name
    obj.parent = root
    obj.location = pos
    for v in obj.data.vertices:
        for i in range(3):
            v.co[i] *= size[i] * (.5 if shape == "round" else 1)
    obj.data.materials.append(mat)
    return obj


def fixture(name):
    obj = bpy.data.objects.new(name, None)
    collection.objects.link(obj)
    return obj


green = material("Juniper enamel", (.045,.17,.13), .35)
cream = material("Porcelain liner", (.87,.91,.82))
steel = material("Brushed nickel rails", (.48,.54,.51), .72)
glass = material("Cooler clear glazing", (.67,.90,.92), .08,.12)
red = material("Cola red", (.73,.019,.022))
blue = material("Doogh turquoise", (.025,.48,.59))
orange = material("Orange soda", (.99,.31,.019))
root = fridge = fixture("Glass door beverage cooler")
for x in (-.49,.49):
    part("Insulated side", (x,0,1.02), (.045,.70,2.04), green)
part("Cooler back", (0,.33,1.02), (.95,.04,2), cream)
for z,h in [(.12,.24),(1.98,.12)]:
    part("Compressor grille" if z<1 else "Canopy", (0,0,z), (1.02,.70,h), green)
for i in range(12):
    part("Intake slot", ((i-5.5)*.065,-.353,.12), (.038,.008,.11), steel)
for x in (-.47,.47):
    part("Door stile",(x,-.35,1.08),(.045,.035,1.68),steel)
for z in (.26,1.90):
    part("Door rail",(0,-.35,z),(.94,.035,.045),steel)
part("Glass door pane",(0,-.35,1.08),(.90,.012,1.61),glass)
part("Door pull",(.42,-.39,1.09),(.025,.07,.32),green)
for level,(name,body,band) in enumerate([("Yogurt cup",cream,blue),("Doogh",cream,blue),
                                         ("Orange soda",orange,cream),("Cola",red,cream)]):
    z=.30+.40*level
    part("Display shelf",(0,0,z),(.93,.60,.022),cream)
    for x in (-.33,-.165,0,.165,.33):
        for y in (-.18,.02,.22):
            h=.112 if level==0 else .19
            w=.115 if level==0 else .085
            part(name,(x,y,z+.012+h/2),(w,w,h),body,"can")
            part(name+" label",(x,y,z+.012+h*.59),(w,w,.025),band,"can")
            if level in (1,2):
                part("Bottle shoulder",(x,y,z+h+.01),(w,w,.069),body,"round")
                part("Bottle cap",(x,y,z+h+.052),(.044,.044,.031),band,"can")
            else:
                part("Sealed lid",(x,y,z+h+.014),(w*1.08,w*1.08,.009),steel,"can")

root = rack = fixture("Three tier produce basket")
gold = material("Golden onion skin", (.59,.28,.055))
purple = material("Red onion skin", (.36,.078,.15))
tan = material("Potato skin", (.42,.26,.11))
for x in (-.34,.34):
    for y in (-.21,.21):
        part("Stand upright",(x,y,.55),(.025,.025,1.10),green)
for level in range(3):
    z=.12+level*.38
    for i in range(12):
        part("Basket base wire",((i-5.5)*.058,0,z),(.011,.43,.011),steel)
    for h in (.015,.075,.14):
        for y in (-.21,.21):
            part("Basket rail",(0,y,z+h),(.69,.012,.012),steel)
        for x in (-.34,.34):
            part("Basket end rail",(x,0,z+h),(.012,.43,.012),steel)
    for side in (-1,1):
        for i in range(9):
            part("Basket rib",((i-4)*.078,side*.21,z+.072),(.009,.009,.145),steel)
    for i in range(12):
        x=(i%4-1.5)*.156+rng.uniform(-.012,.012)
        y=(i//4-1)*.13+rng.uniform(-.009,.009)
        onion=level>0
        obj=part("Onion" if onion else "Potato",(x,y,z+.059),
                 (.116 if onion else .145,.113,.105),[tan,gold,purple][level],"round")
        obj.rotation_euler.z=rng.uniform(-.4,.4)
        if onion:
            part("Onion neck",(x,y,z+.112),(.024,.024,.029),[tan,gold,purple][level],"can")

for obj,pos,angle,size in [(fridge,(10,-7.1,0),math.pi,(1.02,.70,2.04)),
                            (rack,(20,-7.15,0),math.pi,(.70,.45,1.10))]:
    root=obj
    proxy=part(obj.name+"-colonly",(0,0,size[2]/2),size,glass)
    proxy.display_type='WIRE'
    proxy.hide_render=True
    obj.location=pos
    obj.rotation_euler.z=angle
bpy.ops.object.select_all(action='DESELECT')
for obj in collection.objects:
    obj.select_set(True)
output = folder.parent / "fixedmodels" / "DisplayStorage.glb"
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(output),use_selection=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/"Restaurant.blend"))
