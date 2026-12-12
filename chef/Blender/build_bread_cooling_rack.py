import bpy
from mathutils import Vector
from pathlib import Path


folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"

root = bpy.data.objects.new("BreadCoolingRack", None)
scene.collection.objects.link(root)


def material(name, color, metallic, roughness):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, 1)
    result.use_nodes = True
    shader = result.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    return result


steel = material("Satin stainless steel", (0.53, 0.60, 0.61), 0.82, 0.28)
polished = material("Polished rack wire", (0.77, 0.81, 0.81), 0.90, 0.20)
rubber = material("Black caster rubber", (0.035, 0.04, 0.04), 0.02, 0.68)


def box(name, location, dimensions, finish, bevel=0):
    x, y, z = (size / 2 for size in dimensions)
    vertices = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z),
                (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(finish)
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.parent = root
    obj.location = location
    if bevel:
        modifier = obj.modifiers.new("Rounded frame edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
        obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj


def rod(name, start, end, radius, finish, vertices=12):
    delta = Vector(end) - Vector(start)
    midpoint = (Vector(start) + Vector(end)) / 2
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=vertices, radius=radius, depth=delta.length,
        location=midpoint)
    obj = bpy.context.object
    for collection in list(obj.users_collection):
        collection.objects.unlink(obj)
    scene.collection.objects.link(obj)
    obj.name = name
    obj.parent = root
    obj.location = midpoint
    obj.rotation_euler = delta.to_track_quat("Z", "Y").to_euler()
    obj.data.materials.append(finish)
    return obj


# Four stainless uprights carry six breathable wire shelves.
post_x = (-0.31, 0.31)
post_y = (-0.21, 0.21)
for x in post_x:
    for y in post_y:
        rod("Square rack upright", (x, y, 0.10), (x, y, 1.74),
            0.014, steel)
        rod("Caster swivel stem", (x, y, 0.07), (x, y, 0.12),
            0.012, polished)
        bpy.ops.mesh.primitive_cylinder_add(
            vertices=24, radius=0.042, depth=0.032,
            location=(x, y, 0.042))
        wheel = bpy.context.object
        for collection in list(wheel.users_collection):
            collection.objects.unlink(wheel)
        scene.collection.objects.link(wheel)
        wheel.name = "Swivel caster wheel"
        wheel.parent = root
        wheel.location = (x, y, 0.042)
        wheel.rotation_euler.y = 1.5708
        wheel.data.materials.append(rubber)
        rod("Caster fork", (x, y, 0.025), (x, y, 0.095),
            0.006, polished)

for shelf_number, z in enumerate(
        (0.22, 0.50, 0.78, 1.06, 1.34, 1.62), start=1):
    # Each open grid uses a reinforced outer frame and two directions of wire.
    for y in (-0.255, 0.255):
        rod("Shelf %d long frame" % shelf_number,
            (-0.355, y, z), (0.355, y, z), 0.008, steel)
    for x in (-0.355, 0.355):
        rod("Shelf %d end frame" % shelf_number,
            (x, -0.255, z), (x, 0.255, z), 0.008, steel)
    for index in range(7):
        y = -0.21 + index * 0.07
        rod("Shelf %d cross wire" % shelf_number,
            (-0.345, y, z), (0.345, y, z), 0.0038, polished, 8)
    for index in range(9):
        x = -0.32 + index * 0.08
        rod("Shelf %d depth wire" % shelf_number,
            (x, -0.245, z), (x, 0.245, z), 0.0038, polished, 8)
    for x in post_x:
        for y in post_y:
            box("Shelf %d corner bracket" % shelf_number,
                (x, y, z - 0.02), (0.045, 0.045, 0.012),
                polished, 0.003)

# A small top rail keeps trays from sliding off while leaving the rack open.
for y in (-0.21, 0.21):
    rod("Top handle crossbar", (-0.31, y, 1.75), (0.31, y, 1.75),
        0.009, polished)
for x in (-0.31, 0.31):
    rod("Top handle side bar", (x, -0.21, 1.75), (x, 0.21, 1.75),
        0.009, polished)

bpy.context.preferences.filepaths.save_version = 0
blend_path = folder / "BreadCoolingRack.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))

output = folder.parent / "fixedmodels" / "BreadCoolingRack.glb"
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for obj in (root, *root.children_recursive):
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(
    filepath=str(output), export_format="GLB",
    use_selection=True, export_apply=True)
print("Saved Blender project:", blend_path)
print("Exported wire bread cooling rack:", output)
