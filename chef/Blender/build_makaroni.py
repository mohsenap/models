"""Run with blender -b Models/Kitchen/MakaroniProps.blend --python this_script."""
from pathlib import Path
import bpy

project = Path(bpy.data.filepath)
if project.name != "MakaroniProps.blend":
    raise ValueError("Open MakaroniProps.blend before exporting")
for collection in bpy.context.scene.collection.children:
    asset = collection.get("export_path")
    if not asset:
        continue
    bpy.ops.object.select_all(action="DESELECT")
    roots = [obj for obj in collection.objects if not obj.parent]
    for obj in collection.objects:
        obj.select_set(True)
    for obj in roots:
        obj.location -= collection.instance_offset
    try:
        bpy.ops.export_scene.gltf(
            filepath=str(project.parents[1] / "foodmodels" / (asset + ".glb")),
            use_selection=True,
            export_extras=False,
        )
    finally:
        for obj in roots:
            obj.location += collection.instance_offset
