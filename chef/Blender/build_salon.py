"""Run in Restaurant.blend to rebuild its dining room and Godot salon asset."""
from pathlib import Path
from math import pi, sin, cos
import bpy
from mathutils import Vector

folder = Path(__file__).resolve().parent
scene = bpy.context.scene
name = "Salon seating and gallery"
old = bpy.data.collections.get(name)
if old:
    for obj in list(old.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    bpy.data.collections.remove(old)
salon = bpy.data.collections.new(name)
scene.collection.children.link(salon)

capacities = [2, 4, 6, 8, 10]
radii = dict(zip(capacities, [.45, .65, .85, 1.08, 1.30]))
names = ["SaloonDiningChair"] + [f"RoundTable{n}" for n in capacities]
with bpy.data.libraries.load(str(folder/"DiningService.blend")) as (source, target):
    labels = list(source.objects)
    target.objects = labels.copy()
templates = dict(zip(labels, target.objects))


def furniture(key, label, x, y, yaw):
    src = templates[key]
    parts = [src, *src.children_recursive]
    copies = {part: part.copy() for part in parts}
    for part, obj in copies.items():
        salon.objects.link(obj)
        obj.parent = copies.get(part.parent)
    obj = copies[src]
    obj.name = label
    obj.location = (x, y, 0)
    obj.rotation_euler.z = yaw


for side, row in enumerate([[2, 8, 4, 10, 2, 6, 4, 6], [6, 2, 10, 4, 8, 2, 6, 4]]):
    for i, seats in enumerate(row):
        x, y = -21.4+i*3.84, (-1 if side else 1)*4.4
        furniture(f"RoundTable{seats}", f"DiningTable{seats}Seat_{side}_{i}", x, y, 0)
        for j in range(seats):
            a = j*2*pi/seats
            r = radii[seats]+.33
            furniture("SaloonDiningChair", "Dining chair", x+r*sin(a), y+r*cos(a), -a)


def finish(label, color, metallic=0):
    mat = bpy.data.materials.new(label)
    mat.diffuse_color = (*color, 1)
    mat.use_nodes = True
    sh = mat.node_tree.nodes.get("Principled BSDF")
    sh.inputs["Base Color"].default_value = (*color, 1)
    sh.inputs["Metallic"].default_value = metallic
    return mat


wood = next((m for m in bpy.data.materials if "walnut" in m.name.lower() and m.use_nodes), None)
wood = wood or finish("Oiled walnut", (.22,.093,.041))
brass = finish("Antique brass liner", (.53,.32,.12), .68)
bronze = finish("Bronze picture light", (.13,.09,.057), .72)
lens = finish("Halogen diffuser", (1,.83,.55))
shader = lens.node_tree.nodes.get("Principled BSDF")
shader.inputs["Emission Color"].default_value = (1,.75,.43,1)
shader.inputs["Emission Strength"].default_value = 0
art = []
for subject in ['Koobideh', 'GhormehSabzi', 'Tahchin', 'MirzaGhasemi', 'Dizi', 'ZereshkPolo', 'Jujeh', 'BaghaliPolo', 'Fesenjan', 'KashkBademjan', 'AshReshteh', 'SabziPoloMahi', 'KalamPolo', 'Gheymeh', 'ShirinPolo', 'LoobiaPolo', 'GhaliehMahi', 'AlbalooPolo']:
    mat = finish(subject, (1,1,1))
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = bpy.data.images.load(str(folder/"images"/(subject+".jpg")), check_existing=True)
    tex.image.pack()
    paper = mat.node_tree.nodes.new("ShaderNodeBackground")
    mat.node_tree.links.new(tex.outputs["Color"], paper.inputs["Color"])
    mat.node_tree.links.new(paper.outputs[0], mat.node_tree.nodes["Material Output"].inputs["Surface"])
    art.append(mat)


def meshpart(label, verts, faces, mat):
    mesh = bpy.data.meshes.new(label)
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(label, mesh)
    salon.objects.link(obj)
    obj.parent = panel
    mesh.materials.append(mat)
    return obj


def block(label, x,y,z, w,d,h, mat):
    verts = [(x+i*w/2,y+j*d/2,z+k*h/2) for k in (-1,1) for j in (-1,1) for i in (-1,1)]
    return meshpart(label, verts, [(0,2,3,1),(4,5,7,6),(0,1,5,4),(2,6,7,3),(0,4,6,2),(1,3,7,5)], mat)


# Local front faces -Y. Include the partial side bays beside the kitchen partition.
bays = []
for side in (-1,1):
    for i in range(7):
        lo, hi = max(-23.5,-24+4.8*i+.13), min(7.76,-24+4.8*(i+1)-.13)
        bays.append(((lo+hi)/2,side*7.46,0 if side==1 else pi,hi-lo))
for x, angle in [(-23.4,pi/2),(7.70,-pi/2)]:
    for y in (-4.8,4.8):
        bays.append((x,y,angle,5.25))
for index,(x,y,angle,clear) in enumerate(bays):
    panel = bpy.data.objects.new("Gallery - "+art[index % len(art)].name, None)
    salon.objects.link(panel)
    panel.location = (x,y,3.03)
    panel.rotation_euler.z = angle
    h = 3*min(.75*clear, 1.49)
    w = .75*clear
    block("Walnut backboard",0,0,0,w,.053,h,wood)
    for sign in (-1,1):
        block("Walnut outer stile",sign*(w/2-.031/3),-.041,0,.062/3,.057,h,wood)
        block("Walnut outer rail",0,-.041,sign*(h/2-.031),w-.124/3,.057,.062,wood)
        block("Brass sight edge",sign*(w/2-.069/3),-.057,0,.014/3,.018,h-.12,brass)
        block("Brass sight edge",0,-.057,sign*(h/2-.069),w-.146/3,.018,.014,brass)
    b = h/2-.073
    a = w/2-.073/3
    face = meshpart("Fine art print", [(-a,-.041,-b),(a,-.041,-b),(a,-.041,b),(-a,-.041,b)],[(0,1,2,3)],art[index % len(art)])
    uv = face.data.uv_layers.new()
    # Center-crop each square food photograph to the frame opening.
    span_u, span_v = min(1, a/b), min(1, b/a)
    for loop, (u,v) in zip(uv.data, [(0,0),(1,0),(1,1),(0,1)]):
        loop.uv = (.5+(u-.5)*span_u, .5+(v-.5)*span_v)
    top = h/2+.23
    for offset in (-.32,.32):
        block("Projector bracket",offset,-.21,top,.045,.44,.045,bronze)
    block("Wide halogen housing",0,-.46,top,w*.86,.17,.11,bronze)
    block("Warm diffuser",0,-.46,top-.06,w*.81,.12,.015,lens)
    light = bpy.data.lights.new("Halogen wall wash","SPOT")
    light.energy = 0
    light.color = (1,.84,.66)
    light.spot_size = 1.79
    light.spot_blend = .72
    lamp = bpy.data.objects.new("Halogen beam", light)
    salon.objects.link(lamp)
    lamp.parent = panel
    lamp.location = (0,-.48,top-.08)
    lamp.rotation_euler = Vector((0,.43,-1.70)).to_track_quat('-Z','Y').to_euler()

bpy.ops.object.select_all(action='DESELECT')
for obj in salon.objects:
    obj.select_set(True)
output = folder.parent / "fixedmodels" / "Dining" / "Salon.glb"
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=str(output),use_selection=True,export_lights=True)
bpy.context.preferences.filepaths.save_version=0
bpy.ops.wm.save_as_mainfile(filepath=str(folder/"Restaurant.blend"))
