import bpy
from pathlib import Path
from mathutils import Vector


project = Path(__file__).resolve().parent.parent
kitchen = project / "fixedmodels" / "Kitchen.glb"
bpy.ops.import_scene.gltf(filepath=str(kitchen))

roof = bpy.data.objects["Full ceiling slab"]
collider = bpy.data.objects["Full ceiling slab-colonly"]


def has_roof_surface(obj, x, y):
    hidden = []
    for other in bpy.context.scene.objects:
        if other is obj or other.hide_get():
            continue
        other.hide_set(True)
        hidden.append(other)
    bpy.context.view_layer.update()
    depsgraph = bpy.context.evaluated_depsgraph_get()
    hit, _, _, _, hit_object, _ = bpy.context.scene.ray_cast(
        depsgraph, Vector((x, y, 6.3)), Vector((0, 0, -1)), distance=0.5)
    for other in hidden:
        other.hide_set(False)
    return hit and hit_object.name == obj.name


def seal_old_opening(obj, name):
    if bpy.data.objects.get(name) is not None:
        return
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=64, radius=0.232, depth=0.24,
        location=(23.125, 2.52, 6.12))
    seal = bpy.context.object
    seal.name = name
    seal.data.name = name
    seal.data.materials.append(obj.data.materials[0])
    bpy.context.view_layer.update()


def cut_opening(obj, x, y):
    if not has_roof_surface(obj, x, y):
        return
    bpy.ops.mesh.primitive_cylinder_add(
        vertices=64, radius=0.232, depth=1,
        location=(x, y, 6.12))
    cutter = bpy.context.object
    modifier = obj.modifiers.new("Extractor roof opening", "BOOLEAN")
    modifier.operation = "DIFFERENCE"
    modifier.solver = "EXACT"
    modifier.object = cutter
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    bpy.data.objects.remove(cutter, do_unlink=True)
    bpy.context.view_layer.update()


seal_old_opening(roof, "Moved barbecue roof opening seal")
seal_old_opening(collider, "Moved barbecue roof opening seal-colonly")
for ceiling in (roof, collider):
    for location in ((23.125, 4.02), (23.125, 1.87)):
        cut_opening(ceiling, *location)

assert not has_roof_surface(roof, 23.125, 4.02)
assert not has_roof_surface(roof, 23.125, 1.87)
assert not has_roof_surface(collider, 23.125, 4.02)
assert not has_roof_surface(collider, 23.125, 1.87)

bpy.ops.object.select_all(action="DESELECT")
bpy.ops.export_scene.gltf(filepath=str(kitchen), export_format="GLB")
print("Sealed the old barbecue opening and aligned the new exhaust opening.")
