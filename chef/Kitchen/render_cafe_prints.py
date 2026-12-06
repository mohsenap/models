"""Render seven café wall prints from CafeEquipment.blend using Blender background mode."""
from mathutils import Vector
from pathlib import Path
import bpy

work = Path(__file__).resolve().parent
output = work.parents[1] / "Assets" / "CafePrints"
output.mkdir(parents=True, exist_ok=True)
scene = bpy.context.scene
case = list(bpy.data.collections["PastryDisplay"].objects)
products = [
    ("BerryCake", ["Iced layer cake", "Cake board", "Berry rosette"], sorted({round(o.location.x,2) for o in case if o.name.startswith("Iced layer cake")})[0], .25),
    ("CreamPuff", ["Choux base","Choux cap","Piped cream"], None, .1),
    ("BananaMilk", ["Tall serving glass","Banana milk","Milk foam"], None,.16),
    ("ChocolateCake", ["Iced layer cake","Cake board","Berry rosette"], max(o.location.x for o in case if o.name.startswith("Iced layer cake")), .25),
    ("Majoon", ["Tall serving glass","Majoon","Milk foam"], None,.16),
    ("Patisserie", ["Choux base","Choux cap","Piped cream"], None,.25),
    ("MilkBar", ["Tall serving glass","Banana milk","Majoon","Milk foam"], None,.28),
]
for obj in scene.objects:
    obj.hide_render = True

def aim(obj, point):
    obj.rotation_euler = (Vector(point)-obj.location).to_track_quat("-Z","Y").to_euler()

bpy.ops.object.camera_add()
camera = bpy.context.object
scene.camera = camera
camera.data.type = "ORTHO"
for xyz, power, size in [((-1.4,-1.6,2.4),100,1.3),((1.1,.8,1.8),80,.85)]:
    bpy.ops.object.light_add(type="AREA",location=xyz)
    light = bpy.context.object
    light.data.energy = power
    light.data.shape = "DISK"
    light.data.size = size
    aim(light,(0,0,0))
bpy.ops.mesh.primitive_plane_add(size=200)
ground = bpy.context.object
mat = bpy.data.materials.new("Café print studio sweep")
mat.use_nodes = True
ground.data.materials.append(mat)
scene.world = bpy.data.worlds.new("Soft studio fill")
scene.world.color = (.38,.38,.38)
scene.render.engine = "CYCLES"
scene.cycles.samples = 8
scene.cycles.use_denoising = True
scene.render.resolution_x, scene.render.resolution_y = 500,640
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "JPEG"
scene.render.image_settings.quality = 92
for index,(name,prefixes,x,radius) in enumerate(products):
    parts = [o for o in case if any(o.name.startswith(p) for p in prefixes)]
    if "Cake" in name:
        parts = [o for o in parts if abs(o.location.x-x)<.25]
    elif "Choux base" in prefixes:
        centers = sorted([o for o in parts if o.name.startswith("Choux base")],key=lambda o:(o.location.y,o.location.x))
        chosen = centers[2:3] if name=="CreamPuff" else [centers[2],centers[3],centers[9]]
        parts = [o for o in parts if any((o.location-c.location).xy.length<.01 for c in chosen)]
    else:
        drinks = sorted([o for o in case if o.name.startswith(("Banana milk","Majoon"))],key=lambda o:o.location.x)
        chosen = [drinks[2]] if name=="BananaMilk" else ([drinks[5]] if name=="Majoon" else drinks[3:5])
        parts = [o for o in parts if any(abs(o.location.x-c.location.x)<.01 for c in chosen)]
    corners = [o.matrix_world @ Vector(v) for o in parts for v in o.bound_box]
    center = Vector([(min(v[i] for v in corners)+max(v[i] for v in corners))/2 for i in range(3)])
    base = min(v.z for v in corners)
    copies = []
    for src in parts:
        obj = src.copy()
        scene.collection.objects.link(obj)
        obj.location -= Vector((center.x,center.y,base))
        obj.hide_render = False
        copies.append(obj)
    target = Vector((0,0,center.z-base))
    camera.location = target+Vector((.35,-1,.49))
    aim(camera,target)
    camera.data.ortho_scale = radius*3.25
    colors = [(.23,.095,.105),(.12,.22,.20),(.29,.18,.08),(.20,.13,.19),(.12,.21,.18),(.33,.19,.12),(.18,.16,.22)]
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*colors[index],1)
    scene.render.filepath = str(output/(name+".jpg"))
    bpy.ops.render.render(write_still=True)
    for obj in copies: bpy.data.objects.remove(obj,do_unlink=True)
