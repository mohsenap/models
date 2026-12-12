import bpy
from math import cos, pi, sin
from pathlib import Path
from mathutils import Vector


project = Path(__file__).resolve().parent
root = bpy.data.objects["Commercial Flat-Top Gas Griddle"]
old_hood = bpy.data.objects.get("ExtractionHood")
if old_hood is not None:
    for obj in [old_hood, *old_hood.children_recursive]:
        bpy.data.objects.remove(obj, do_unlink=True)
    old_collection = bpy.data.collections.get("Extractor assembly")
    if old_collection is not None:
        bpy.data.collections.remove(old_collection)

steel = bpy.data.materials["Brushed commercial stainless steel"]
polish = bpy.data.materials["Polished stainless trim"]
iron = bpy.data.materials["Seasoned cast-iron cooking plate"]
lamp = bpy.data.materials["Amber pilot indicator"]

assembly = bpy.data.objects.new("ExtractionHood", None)
hood_collection = bpy.data.collections.new("Extractor assembly")
bpy.context.scene.collection.children.link(hood_collection)
hood_collection.objects.link(assembly)
assembly.parent = root


def mesh_object(name, vertices, faces, material, location=(0, 0, 0)):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.materials.append(material)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    hood_collection.objects.link(obj)
    obj.parent = assembly
    obj.location = location
    for polygon in mesh.polygons:
        polygon.use_smooth = True
    return obj


def box(name, location, dimensions, material, bevel=0):
    x, y, z = (dimension / 2 for dimension in dimensions)
    vertices = [(-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z),
                (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z)]
    faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 1, 5, 4),
             (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]
    obj = mesh_object(name, vertices, faces, material, location)
    if bevel:
        modifier = obj.modifiers.new("Soft folded edges", "BEVEL")
        modifier.width = bevel
        modifier.segments = 2
    return obj


def vertical_cylinder(name, location, radius, depth, material, vertices=48):
    ring = [(radius * cos(2 * pi * index / vertices),
             radius * sin(2 * pi * index / vertices))
            for index in range(vertices)]
    points = ([(x, y, -depth / 2) for x, y in ring]
              + [(x, y, depth / 2) for x, y in ring])
    faces = []
    for index in range(vertices):
        nxt = (index + 1) % vertices
        faces.append((index, nxt, vertices + nxt, vertices + index))
    faces.extend([tuple(reversed(range(vertices))),
                  tuple(range(vertices, vertices * 2))])
    return mesh_object(name, points, faces, material, location)


def collar(name, center_y, height, major_radius, minor_radius):
    major_segments = 48
    minor_segments = 10
    vertices = []
    faces = []
    for major in range(major_segments):
        angle = major * 2 * pi / major_segments
        for minor in range(minor_segments):
            small = minor * 2 * pi / minor_segments
            radius = major_radius + minor_radius * cos(small)
            vertices.append((radius * cos(angle),
                             center_y + radius * sin(angle),
                             height + minor_radius * sin(small)))
    for major in range(major_segments):
        next_major = (major + 1) % major_segments
        for minor in range(minor_segments):
            next_minor = (minor + 1) % minor_segments
            faces.append((major * minor_segments + minor,
                          next_major * minor_segments + minor,
                          next_major * minor_segments + next_minor,
                          major * minor_segments + next_minor))
    return mesh_object(name, vertices, faces, polish)


def duct_ring(kind, z, center_y, radius=None, half_width=None,
              half_depth=None):
    vertices = []
    for index in range(64):
        angle = 2 * pi * index / 64
        if kind == "round":
            x = radius * cos(angle)
            y = center_y + radius * sin(angle)
        else:
            scale = 1 / max(abs(cos(angle)), abs(sin(angle)))
            x = half_width * cos(angle) * scale
            y = center_y + half_depth * sin(angle) * scale
        vertices.append((x, y, z))
    return vertices


# Leave clearance for folded edges inside the griddle plate's 1.15 x 0.80 m outline.
canopy_width = 1.08
canopy_depth = 0.72
for y in (-canopy_depth / 2, canopy_depth / 2):
    box("Canopy fascia", (0, y, 2.31), (canopy_width, 0.045, 0.30),
        steel, 0.008)
for x in (-canopy_width / 2, canopy_width / 2):
    box("Canopy end", (x, 0, 2.31), (0.045, canopy_depth, 0.30),
        steel, 0.008)
for y in (-0.33, 0.33):
    box("Canopy top rail", (0, y, 2.48), (canopy_width - 0.04, 0.055, 0.035),
        polish, 0.006)
for x in (-0.50, 0.50):
    box("Canopy top rail", (x, 0, 2.48), (0.055, 0.66, 0.035),
        polish, 0.006)

for index in range(-5, 6):
    baffle = box("Grease filter baffle", (index * 0.09, 0, 2.16),
                 (0.024, 0.59, 0.028), iron, 0.004)
    baffle.rotation_euler.x = 0.22
for x in (-0.49, 0.49):
    box("Filter frame", (x, 0, 2.16), (0.035, 0.64, 0.045), polish, 0.004)
for y in (-0.31, 0.31):
    box("Filter frame", (0, y, 2.16), (1.00, 0.035, 0.045), polish, 0.004)
for x in (-0.31, 0.31):
    box("Hood work light", (x, -0.33, 2.145), (0.22, 0.035, 0.018),
        lamp, 0.004)

# The flue offset matches the rear-wall roof opening in build_shell.py.
center_y = 0.145
levels = [
    duct_ring("rect", 2.49, 0, half_width=0.52, half_depth=0.34),
    duct_ring("round", 2.88, center_y, radius=0.205),
    duct_ring("round", 6.68, center_y, radius=0.205),
    duct_ring("round", 6.68, center_y, radius=0.18),
    duct_ring("round", 2.88, center_y, radius=0.18),
    duct_ring("rect", 2.49, 0, half_width=0.48, half_depth=0.30),
]
vertices = [vertex for ring in levels for vertex in ring]
faces = []
for level in range(len(levels) - 1):
    for index in range(64):
        nxt = (index + 1) % 64
        faces.append((level * 64 + index, level * 64 + nxt,
                      (level + 1) * 64 + nxt, (level + 1) * 64 + index))
mesh_object("Tapered plenum and hollow exhaust riser", vertices, faces, steel)

for height in (3.15, 4.35, 5.55, 6.55):
    collar("Rolled duct collar", center_y, height, 0.207, 0.009)
box("Roof flashing", (0, center_y, 6.27), (0.56, 0.56, 0.025), polish, 0.01)
vertical_cylinder("Rain cowl", (0, center_y, 6.77), 0.27, 0.055, steel)
bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=0.27, radius2=0.12,
                                depth=0.12, location=(0, center_y, 6.87))
cowl = bpy.context.object
for collection in list(cowl.users_collection):
    collection.objects.unlink(cowl)
hood_collection.objects.link(cowl)
cowl.name = "Rain cap"
cowl.parent = assembly
cowl.data.materials.append(steel)

scene = bpy.context.scene
camera = scene.camera
camera.location = (3.5, -6.5, 8.3)
camera.rotation_euler = (Vector((0, 0, 3.5)) - camera.location).to_track_quat(
    "-Z", "Y").to_euler()
camera.data.type = "ORTHO"
camera.data.ortho_scale = 7.6
scene.render.resolution_x = 1200
scene.render.resolution_y = 1600

asset = project / "CommercialFlatTopGriddle.blend"
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(asset))

output = project.parent / "fixedmodels" / "CommercialFlatTopGriddle.glb"
output.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for obj in (root, *root.children_recursive):
    obj.select_set(True)
bpy.context.view_layer.objects.active = root
bpy.ops.export_scene.gltf(filepath=str(output), export_format="GLB",
                          use_selection=True, export_apply=True)
print(f"Saved editable Blender project: {asset}")
print(f"Exported fixed model: {output}")
