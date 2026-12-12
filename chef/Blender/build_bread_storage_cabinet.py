import bpy
import math
from pathlib import Path
from mathutils import Vector


folder = Path(__file__).resolve().parent
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.unit_settings.system = "METRIC"

root = bpy.data.objects.new("Bread Storage Cabinet", None)
scene.collection.objects.link(root)
assembly = bpy.data.objects.new("Cabinet Geometry", None)
scene.collection.objects.link(assembly)
assembly.parent = root
assembly.scale.x = 2.4


def material(name, color, metallic=0, roughness=0.4, alpha=1):
    result = bpy.data.materials.new(name)
    result.diffuse_color = (*color, alpha)
    result.use_nodes = True
    shader = result.node_tree.nodes["Principled BSDF"]
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Metallic"].default_value = metallic
    shader.inputs["Roughness"].default_value = roughness
    shader.inputs["Alpha"].default_value = alpha
    return result


enamel = material("Deep sage enamel", (0.105, 0.19, 0.16), 0.42, 0.31)
steel = material("Brushed stainless steel", (0.56, 0.62, 0.63), 0.82, 0.27)
polished = material("Polished steel trim", (0.78, 0.82, 0.82), 0.88, 0.19)
interior = material("Warm ivory liner", (0.78, 0.73, 0.61), 0.04, 0.53)
wood = material("Light oak bread shelves", (0.48, 0.28, 0.12), 0.02, 0.42)
wood_edge = material("Oak shelf edges", (0.31, 0.17, 0.075), 0.03, 0.4)
rubber = material("Dark rubber feet", (0.035, 0.04, 0.038), 0.02, 0.68)
glass = material("Clear tinted safety glass", (0.63, 0.84, 0.86),
                 0.02, 0.035, 0.05)
glass_shader = glass.node_tree.nodes["Principled BSDF"]
glass_shader.inputs["IOR"].default_value = 1.46
if "Transmission Weight" in glass_shader.inputs:
    glass_shader.inputs["Transmission Weight"].default_value = 0.92
glass.surface_render_method = "BLENDED"


def mesh_object(name, vertices, faces, finish, location=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(finish)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.parent = assembly
    obj.location = location
    return obj


def box(name, location, dimensions, finish, bevel=0):
    x, y, z = (dimension / 2 for dimension in dimensions)
    vertices = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z),
                (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    obj = mesh_object(name, vertices, faces, finish, location)
    if bevel:
        modifier = obj.modifiers.new("Soft cabinet edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 3
        obj.modifiers.new("Weighted corner normals", "WEIGHTED_NORMAL")
    return obj


def cylinder(name, location, radius, depth, finish, vertices=24, axis="Z"):
    points = []
    for z in (-depth / 2, depth / 2):
        for index in range(vertices):
            angle = index * math.tau / vertices
            points.append((radius * math.cos(angle), radius * math.sin(angle), z))
    faces = []
    for index in range(vertices):
        following = (index + 1) % vertices
        faces.append((index, following, vertices + following, vertices + index))
    faces.extend((tuple(reversed(range(vertices))),
                  tuple(range(vertices, vertices * 2))))
    obj = mesh_object(name, points, faces, finish, location)
    if axis == "Y":
        obj.rotation_euler.x = math.pi / 2
    return obj


# The cabinet has a 1.20 m width, a 0.50 m depth, and a 2.00 m height.
for x in (-0.225, 0.225):
    box("Enamel side panel", (x, 0, 1.0), (0.05, 0.46, 1.90),
        enamel, 0.008)
    box("Inner side liner", (x * 0.84, 0.005, 1.0), (0.012, 0.405, 1.78),
        interior, 0.003)
box("Rear cabinet panel", (0, 0.232, 1.0), (0.40, 0.034, 1.90),
    enamel, 0.006)
box("Inner rear liner", (0, 0.211, 1.0), (0.39, 0.008, 1.78),
    interior, 0.002)
box("Top cap", (0, 0, 1.974), (0.50, 0.50, 0.052),
    enamel, 0.012)
box("Base plinth", (0, 0, 0.088), (0.50, 0.49, 0.116),
    enamel, 0.014)
box("Interior floor", (0, 0, 0.153), (0.40, 0.39, 0.018),
    interior, 0.003)

for x in (-0.205, 0.205):
    for y in (-0.20, 0.20):
        box("Adjustable rubber foot", (x, y, 0.028), (0.045, 0.045, 0.056),
            rubber, 0.006)
        cylinder("Leveling foot collar", (x, y, 0.058), 0.018, 0.016,
                 polished)

# Six empty, open oak-slatted shelves, evenly spaced from the floor.
shelf_levels = [0.16 + index * 0.30 for index in range(6)]
for level, z in enumerate(shelf_levels, start=1):
    for index in range(7):
        x = (index - 3) * 0.056
        box("Shelf %d oak slat" % level, (x, 0.005, z),
            (0.043, 0.365, 0.018), wood, 0.003)
    box("Shelf %d front edge" % level, (0, -0.185, z + 0.009),
        (0.405, 0.022, 0.034), wood_edge, 0.004)
    box("Shelf %d rear edge" % level, (0, 0.196, z + 0.009),
        (0.405, 0.018, 0.026), wood_edge, 0.003)
    for x in (-0.198, 0.198):
        box("Shelf %d side support" % level, (x, 0.005, z - 0.006),
            (0.012, 0.39, 0.026), steel, 0.002)

# Framed full-height front glazing and a simple right-hand pull.
door_center_z = 1.0
door_y = -0.232
box("Glass door pane", (0, door_y, door_center_z), (0.404, 0.008, 1.78),
    glass)
for x in (-0.218, 0.218):
    box("Glass door vertical frame", (x, -0.241, door_center_z),
        (0.025, 0.018, 1.83), polished, 0.004)
for z in (0.087, 1.913):
    box("Glass door horizontal frame", (0, -0.241, z),
        (0.45, 0.018, 0.028), polished, 0.004)
for z in (0.38, 1.62):
    cylinder("Door hinge barrel", (-0.234, -0.235, z), 0.010, 0.12,
             polished)
    box("Door hinge leaf", (-0.224, -0.239, z), (0.025, 0.012, 0.09),
        steel, 0.003)
box("Door handle mounting", (0.177, -0.239, 1.0), (0.035, 0.018, 0.16),
    enamel, 0.008)
box("Stainless door pull", (0.195, -0.239, 1.0), (0.016, 0.014, 0.24),
    polished, 0.007)
for z in (0.91, 1.09):
    cylinder("Door pull stand-off", (0.195, -0.237, z), 0.009, 0.018,
             polished, axis="Y")

# Quiet ventilation slots in the lower plinth.
for index in range(5):
    x = (index - 2) * 0.062
    box("Plinth ventilation slot", (x, -0.247, 0.09), (0.028, 0.004, 0.045),
        rubber, 0.004)
box("Maker badge", (0, -0.247, 1.94), (0.22, 0.006, 0.035),
    polished, 0.004)

# Studio backdrop, camera and lighting are part of the editable project only.
floor_material = material("Warm studio backdrop", (0.77, 0.75, 0.69),
                          0, 0.72)
bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, -0.004))
floor = bpy.context.object
floor.name = "Preview floor"
floor.data.materials.append(floor_material)

camera_data = bpy.data.cameras.new("Cabinet preview camera")
camera = bpy.data.objects.new("Cabinet preview camera", camera_data)
scene.collection.objects.link(camera)
camera.location = (1.7, -4.5, 1.95)
target = Vector((0, 0, 1.0))
camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
camera_data.type = "ORTHO"
camera_data.ortho_scale = 2.8
scene.camera = camera

for name, location, energy, size in [
    ("Large softbox", (1.2, -2.0, 3.5), 280, 3.0),
    ("Cool fill", (-2.0, -1.0, 2.2), 150, 2.3),
    ("Warm rim", (0.5, 1.7, 3.1), 230, 2.0),
]:
    data = bpy.data.lights.new(name, "AREA")
    data.energy = energy
    data.shape = "DISK"
    data.size = size
    light = bpy.data.objects.new(name, data)
    scene.collection.objects.link(light)
    light.location = location
    light.rotation_euler = (target - light.location).to_track_quat("-Z", "Y").to_euler()

scene.render.engine = "CYCLES"
scene.cycles.device = "CPU"
scene.cycles.samples = 24
scene.render.resolution_x = 900
scene.render.resolution_y = 1200
scene.render.resolution_percentage = 100
scene.render.image_settings.file_format = "PNG"
scene.render.filepath = str(folder / "BreadStorageCabinet_preview.png")
scene.render.film_transparent = False
scene.world = bpy.data.worlds.new("Soft studio world")
scene.world.color = (0.20, 0.20, 0.20)
scene.view_settings.view_transform = "AgX"
scene.camera.data.lens = 55

bpy.context.preferences.filepaths.save_version = 0
blend_path = folder / "BreadStorageCabinet.blend"
bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
glb_path = folder / "BreadStorageCabinet.glb"
bpy.ops.object.select_all(action="DESELECT")
for obj in (root, *root.children_recursive):
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(
    filepath=str(glb_path), export_format="GLB",
    use_selection=True, export_apply=True)
bpy.ops.render.render(write_still=True)
print("Saved Blender project:", blend_path)
print("Rendered approval preview:", scene.render.filepath)
print("Exported standalone GLB:", glb_path)
